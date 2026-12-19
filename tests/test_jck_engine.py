"""Тесты headless-ядра JCK против GDD v0.3 (§13: приёмочные тесты).

Каждый тест ссылается на пункт GDD; чемпион исключён из билда (§6.0).
"""
from __future__ import annotations

import pytest

from jck import data as D
from jck.ai import take_turn
from jck.engine import (
    COMMIT_LIMIT,
    MAX_ENERGY,
    START_ENERGY,
    Battle,
    BattleError,
)


def make(hand0: list[str], hand1: list[str], seed: int = 1) -> Battle:
    return Battle(seed=seed, hands=(list(hand0), list(hand1)))


def hand_i(b: Battle, key: str) -> int:
    return b.sides[b.active].hand.index(key)


def units(b: Battle, side: int) -> list:
    return b.sides[side].units()


# ---------------------------------------------------------------- EN: энергия


def test_en01_energy_start_growth_cap():
    """EN01: старт 3, +1 за ход, потолок 10; энергия не переносится (poll-2)."""
    b = make(["C01"], ["S01"])
    assert b.sides[0].energy == START_ENERGY == 3
    b.summon("C01")                    # расход 2 → 1 (EN02)
    assert b.sides[0].energy == 1
    b.end_turn()
    assert b.sides[1].energy == 3      # свежая, а не остаток side0
    b.end_turn()
    assert b.sides[0].energy == 4      # +1 за свой второй ход
    for _ in range(30):
        b.end_turn()
    assert b.sides[b.active].energy == MAX_ENERGY == 10


def test_en04_no_free_summon_and_costs():
    """EN04: бесплатного первого призыва нет; призыв и атака стоят как карта (F10)."""
    b = make(["C01", "C01"], ["S01"])   # C01 стоит2
    b.summon("C01")
    assert b.sides[0].energy == 1       # 3 − 2: первый призыв не бесплатный
    with pytest.raises(BattleError):    # второй C01 стоит 2, осталось 1
        b.summon("C01")


# ---------------------------------------------------------------- F: формулы


def test_f01_f03_damage_formula_percent_defense():
    """F01/F03: урон = атака × коэффициент, затем защита снимает процент, ≥0."""
    b = make(["C01"], ["S01"])
    b.summon("C01")                     # атака 2
    b.end_turn()
    b.summon("S01")
    b.end_turn()
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    tgt.def_pct = 50
    hp = tgt.hp
    b.attack(att.uid, tgt.uid)
    # чат 19.12: C01 atk 3, флюп себе +1 (союзников нет) → 4 × 50% = 2 (floor, §14#6)
    assert hp - tgt.hp == 2

    b2 = make(["C01"], ["S01"])
    b2.summon("C01")
    b2.end_turn()
    b2.summon("S01")
    b2.end_turn()
    att, tgt = units(b2, 0)[0], units(b2, 1)[0]
    tgt.def_pct = 100
    hp = tgt.hp
    b2.attack(att.uid, tgt.uid)
    assert tgt.hp == hp                 # урон 0
    assert any(e["e"] == "attack" for e in b2.events)   # F09: попадание засчитано


def test_f05_shield_absorbs_one_hit():
    """F05: щит поглощает одно попадание (в том числе первое)."""
    b = make(["C04"], ["C05"])          # C05 спавнится со щитом (старая игра)
    b.summon("C04")                     # атака 1, без «Флюп» — числа стабильны
    b.end_turn()
    b.summon("C05")
    b.end_turn()
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    hp = tgt.hp
    b.attack(att.uid, tgt.uid)
    assert tgt.shield is False and tgt.hp == hp          # поглощено
    # второй ход: щита нет — обычный урон
    b.end_turn()
    b.end_turn()
    att2 = units(b, 0)[0]
    b.attack(att2.uid, tgt.uid)
    assert tgt.hp == hp - 1


