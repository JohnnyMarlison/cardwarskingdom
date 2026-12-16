"""Unit combat. Spells bypass armor. Counters cannot trigger other counters."""

from dataclasses import dataclass


@dataclass(frozen=True)
class Impact:
    damage: int
    counter: int
    critical: bool


def resolve(attacker, defender, power, rng, safe=False):
    critical = attacker.k == "N02" and not defender.shield and rng.random() < 0.12
    raw = max(1, power - int(defender.k == "I03")) * (2 if critical else 1)
    before = defender.hp
    defender.hit(raw)
    damage = before - max(0, defender.hp)
    before = attacker.hp
    if (
        defender.hp > 0
        and defender.k == "S01"
        and not defender.ice
        and attacker.k != "I02"
        and not safe
    ):
        attacker.hit(1)
    return Impact(damage, before - attacker.hp, critical)
