"""Движок боя Jebus Card Kingdom — headless-ядро по GDD v0.3.

Порядок событий (§6.0/O01): действия → эффекты конца хода → ход соперника → ресурсы.
Команда → проверка → события → состояние (атомарность O05: неверная команда
не меняет состояние). Все случайности — из seeded rng (GM04/O04).
"""
from __future__ import annotations

import random
from dataclasses import dataclass, field as dc_field
from typing import Any

from . import data as D
from .data import (
    COUNTER_CAPABLE,
    CRIT,
    F_CARDS,
    LANDS,
    NO_ATTACK,
    NO_COUNTER_OUT,
    PIERCE_TAUNT,
    POISON_ON_HIT,
    POOLS,
    RUSH,
    SPECIALS,
    TAUNT,
    VAMP,
)

START_ENERGY = 3       # EN01: старт 3, +1 за ход, потолок 10
MAX_ENERGY = 10
FIELD_SLOTS = 4        # EN03: четыре позиции
COMMIT_LIMIT = 7       # K37: лимит = размер отряда (чат 17.12: отряд 7; старая игра: 5→5)
METER_FLOP = 5         # K36: порог флопа
POISON_DURATION = 3    # старая игра (тексты «яд1» = 1 урон за тик)
COUNTER_BUDGET = 1     # H25: контратака 1 за раунд на сторону
SHIELD_SPAWN = {"S02", "C05"}   # спавн-щиты старой игры
# Статусы механик (история решений — GDD §6.0):
FLUP_ENABLED = True    # «Флюп»-эффекты существ (чат 19.12: «карта играет как
                       # написана», §14#1; срабатывание: первая атака за ход)
FLOP_ENABLED = True    # флоп-метр и выдача F-карт (аудит заглушек: отключены
                       # чатом 17.12, включены решением после аудита; K36)

# Мощность заклинаний — числа из текста карт (§6.0: R05 вне билда).
SPELL_DAMAGE = {"SP01": 3, "SP05": 2, "SP07": 2, "SP12": 2, "F01": 4, "F04": 2, "SP10": 1}
SPELL_HEAL = {"SP02": 4, "SP07": 2, "SP11": 3, "F03": 5}
FLAT_ABILITY_DAMAGE = {"N03": 2, "C03": 2}   # «прямой» урон эффектов существ


class BattleError(Exception):
    """Недопустимая команда: состояние не меняется (O05)."""


@dataclass
class Unit:
    uid: int
    side: int
    slot: int
    key: str
    name: str
    suit: str
    cost: int
    atk: int
    base_atk: int
    hp: int
    cap: int
    def_pct: int = 0          # защита в % (в билде 0 — числа в §14)
    tired: bool = True
    shield: bool = False
    poison: int = 0
    poison_owner: int | None = None
    ice: bool = False
    temp: int = 0             # временный бонус до конца хода владельца (F02)
    next_card: int = 0        # индекс личного набора (R02/K34, mod 5)

    def __repr__(self) -> str:  # pragma: no cover - отладка
        return f"<{self.key}#{self.uid} s{self.side}@{self.slot} {self.hp}/{self.cap}>"


@dataclass
class Side:
    index: int
    hand: list[str] = dc_field(default_factory=list)
    field: list[Unit | None] = dc_field(default_factory=lambda: [None] * FIELD_SLOTS)
    discarded: list[str] = dc_field(default_factory=list)
    lands: list[str | None] = dc_field(default_factory=lambda: [None] * FIELD_SLOTS)
    meter: int = 0
    flop: list[str] = dc_field(default_factory=list)
    energy: int = START_ENERGY
    turns_taken: int = 0
    extra: bool = False                  # разовое усиленное действие хода (SP09/F06)
    attacked_this_turn: bool = False
    counter_budget: int = COUNTER_BUDGET
    ever_deployed: bool = False
    creature_keys: frozenset[str] = frozenset()   # заполняет Battle
    commit_limit: int = COMMIT_LIMIT     # K37: = размеру отряда (см. Battle.__init__)

    def units(self) -> list[Unit]:
        return [u for u in self.field if u is not None]

    def living_count(self) -> int:
        """Все ещё боеспособные: на поле + существа в руке (резерв)."""
        creatures_in_hand = sum(1 for k in self.hand if k in self.creature_keys)
        return len(self.units()) + creatures_in_hand