def test_f04_crit_from_card_text():
    """F04: шанс крита от карты (N02: 12% ×2), множитель от существа."""
    b = make(["N02"], ["I03"])
    b.summon("N02")                     # атака 3, стоимость 3
    b.end_turn()
    b.sides[1].energy = 10
    b.summon("I03")                     # танк без щита и контратаки
    b.end_turn()
    b.sides[0].energy = 10

    class ZeroRng:
        def random(self):
            return 0.0

        def choice(self, seq):
            return seq[0]

    b.rng = ZeroRng()                   # бросок всегда попадает (O04: при подтверждении)
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    b.attack(att.uid, tgt.uid)
    dmg = [e for e in b.events if e["e"] == "damage"][-1]
    # 4 × 2 (крит; чат 19.12: N02 atk 4), Броня1 I03: 8×99% → 7 — крит доказан (без него 3)
    assert dmg["amount"] == 7


def test_f06_spells_bypass_defense():
    """F06: заклинания — прямой урон, обходят защиту."""
    b = make(["SP01"], ["S01"])
    b.end_turn()
    b.summon("S01")
    b.end_turn()
    tgt = units(b, 1)[0]
    tgt.def_pct = 90
    b.play_card(hand_i(b, "SP01"), target_uid=tgt.uid)
    assert tgt.cap - tgt.hp == 3         # SP01 = 3 урона по тексту (§6.0; cap динамичен)


def test_f07_no_max_hp_growth():
    """F07: роста максимума в бою нет — только лечение до потолка."""
    b = make(["C01", "SP11"], ["S01"])
    b.summon("C01")                     # hp 3/3
    b.sides[0].energy = 10
    b.play_card(hand_i(b, "SP11"), target_uid=units(b, 0)[0].uid)   # +3 HP
    assert units(b, 0)[0].hp == 3 == units(b, 0)[0].cap             # не вырос потолок


# ---------------------------------------------------------------- EN/P: поле


def test_en03_field_slots_and_k37_commit_limit():
    """EN03/K37: 4 позиции; призыв запрещён при активных+сброшенных ≥ лимита (правило)."""
    b = make(["C01", "C04", "C05", "C02", "C03", "C06"], [])
    b.sides[0].commit_limit = 5          # правило проверяем с явным лимитом
    b.sides[0].energy = 30
    for k in ("C01", "C04", "C05", "C02"):
        b.summon(k)
    assert len(units(b, 0)) == 4
    with pytest.raises(BattleError):    # поле занято
        b.summon("C03")
    # один погиб → можно добрать (3+1=4 <5)
    units(b, 0)[0].hp = 0
    b._clean()
    b.summon("C03")
    assert len(units(b, 0)) == 4
    # двое погибли → 3+2=5 → свободная позиция есть, но призыв запрещён
    units(b, 0)[0].hp = 0
    b._clean()
    assert len(units(b, 0)) == 3
    with pytest.raises(BattleError):
        b.summon("C06")
    assert "C06" in b.sides[0].hand     # карта осталась в руке (O05); +F01 с флопа


def test_taunt_forced_and_pierce():
    """L03: провокация только картами; B04/I02 её игнорируют; I03 не атакует."""
    b = make(["C01", "B04"], ["C05", "C04"])
    b.summon("C01")
    b.end_turn()
    b.sides[1].energy = 10
    b.summon("C04")
    b.summon("C05")                     # провокация
    b.end_turn()
    b.sides[0].energy = 10
    att, taunt, other = units(b, 0)[0], units(b, 1)[1], units(b, 1)[0]
    with pytest.raises(BattleError):    # мимо провокации нельзя
        b.attack(att.uid, other.uid)
    b.attack(att.uid, taunt.uid)        # по провокации — можно
    # B04 (игнорирует провокацию) бьёт мимо
    b.sides[0].energy = 10
    b.summon("B04")
    att2 = [u for u in units(b, 0) if u.key == "B04"][0]
    b.attack(att2.uid, other.uid)

    b2 = make(["I03"], ["S01"])
    b2.sides[0].energy = 10
    i03 = b2.summon("I03")
    b2.end_turn()
    b2.summon("S01")
    b2.end_turn()
    with pytest.raises(BattleError):    # I03 не может атаковать
        b2.attack(i03.uid, units(b2, 1)[0].uid)


