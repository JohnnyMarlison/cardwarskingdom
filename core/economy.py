"""Collection progression. XP never modifies combat attributes."""

import random
from .catalog import cards

prices = {"Common": (100, 0), "Rare": (240, 3), "Epic": (550, 6), "Legendary": (750, 8)}


def level(p):
    return 1 + p["xp"] // 100


def eligible(p, k):
    return (
        k in cards
        and not k.startswith("F")
        and p["stage"] >= prices[cards[k]["rarity"]][1]
    )


def grant(p, k):
    p["owned"][k] = p["owned"].get(k, 0) + 1


def buy(p, k):
    if not eligible(p, k):
        return False
    price = prices[cards[k]["rarity"]][0]
    if p["gold"] < price:
        return False
    p["gold"] -= price
    grant(p, k)
    return True


def pack(p, rng=None):
    if p["gold"] < 250:
        return []
    pool = [k for k in cards if eligible(p, k)]
    picks = (rng or random).sample(pool, 3)
    p["gold"] -= 250
    for k in picks:
        grant(p, k)
    return picks


def salvage(p, k):
    if k not in cards or p["owned"].get(k, 0) <= max(1, p["deck"].count(k)):
        return False
    p["owned"][k] -= 1
    p["echo"] += prices[cards[k]["rarity"]][0] // 20
    return True


def forge(p, k):
    if not eligible(p, k):
        return False
    cost = prices[cards[k]["rarity"]][0] // 5
    if p["echo"] < cost:
        return False
    p["echo"] -= cost
    grant(p, k)
    return True