class Battle:
    """Один бой. Команды активной стороны; winner — индекс победителя."""

    def __init__(
        self,
        cards: dict[str, dict] | None = None,
        seed: int = 0,
        squads: tuple[list[str], list[str]] | None = None,
        hands: tuple[list[str], list[str]] | None = None,
        support_draws: int = 3,
    ) -> None:
        self.cards = cards if cards is not None else D.load_cards()
        self.seed = seed
        self.rng = random.Random(seed)
        self.sides = [Side(0), Side(1)]
        self.active = 0
        self.winner: int | None = None
        self.events: list[dict[str, Any]] = []
        self.history: list[tuple] = []
        self._serial = 0
        self._uid: dict[int, Unit] = {}
        creature_keys = frozenset(k for k, v in self.cards.items() if v.get("hp"))
        for side in self.sides:
            side.creature_keys = creature_keys

        for i, side in enumerate(self.sides):
            side.flop = list(SPECIALS[D.SPECIAL_QUEUE_SIDE[i]])
            if hands is not None:
                side.hand = list(hands[i])
            else:
                squad = list(squads[i]) if squads else D.suit_squad(self.cards, "C" if i == 0 else "S")
                side.hand = D.initial_hand(self.cards, squad, self.rng)
        self._begin_turn(0)   # ресурсы первого хода (O01)
        self.history.append(("init", seed))

    # ------------------------------------------------------------------ утилиты

    def _is_creature(self, key: str) -> bool:
        return bool(self.cards[key].get("hp"))

    def unit(self, uid: int) -> Unit:
        u = self._uid.get(uid)
        if u is None:
            raise BattleError(f"нет существа uid={uid}")
        return u

    def side_units(self, p: int) -> list[Unit]:
        return self.sides[p].units()

    def _emit(self, ev: str, **kw: Any) -> None:
        self.events.append({"e": ev, **kw})

    def _next_uid(self) -> int:
        self._serial += 1
        return self._serial

    def power(self, u: Unit) -> int:
        """Эффективная атака: стат + temp-бонус + земля позиции (L01)."""
        atk = u.atk + u.temp
        land = self.sides[u.side].lands[u.slot]
        if land == "L01" and u.suit == "C":
            atk += 1
        return max(0, atk)

    def _valid_targets(self, attacker: Unit) -> list[Unit]:
        """Допустимые цели атаки: любое существо, но провокация обязывает (L03)."""
        foes = [u for u in self.sides[1 - attacker.side].units() if u.hp > 0]
        taunts = [u for u in foes if u.key in TAUNT]
        if taunts and attacker.key not in PIERCE_TAUNT:
            return taunts
        return foes

    # ------------------------------------------------------------------ урон

    def _damage(self, target: Unit, amount: int, kind: str = "physical") -> int:
        """Применить урон. kind: physical (формула F01/F03) | direct (обходит защиту).
        Щит поглощает первый экземпляр любого урона (F05/старая игра)."""
        if target.shield:
            target.shield = False
            self._emit("absorb", uid=target.uid, kind=kind)
            return 0
        dealt = amount
        if kind == "physical":
            dealt = dealt * (100 - target.def_pct) // 100   # floor в конце (§14)
        dealt = max(0, dealt)
        target.hp -= dealt
        self._emit("damage", uid=target.uid, amount=dealt, kind=kind, hp=target.hp)
        return dealt

    def _heal(self, target: Unit, amount: int) -> int:
        before = target.hp
        target.hp = min(target.cap, target.hp + amount)     # F07: без роста максимума
        healed = target.hp - before
        if healed:
            self._emit("heal", uid=target.uid, amount=healed, hp=target.hp)
        return healed

    def _clean(self) -> None:
        """Снять погибших, записать смерти, проверить победу (H38/B05)."""
        for p in (0, 1):
            side = self.sides[p]
            for slot, u in enumerate(side.field):
                if u is not None and u.hp <= 0:
                    side.field[slot] = None
                    side.discarded.append(u.key)
                    self._uid.pop(u.uid, None)
                    self._emit("death", uid=u.uid, key=u.key, side=p)
        self._check_win()

    def _check_win(self) -> None:
        if not all(s.ever_deployed for s in self.sides):
            return                      # проверка — после развёртывания обеих (§6.0)
        for p in (0, 1):
            if self.sides[p].living_count() == 0 and self.winner is None:
                self.winner = 1 - p
                self._emit("win", side=self.winner)
                return

    # ------------------------------------------------------------------ ход

    def _begin_turn(self, p: int) -> None:
        side = self.sides[p]
        side.energy = min(MAX_ENERGY, START_ENERGY + side.turns_taken)  # EN01 свежий
        side.turns_taken += 1
        side.counter_budget = COUNTER_BUDGET        # H25: 1 за раунд
        side.attacked_this_turn = False
        for u in side.units():
            if u.ice:
                u.tired = True                      # заморозка: пропуск хода
                u.ice = False
                self._emit("status", uid=u.uid, status="ice", value=0)
            else:
                u.tired = False
            self._aura_regen(u)                    # L02/C04: лечение на позиции (F07)
        self._emit("turn", side=p, n=side.turns_taken, energy=side.energy)

    def _aura_regen(self, u: Unit) -> None:
        land = self.sides[u.side].lands[u.slot]
        if (land == "L02" and u.suit == "S") or (land == "L01" and u.key == "C04"):
            self._heal(u, 1)

    def end_turn(self) -> None:
        if self.winner is not None:
            raise BattleError("бой окончен")
        a = self.active
        side = self.sides[a]
        self.history.append(("end", a))
        # Эффекты конца хода: тики яда, наложенного этой стороной (O02)
        for p in (0, 1):
            for u in list(self.sides[p].units()):
                if u.poison > 0 and u.poison_owner == a:
                    self._damage(u, 1, "direct")
                    u.poison -= 1
                    self._emit("status", uid=u.uid, status="poison", value=u.poison)
        self._clean()
        for u in side.units():
            u.temp = 0                              # бонусы «до конца хода» (F02)
        side.extra = False
        # Ход соперника → ресурсы (O01)
        self.active = 1 - a
        self._begin_turn(self.active)

    # ------------------------------------------------------------------ призыв

    def _spawn(self, p: int, key: str, slot: int) -> Unit:
        c = self.cards[key]
        self._serial += 1
        u = Unit(
            uid=self._serial, side=p, slot=slot, key=key, name=c["name"], suit=key[0],
            cost=int(c["cost"]), atk=int(c["atk"]), base_atk=int(c["atk"]),
            hp=int(c["hp"]), cap=int(c["hp"]), def_pct=int(c.get("def", 0)),
            tired=key not in RUSH, shield=key in SHIELD_SPAWN,
        )
        self.sides[p].field[slot] = u
        self._uid[u.uid] = u
        self._emit("summon", uid=u.uid, key=key, side=p, slot=slot, tired=u.tired)
        self._aura_regen(u)
        return u

    def summon(self, key: str, slot: int | None = None) -> Unit | None:
        """Призыв существа из руки — обёртка над play_card (EN03/K37-проверки там)."""
        if self.winner is not None:
            raise BattleError("бой окончен")
        s = self.sides[self.active]
        if key not in s.hand or not self._is_creature(key):
            raise BattleError("нет такой карты существа в руке")
        return self.play_card(s.hand.index(key), target_slot=slot)

    # ------------------------------------------------------------------ карты

    def _advance_meter(self, s: Side, key: str) -> None:
        if not FLOP_ENABLED:
            return                      # флоп-метр отключён из билда (чат 17.12)
        if key in F_CARDS:
            return                      # F01–F06 шаг не добавляют (K36)
        s.meter += 1
        self._emit("meter", side=s.index, value=s.meter)
        if s.meter >= METER_FLOP:
            s.meter = 0
            reward = s.flop.pop(0)
            s.hand.append(reward)
            s.flop.append(reward)       # цикл очереди (K34)
            self._emit("draw", side=s.index, key=reward, src="flop")

    def play_card(self, index: int, target_uid: int | None = None, target_slot: int | None = None) -> Unit | None:
        """Сыграть карту из руки: существо, заклинание, земля или F-карта.
        Возвращает призванное существо (или None)."""
        if self.winner is not None:
            raise BattleError("бой окончен")
        s = self.sides[self.active]
        if not 0 <= index < len(s.hand):
            raise BattleError("нет такой карты")
        key = s.hand[index]
        cost = int(self.cards[key]["cost"])
        if cost > s.energy:
            raise BattleError("не хватает энергии (EN02)")

        # Валидация до любых изменений (O05)
        spawned: Unit | None = None
        if self._is_creature(key):
            if len(s.units()) + len(s.discarded) >= s.commit_limit:
                raise BattleError("призыв запрещён: активные+сброшенные ≥ лимита отряда (K37)")
            if target_slot is None:
                free = [i for i, u in enumerate(s.field) if u is None]
                if not free:
                    raise BattleError("нет свободной позиции (EN03)")
                target_slot = free[0]
            if not 0 <= target_slot < FIELD_SLOTS or s.field[target_slot] is not None:
                raise BattleError("позиция занята (EN03)")
            effect: dict | None = None
        elif key in LANDS:
            if target_slot is None or not 0 <= target_slot < FIELD_SLOTS:
                raise BattleError("земле нужна своя позиция (R06)")
            effect = None
        else:
            effect = self._spell_plan(key, target_uid)

        self.history.append(("play", index, key, target_uid, target_slot, self.active))
        s.energy -= cost
        del s.hand[index]
        if self._is_creature(key):
            spawned = self._spawn(self.active, key, target_slot)
            s.ever_deployed = True
        elif key in LANDS:
            prev = s.lands[target_slot]
            s.lands[target_slot] = key
            self._emit("land", side=s.index, slot=target_slot, key=key, replaced=prev)
        else:
            self._apply_spell(key, effect, target_uid)
        self._advance_meter(s, key)
        self._clean()
        return spawned

    def _spell_plan(self, key: str, target_uid: int | None) -> dict:
        """Проверить цель заклинания и вернуть план эффекта (до изменений)."""
        own = [u for u in self.sides[self.active].units() if u.hp > 0]
        foe = [u for u in self.sides[1 - self.active].units() if u.hp > 0]
        tgt = self._uid.get(target_uid) if target_uid is not None else None
        need_enemy = {"SP01", "SP04", "SP05", "SP07", "F01"}
        need_ally = {"SP02", "SP06", "SP08", "SP11", "SP03"}
        if key in need_enemy:
            if tgt is None or tgt.side == self.active or tgt.hp <= 0:
                raise BattleError("нужна живая цель-враг")
            if key == "SP03" and tgt.suit != "C":
                raise BattleError("SP03 только для кукурузных (C)")
            return {"target": tgt}
        if key in need_ally:
            if tgt is None or tgt.side != self.active or tgt.hp <= 0:
                raise BattleError("нужно живое своё существо")
            if key == "SP03" and tgt.suit != "C":
                raise BattleError("SP03 только для кукурузных (C)")
            return {"target": tgt}
        if key == "SP09":
            if self.sides[self.active].extra:
                raise BattleError("усиление уже использовано в этом ходу")
            if s09 := [u for u in own if u.suit == "C"]:
                return {"allies": s09}
            raise BattleError("нет кукурузных существ (SP09)")
        if key in {"SP10", "F04"}:
            if not foe:
                raise BattleError("нет врагов")
            return {"enemies": foe}
        if key in {"F03", "F05"}:
            if not own:
                raise BattleError("нет своих существ")
            return {"allies": own}
        if key == "F02":
            buffs = [u for u in own if u.suit == "C"]
            if not buffs:
                raise BattleError("нет кукурузных существ (F02)")
            return {"allies": buffs}
        if key == "SP12":
            if not foe:
                raise BattleError("нет врагов")
            return {"enemy_pool": foe}
        if key in {"F06"}:
            if not own:
                raise BattleError("нет своих существ")
            if self.sides[self.active].extra:
                raise BattleError("усиление уже использовано в этом ходу")
            return {"allies": own}
        if key in F_CARDS:
            return {}
        return {}

    def _apply_spell(self, key: str, plan: dict, target_uid: int | None) -> None:
        s = self.sides[self.active]
        if key == "SP10":                       # AoE: урон всем + заморозка
            for u in plan["enemies"]:
                self._damage(u, SPELL_DAMAGE[key], "direct")
                if u.hp > 0:
                    u.ice = True
                    self._emit("status", uid=u.uid, status="ice", value=1)
            return
        if key == "F04":                        # AoE: 2 урона всем врагам
            for u in plan["enemies"]:
                self._damage(u, SPELL_DAMAGE[key], "direct")
            return
        if key in SPELL_DAMAGE:
            if key == "SP12":
                tgt = self.rng.choice(plan["enemy_pool"])     # случайная цель (текст)
                self._damage(tgt, SPELL_DAMAGE[key], "direct")
                self._clean()
                return
            tgt = plan["target"]
            self._damage(tgt, SPELL_DAMAGE[key], "direct")
            if key == "SP05" and tgt.hp > 0:
                tgt.poison = POISON_DURATION
                tgt.poison_owner = self.active
                self._emit("status", uid=tgt.uid, status="poison", value=tgt.poison)
            if key == "SP07":
                wounded = [u for u in self.sides[self.active].units() if u.hp < u.cap]
                if wounded:
                    self._heal(min(wounded, key=lambda u: u.hp - u.cap), SPELL_HEAL[key])
            return
        if key in SPELL_HEAL:
            if key == "F03":
                for u in plan["allies"]:
                    self._heal(u, SPELL_HEAL[key])
            else:
                self._heal(plan["target"], SPELL_HEAL[key])
            return
        if key == "SP04":
            plan["target"].ice = True
            self._emit("status", uid=plan["target"].uid, status="ice", value=1)
            return
        if key == "SP06":
            plan["target"].shield = True
            self._emit("status", uid=plan["target"].uid, status="shield", value=1)
            return
        if key == "SP08":                       # вернуть союзника в руку
            tgt = plan["target"]
            s.field[tgt.slot] = None
            self._uid.pop(tgt.uid, None)
            s.hand.append(tgt.key)
            self._emit("return", uid=tgt.uid, key=tgt.key, side=s.index)
            return
        if key == "SP03":                       # +2 атаки, кап старой игры
            tgt = plan["target"]
            cap = tgt.base_atk + (2 if tgt.cost == 1 else 4)
            tgt.atk = min(cap, tgt.atk + 2)
            self._emit("buff", uid=tgt.uid, stat="atk", value=tgt.atk)
            return
        if key == "SP09":
            s.extra = True
            for u in plan["allies"]:
                if u.hp > 0 and self.winner is None:
                    self._auto_strike(u, safe=False)
            self._clean()
            return
        if key == "F06":
            s.extra = True
            for u in plan["allies"]:
                if u.hp > 0 and self.winner is None:
                    self._auto_strike(u, safe=True)
            self._clean()
            return
        if key == "F02":
            for u in plan["allies"]:
                u.temp += 3
                self._emit("buff", uid=u.uid, stat="temp", value=u.temp)
            return
        if key == "F05":
            for u in plan["allies"]:
                u.shield = True
                self._emit("status", uid=u.uid, status="shield", value=1)
            return
        raise BattleError(f"эффект карты {key} не реализован")

    def play_land(self, index: int, slot: int) -> None:
        """Удобный обёртка: земля на свою позицию (R06)."""
        self.play_card(index, target_slot=slot)

    # ------------------------------------------------------------------ атака

    def attack(self, attacker_uid: int, target_uid: int) -> None:
        """Атака существа (EN02: цена = стоимость карты существа, F10)."""
        if self.winner is not None:
            raise BattleError("бой окончен")
        s = self.sides[self.active]
        att = self._uid.get(attacker_uid)
        tgt = self._uid.get(target_uid)
        if att is None or att.side != self.active or s.field[att.slot] is not att:
            raise BattleError("атакующий не на поле или не ваш")
        if tgt is None or tgt.side == self.active or tgt.hp <= 0:
            raise BattleError("недопустимая цель")
        if att.tired:
            raise BattleError("существо уже действовало/заморожено")
        if att.key in NO_ATTACK:
            raise BattleError("это существо не может атаковать (I03)")
        if tgt not in self._valid_targets(att):
            raise BattleError("нужно атаковать провокацию (L03)")
        cost = att.cost
        if cost > s.energy:
            raise BattleError("не хватает энергии (EN02)")

        self.history.append(("attack", attacker_uid, target_uid, self.active))
        s.energy -= cost
        # Атака НЕ утомляет: повторы разрешены, лимит — только энергия (чат 17.12,
        # старая игра: tired ставят только спавн/flip/лёд).
        first = not s.attacked_this_turn
        s.attacked_this_turn = True
        if first and FLUP_ENABLED:
            self._flup(att, tgt)                 # «Флюп» — включён чатом 19.12 (§14#1)
        self._strike(att, tgt, safe=False)
        # Чат 18.12 + старая battle.gd (`if hit: _reward(u)`): карту личного набора
        # даёт КАЖДАЯ атака, включая повторные — пул атакующего существа (R02, цикл).
        self._draw_r01(att)
        self._clean()

    def _draw_r01(self, u: Unit, src: str = "r01") -> None:
        # Личная книга (grimoire) приоритетнее общего POOLS — как battle.gd `_reward`.
        pool = (self.cards.get(u.key) or {}).get("book") or POOLS.get(u.key)
        if not pool:
            return
        card = pool[u.next_card % len(pool)]
        self.sides[u.side].hand.append(card)
        u.next_card = (u.next_card + 1) % len(pool)      # цикл из 5 (R02/K34)
        self._emit("draw", side=u.side, key=card, src=src, uid=u.uid)

    def _auto_strike(self, att: Unit, safe: bool) -> None:
        """Цель для сплошных эффектов (SP09/F06): провокация → убийственная → слабейшая."""
        targets = self._valid_targets(att)
        if not targets:
            return
        pow_ = self.power(att)
        kill = [t for t in targets if not t.shield and pow_ >= t.hp]
        tgt = min(kill or targets, key=lambda t: (t.hp, -self.power(t), t.uid))
        self._strike(att, tgt, safe=safe)

    def _strike(self, att: Unit, tgt: Unit, safe: bool) -> None:
        """Удар: крит → урон по формуле → контратака → эффекты атаки → вампиризм (старый порядок)."""
        raw = self.power(att)
        crit = False
        if att.key in CRIT and not tgt.shield:
            chance, mult = CRIT[att.key]
            if self.rng.random() * 100 < chance:          # O04: бросок при подтверждении
                raw *= mult
                crit = True
        self._emit("attack", attacker=att.uid, target=tgt.uid, crit=crit)
        dealt = self._damage(tgt, raw, "physical")
        # контратака (H25)
        if (
            not safe
            and att.key not in NO_COUNTER_OUT
            and tgt.hp > 0
            and not tgt.ice
            and tgt.key in COUNTER_CAPABLE
            and self.sides[tgt.side].counter_budget > 0
        ):
            self.sides[tgt.side].counter_budget -= 1
            c_raw = 1 if tgt.key == "S01" else self.power(tgt)   # S01: «Ответ 1» = 1
            self._emit("counter", attacker=tgt.uid, target=att.uid)
            self._damage(att, c_raw, "physical")
        if tgt.hp > 0:
            if att.key in POISON_ON_HIT:
                tgt.poison = POISON_DURATION
                tgt.poison_owner = att.side
                self._emit("status", uid=tgt.uid, status="poison", value=tgt.poison)
            land = self.sides[att.side].lands[att.slot]
            if land == "L04" and att.suit == "I" and self.rng.random() * 100 < D.FREEZE_LAND_CHANCE["L04"]:
                tgt.ice = True
                self._emit("status", uid=tgt.uid, status="ice", value=1)
        if att.hp > 0 and dealt > 0:
            drain = VAMP.get(att.key, 0) + (
                1 if att.suit == "B" and self.sides[att.side].lands[att.slot] == "L03" else 0
            )
            if drain:
                self._heal(att, drain)

    # ------------------------------------------------------------------ «Флюп»

    def _flup(self, att: Unit, tgt: Unit) -> None:
        """Эффект существа на первой атаке за ход (§6.0 — интерпретация, §14#1)."""
        k = att.key
        allies = [u for u in self.sides[att.side].units() if u.hp > 0]
        foes = [u for u in self.sides[1 - att.side].units() if u.hp > 0]
        if k == "C01":
            others = [u for u in allies if u.uid != att.uid] or allies
            buff = min(others, key=lambda u: (self.power(u), u.uid))
            self._buff_atk(buff, 1)
        elif k == "C02":
            # Рывок C02 — не флюп-на-атаку, а поведение в ход призыва
            # (не устает): реализован через spawn-tired (см. RUSH в Godot и
            # probe balance_probe). Здесь — корректный noop, линий в билде нет.
            self._emit("flup_noop", uid=att.uid, key=k, reason="нет линий (§14#2)")
        elif k == "C03":
            if tgt.hp > 0 and tgt.shield:
                tgt.shield = False
                self._emit("absorb", uid=tgt.uid, kind="break")
            if tgt.hp > 0:
                self._damage(tgt, FLAT_ABILITY_DAMAGE["C03"], "direct")
        elif k == "C06":
            for u in allies:
                if u.suit == "C":
                    self._buff_atk(u, 2)         # текст: «+2 ATK всем кукурузным»
        elif k in {"B02", "N02"}:
            self._draw_r01(att, src="flup")
        elif k == "N01":
            before = self.sides[att.side].energy
            self.sides[att.side].energy = min(MAX_ENERGY, before + 1)
            self._emit("energy", side=att.side, value=self.sides[att.side].energy, delta=+1)
            self._draw_r01(att, src="flup")    # чат 19.12: прокрут колоды (N-архетип)
        elif k == "B05" and tgt.hp > 0:
            tgt.poison = POISON_DURATION
            tgt.poison_owner = att.side
            self._emit("status", uid=tgt.uid, status="poison", value=tgt.poison)
        elif k == "I01" and tgt.hp > 0:
            tgt.ice = True
            self._emit("status", uid=tgt.uid, status="ice", value=1)
        elif k == "I05":
            for u in foes:
                u.ice = True
                self._emit("status", uid=u.uid, status="ice", value=1)
        elif k == "N03":
            for u in foes:
                self._damage(u, FLAT_ABILITY_DAMAGE["N03"], "direct")
        elif k == "S01":
            self._heal(att, 2)
        elif k == "S04":                         # чат 19.12: кейс отсутствовал
            others = [u for u in allies if u.uid != att.uid] or allies
            heal_t = min(others, key=lambda u: (u.hp - u.cap, u.uid))
            self._heal(heal_t, 4)                # чат 19.12: лечение4 (S-архетип)
        elif k == "S05":
            for u in allies:
                self._buff_atk(u, 1)
                self._heal(u, 1)                 # чат 19.12 (раунд3): лечение1 — баланс зеркала S–S

    def _buff_atk(self, u: Unit, n: int) -> None:
        u.atk = min(u.base_atk + 4, u.atk + n)       # кап старой игры (_buff)
        self._emit("buff", uid=u.uid, stat="atk", value=u.atk)

    # ------------------------------------------------------------------ отладка

    def snapshot(self) -> dict[str, Any]:
        return {
            "active": self.active,
            "winner": self.winner,
            "energy": [s.energy for s in self.sides],
            "hands": [list(s.hand) for s in self.sides],
            "field": [[u.key if u else None for u in s.field] for s in self.sides],
            "hp": [[u.hp if u else None for u in s.field] for s in self.sides],
            "meter": [s.meter for s in self.sides],
            "discarded": [len(s.discarded) for s in self.sides],
        }