def test_counter_one_per_round_and_i02_no_counter():
    """H25: контратака 1 за раунд на сторону; S01 («Ответ») контратакует; I02 — не провоцирует."""
    b = make(["C01", "C04"], ["S01"])
    b.summon("C01")                     # 2 + 1 = 3 энергии — оба в первый ход
    b.summon("C04")
    b.end_turn()
    b.summon("S01")
    b.end_turn()
    att, att2, tgt = units(b, 0)[0], units(b, 0)[1], units(b, 1)[0]
    hp_att = att.hp
    b.attack(att.uid, tgt.uid)
    assert att.hp == hp_att - 1         # S01: «Ответ 1» → 1 урон (старая игра)
    assert b.sides[1].counter_budget == 0
    # вторая атака в том же ходу (бюджет исчерпан) — контратаки нет
    hp_att2 = att2.hp
    b.attack(att2.uid, tgt.uid)
    assert att2.hp == hp_att2
    # после следующего начала хода стороны1 бюджет восстанавливается
    b.end_turn()
    assert b.sides[1].counter_budget == 1
    # I02: атаки не вызывают контратаку
    b3 = make(["I02"], ["S01"])
    b3.sides[0].energy = 10
    i02 = b3.summon("I02")
    b3.end_turn()
    b3.summon("S01")
    b3.end_turn()
    b3.sides[0].energy = 10
    att, tgt = i02, units(b3, 1)[0]
    hp = att.hp
    b3.attack(att.uid, tgt.uid)
    assert att.hp == hp                 # контратаки не было


# ---------------------------------------------------------------- R: карты


def test_r01_every_attack_draws_personal_card():
    """R01 (чат 18.12 + старая battle.gd `if hit: _reward(u)`): карту личного
    набора даёт КАЖДАЯ атака, включая повторные; цикл из 5 (R02)."""
    b = make(["C01", "C04", "C05"], ["S01"])
    b.summon("C01")                     # 2 + 1 = 3 энергии — оба в первый ход
    b.summon("C04")
    b.end_turn()
    b.summon("S01")
    b.end_turn()
    att, att2, tgt = units(b, 0)[0], units(b, 0)[1], units(b, 1)[0]
    tgt.hp = 100                        # цель переживает все удары
    b.sides[0].energy = 10
    b.attack(att.uid, tgt.uid)          # 1-я атака
    assert "SP03" in b.sides[0].hand    # POOLS["C01"][0]
    assert att.next_card == 1
    hand_after_first = list(b.sides[0].hand)
    # ПОВТОРНАЯ атака того же существа — тоже карта (просьба 18.12)
    b.attack(att.uid, tgt.uid)
    assert len(b.sides[0].hand) == len(hand_after_first) + 1
    assert att.next_card == 2
    hand_after_second = list(b.sides[0].hand)
    # атака другого существа — его собственный пул
    b.attack(att2.uid, tgt.uid)
    assert len(b.sides[0].hand) == len(hand_after_second) + 1
    assert att2.next_card == 1


def test_r01_book_pool_overrides_default():
    """Личная книга (grimoire.install) приоритетнее POOLS — как battle.gd `_reward`."""
    b = make(["C01"], ["S01"])
    b.cards["C01"]["book"] = ["L02", "SP11", "SP01", "SP06", "SP02"]
    b.summon("C01")
    b.end_turn()
    b.summon("S01")
    b.end_turn()
    b.sides[0].energy = 10
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    tgt.hp = 100
    b.attack(att.uid, tgt.uid)
    assert "L02" in b.sides[0].hand        # book[0], а не POOLS["C01"][0]
    assert "SP03" not in b.sides[0].hand   # общий пул не выдан


def test_flop_enabled_in_build():
    """Аудит заглушек: флоп включён — 5 разыгрываний дают F-карту, сама F не даёт деления (K36)."""
    b = make(["C01", "SP06", "SP02", "L01", "L02"], [])
    b.sides[0].energy = 30
    b.sides[0].flop = ["F03"]              # очередь на тест (цикл K34 не здесь)
    own = b.summon("C01")                  # шаг 1
    assert b.sides[0].meter == 1
    b.play_card(hand_i(b, "SP06"), target_uid=own.uid)   # шаг 2
    b.play_card(hand_i(b, "SP02"), target_uid=own.uid)   # шаг 3
    assert b.sides[0].meter == 3
    b.play_card(hand_i(b, "L01"), target_slot=1)         # шаг 4
    b.play_card(hand_i(b, "L02"), target_slot=2)         # шаг 5 → F-карта
    assert b.sides[0].meter == 0            # счётчик сброшен
    assert "F03" in b.sides[0].hand         # выдана из очереди флопа
    b.sides[0].energy = 30
    b.play_card(hand_i(b, "F03"), target_uid=own.uid)    # F-карта шаг не добавляет
    assert b.sides[0].meter == 0
    assert "F03" not in b.sides[0].hand


