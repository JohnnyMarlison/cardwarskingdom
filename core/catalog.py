import json
from pathlib import Path
from collections import Counter

DATA = Path(__file__).resolve().parents[1] / "data"


def load(name):
    return json.loads((DATA / name).read_text(encoding="utf8"))


cards = load("cards.json")
stages = load("campaign.json")
balance = load("balance.json")
heroes = ["Финн", "Джейк", "BMO"]
lands = ["Кукуруза", "Конфеты", "Болото", "Лёд"]


def starter(h):
    return (
        "C02 S02 B03 I04 SP01 S05 C03 "
        + ["N02 B01 S03", "C01 C05 S03", "I01 SP04 S04"][h]
    ).split() * 2


def cheap(k):
    return cards[k]["hp"] and cards[k]["cost"] <= 3


def faction(k):
    if k.startswith("L"):
        return "CSBI"[int(k[-1]) - 1]
    if k.startswith("SP"):
        return "NSCIBSBNCISN"[int(k[-2:]) - 1]
    return k[0]


def valid(deck, owned):
    counts = Counter(faction(k) for k in deck if k in cards and faction(k) in "CSBI")
    if len(counts) > 1 and max(counts.values()) > 8:
        return False
    return (
        20 <= len(deck) <= 30
        and all(
            k in cards and n <= min(2, owned.get(k, 0))
            for k, n in Counter(deck).items()
        )
        and sum(k.startswith("F") for k in deck) <= 1
        and any(map(cheap, deck))
    )


def validate_content():
    if len(stages) != 8 or len(balance) != len(stages):
        raise ValueError("Expected 8 paired scenarios")
    for key, c in cards.items():
        if (
            not all(type(c.get(f)) is int and c[f] >= 0 for f in ("cost", "atk", "hp"))
            or not c.get("name")
            or not c.get("text")
            or c.get("rarity") not in ("Common", "Rare", "Epic", "Legendary")
        ):
            raise ValueError(f"Invalid card {key}")
    for i, (scenario, tuning) in enumerate(zip(stages, balance)):
        _, _, gold, prize, deck = scenario
        units = deck.split()
        if (
            prize not in cards
            or gold < 0
            or len(units) < 4
            or not set(units) <= cards.keys()
            or not any(map(cheap, units))
        ):
            raise ValueError(f"Invalid stage {i+1}")
        if (
            len(tuning) != 3
            or not all(type(v) is int for v in tuning)
            or min(tuning[:2]) <= 0
            or tuning[-1] < 0
        ):
            raise ValueError(f"Invalid tuning {i+1}")
    for h in range(len(heroes)):
        if not valid(starter(h), Counter(starter(h))):
            raise ValueError(f"Invalid starter {h}")


validate_content()
