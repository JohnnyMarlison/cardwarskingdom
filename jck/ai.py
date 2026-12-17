"""Простой жадный ИИ: призыв → атаки → карты → конец хода.

Используется для автодуэлей, тестов детерминизма и (позже) уровней ИИ (GM03).
"""
from __future__ import annotations

from .engine import COMMIT_LIMIT, SPELL_DAMAGE, Battle, BattleError, Unit

MAX_STEPS = 120   # защита от зацикливания


def _valid_targets(b: Battle, att: Unit) -> list[Unit]:
    return b._valid_targets(att)   # провокация/прокалывание — правила движка


def _pick_target(b: Battle, att: Unit) -> Unit | None:
    targets = _valid_targets(b, att)
    if not targets:
        return None
    pow_ = b.power(att)
    kill = [t for t in targets if not t.shield and pow_ >= t.hp]
    if kill:
        return min(kill, key=lambda t: (t.hp, t.uid))
    unshielded = [t for t in targets if not t.shield]
    pool = unshielded or targets
    return min(pool, key=lambda t: (-b.power(t), t.hp, t.uid))


def _try_summon(b: Battle) -> bool:
    s = b.sides[b.active]
    if len(s.units()) + len(s.discarded) >= COMMIT_LIMIT:
        return False
    if all(u is not None for u in s.field):
        return False
    affordable = [
        (int(b.cards[k]["cost"]), i, k)
        for i, k in enumerate(s.hand)
        if b._is_creature(k) and int(b.cards[k]["cost"]) <= s.energy
    ]
    if not affordable:
        return False
    _, index, _ = max(affordable)
    try:
        b.play_card(index)
        return True
    except BattleError:
        return False


def _try_attack(b: Battle) -> bool:
    s = b.sides[b.active]
    for u in s.units():
        if u.tired or u.key in {"I03"} or u.cost > s.energy:
            continue
        tgt = _pick_target(b, u)
        if tgt is None:
            continue
        try:
            b.attack(u.uid, tgt.uid)
            return True
        except BattleError:
            continue
    return False


_damage_spells = {"SP01", "SP05", "SP07", "SP12", "F01"}


def _try_play(b: Battle) -> bool:
    s = b.sides[b.active]
    foes = [u for u in b.sides[1 - b.active].units() if u.hp > 0]
    allies = s.units()

    def foe_score(t: Unit, dmg: int) -> tuple:
        kill = 0 if (not t.shield and dmg >= t.hp) else 1
        return (kill, t.hp, -b.power(t), t.uid)

    for i, key in enumerate(list(s.hand)):
        cost = int(b.cards[key]["cost"])
        if cost > s.energy:
            continue
        try:
            if key in _damage_spells and foes:
                dmg = SPELL_DAMAGE[key]
                tgt = min(foes, key=lambda t: foe_score(t, dmg))
                b.play_card(i, target_uid=tgt.uid)
                return True
            if key == "SP04" and foes:
                tgt = max(foes, key=lambda t: (b.power(t), t.uid))
                b.play_card(i, target_uid=tgt.uid)
                return True
            if key in {"SP10", "F04"} and foes:
                b.play_card(i)
                return True
            if key in {"SP02", "SP11"}:
                wounded = [u for u in allies if u.hp < u.cap]
                if wounded:
                    tgt = min(wounded, key=lambda u: (u.hp - u.cap, u.uid))
                    b.play_card(i, target_uid=tgt.uid)
                    return True
            if key == "SP03":
                corn = [u for u in allies if u.suit == "C" and u.atk < u.base_atk + 4]
                if corn:
                    tgt = max(corn, key=lambda u: (u.atk, u.uid))
                    b.play_card(i, target_uid=tgt.uid)
                    return True
            if key == "SP06" and allies:
                unshielded = [u for u in allies if not u.shield] or allies
                tgt = min(unshielded, key=lambda u: (u.hp - u.cap, u.uid))
                b.play_card(i, target_uid=tgt.uid)
                return True
            if key == "F05" and allies:
                b.play_card(i)
                return True
            if key == "F03" and any(u.hp < u.cap for u in allies):
                b.play_card(i)
                return True
            if key == "F02" and any(u.suit == "C" for u in allies) and foes:
                b.play_card(i)
                return True
            if key == "SP09" and foes and any(u.suit == "C" for u in allies):
                b.play_card(i)
                return True
            if key == "F06" and foes and allies:
                b.play_card(i)
                return True
            if key in {"L01", "L02", "L03", "L04"}:
                suit = {"L01": "C", "L02": "S", "L03": "B", "L04": "I"}[key]
                for slot, u in enumerate(s.field):
                    if u is not None and u.suit == suit and s.lands[slot] is None:
                        b.play_card(i, target_slot=slot)
                        return True
        except BattleError:
            continue
    return False


def take_turn(b: Battle) -> None:
    """Провести полный ход активной стороны и завершить его."""
    if b.winner is not None:
        return
    for _ in range(MAX_STEPS):
        if b.winner is not None:
            return
        if _try_summon(b):
            continue
        if _try_attack(b):
            continue
        if _try_play(b):
            continue
        break
    if b.winner is None:
        b.end_turn()