def test_r06_land_owns_position():
    """R06: владелец эффекта земли — позиция; L01 даёт +1 атаки кукурузным на ней."""
    b = make(["L01", "C04"], [])
    b.sides[0].energy = 10
    c = b.summon("C04")
    assert b.power(c) == 1
    b.play_card(hand_i(b, "L01"), target_slot=0)
    assert b.sides[0].lands[0] == "L01"
    assert b.power(c) == 2


# ---------------------------------------------------------------- O: порядок


def test_o01_o02_turn_order_and_poison_tick_owner():
    """O01: действия → эффекты конца хода → ход соперника. O02: яд тикает у наложившего."""
    b = make(["B01"], ["I03"])          # B01: яд при атаке
    b.sides[0].energy = 10
    b.summon("B01")
    b.end_turn()
    b.sides[1].energy = 10
    b.summon("I03")
    b.end_turn()
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    hp = tgt.hp
    b.attack(att.uid, tgt.uid)
    # яд наложен, тикает не сразу; Броня1 I03 (чат 19.12): 4×99% → 3
    assert tgt.poison == 3 and tgt.hp == hp - 3
    b.end_turn()                                     # конец хода наложившего (O02)
    assert tgt.hp == hp - 3 - 1 and tgt.poison == 2

    # яд, наложенный соперником, тикает в конце ЕГО хода
    b2 = make(["I03"], ["B01"])          # I03: hp8 — выживает под удар B01 (3)
    b2.sides[0].energy = 10
    b2.summon("I03")
    b2.end_turn()
    b2.sides[1].energy = 10
    b2.summon("B01")                                  # B01 не «рывок» — действует со2-го хода
    b2.end_turn()                                     # ход стороны0 (пропуск)
    b2.end_turn()                                     # снова side1: B01 готов
    me = units(b2, 0)[0]
    hp = me.hp
    b2.attack(units(b2, 1)[0].uid, me.uid)
    assert me.poison == 3
    b2.end_turn()                                     # конец хода стороны1 (наложившего)
    # −3 атака (Броня1 I03, чат 19.12), −1 тик яда
    assert me.hp == hp - 3 - 1 and me.poison == 2


def test_freeze_skips_owner_turn():
    """Заморозка: жертва пропускает один свой ход; статус снимается в его начале."""
    b = make(["C01"], ["S01", "SP04"])
    b.summon("C01")
    b.end_turn()
    b.sides[1].energy = 10
    b.summon("S01")
    b.play_card(hand_i(b, "SP04"), target_uid=units(b, 0)[0].uid)
    b.end_turn()
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    assert att.tired is True                          # заморожен в своём ходу
    with pytest.raises(BattleError):
        b.attack(att.uid, tgt.uid)
    b.end_turn()
    b.end_turn()                                      # ход стороны1 пропущен → снова side0
    assert att.tired is False                         # готов действовать


def test_o05_failed_command_is_atomic():
    """O05: неверная команда не меняет состояние (рука, энергия, события)."""
    b = make(["SP01"], [])
    snap = (b.snapshot(), len(b.events), len(b.history))
    with pytest.raises(BattleError):
        b.play_card(0)                                # нет цели
    assert (b.snapshot(), len(b.events), len(b.history)) == snap


# ---------------------------------------------------------------- H38/B05: победа


def test_h38_win_when_enemy_has_no_living_creatures():
    """§6.0/H38: победа — у соперника нет ни существа в поле, ни в руке."""
    b = make(["C01", "C04"], ["S01"])
    b.summon("C01")
    b.end_turn()
    b.summon("S01")
    b.end_turn()
    units(b, 1)[0].hp = 0
    b._clean()
    assert b.winner == 0
    with pytest.raises(BattleError):
        b.end_turn()                                  # бой окончен


def test_no_win_before_both_deployed():
    """§6.0: проверка победы — после развёртывания обеих сторон."""
    b = make(["C01"], [])
    b.summon("C01")
    b._check_win()
    assert b.winner is None                           # соперник ещё не выставился


def test_sp08_return_to_hand_not_discard():
    """SP08: возврат существа в руку — не смерть (в резерв не засчитывается)."""
    b = make(["C01", "SP08"], [])
    c = b.summon("C01")
    b.end_turn()
    b.end_turn()
    b.play_card(hand_i(b, "SP08"), target_uid=c.uid)
    assert units(b, 0) == []
    assert "C01" in b.sides[0].hand
    assert b.sides[0].discarded == []


# ---------------------------------------------------------------- GM04: детерминизм


def _run_ai(seed: int) -> Battle:
    cards = D.load_cards()
    b = Battle(seed=seed, squads=(D.suit_squad(cards, "C"), D.suit_squad(cards, "S")))
    for _ in range(400):
        if b.winner is not None:
            break
        take_turn(b)
    return b


def test_gm04_seed_replay_identical():
    """GM04: одинаковый seed + те же команды → одинаковый итог; история воспроизводима."""
    b1 = _run_ai(42)
    b2 = _run_ai(42)
    assert b1.winner is not None
    assert b1.winner == b2.winner
    assert b1.events == b2.events

    cards = D.load_cards()
    b3 = Battle(seed=42, squads=(D.suit_squad(cards, "C"), D.suit_squad(cards, "S")))
    for cmd in b1.history[1:]:
        kind = cmd[0]
        if kind == "play":
            _, index, _key, tu, ts, act = cmd
            assert b3.active == act
            b3.play_card(index, tu, ts)
        elif kind == "attack":
            _, a, t, act = cmd
            assert b3.active == act
            b3.attack(a, t)
        elif kind == "end":
            _, act = cmd
            assert b3.active == act
            b3.end_turn()
    assert b3.events == b1.events
    assert b3.winner == b1.winner


def test_ai_duel_completes():
    """Автодуэль ИИ против ИИ доходит до победы без ошибок (смоук)."""
    b = _run_ai(3)
    assert b.winner in (0, 1)


def test_flup_enabled_from_chat_1912():
    """Чат 19.12: «Флюп»-эффекты существ включены («карта играет как
    написано», §14#1 — включение после билда): первая атака за ход."""
    b = make(["N01"], ["I03"])
    b.summon("N01")
    b.end_turn()
    b.sides[1].energy = 10
    b.summon("I03")
    b.end_turn()
    b.sides[0].energy = 5
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    b.attack(att.uid, tgt.uid)
    # −2 цена атаки N01, +1 «Флюп» N01 («+1 энергия») → 5−2+1
    assert b.sides[0].energy == 5 - 2 + 1
    assert any(e["e"] == "energy" and e.get("delta") == 1 for e in b.events)


def test_multi_attack_unlimited_per_turn():
    """Чат 17.12: существо атакует сколько раз, пока хватает энергии (старая игра)."""
    b = make(["N02"], ["I03"])
    b.summon("N02")                         # стоимость3
    b.end_turn()
    b.sides[1].energy = 10
    b.summon("I03")
    b.end_turn()
    b.sides[0].energy = 10
    att, tgt = units(b, 0)[0], units(b, 1)[0]
    tgt.hp = 100                            # исключаем гибель цели из проверки
    b.attack(att.uid, tgt.uid)              # 1-я атака
    hp1 = tgt.hp
    assert hp1 < 100 and not att.tired      # существо не устаёт после атаки
    b.attack(att.uid, tgt.uid)              # 2-я атака тем же существом — разрешена
    assert tgt.hp < hp1
    assert b.sides[0].energy == 10 - 3 - 3  # каждая атака платит как карта (F10)
    b.attack(att.uid, tgt.uid)              # 3-я, пока энергия ≥3
    assert b.sides[0].energy == 1


def test_roster_seven():
    """E06/чат 17.12: отряд вмещает до7 существ."""
    cards = D.load_cards()
    deck = ["C01", "C02", "C03", "C04", "C05", "C06", "S01"]
    team = D.roster(cards, deck)
    assert len(team) == 7
    assert team[0] == "C01"                 # стартовый — первый стоимостью ≤3
    # дефолтный отряд фракции: вместимость7, но существ в знаке меньше — берём все
    assert len(D.suit_squad(cards, "N")) == 3
    b = Battle(seed=1, hands=(["C01"] * 1, []))
    assert b.sides[0].commit_limit == 7     # лимит K37 = вместимость отряда
