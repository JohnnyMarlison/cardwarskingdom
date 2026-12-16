from collections import Counter
from pathlib import Path
import json
from .economy import prices, buy, level
from .catalog import cards, valid, starter, stages

recipes = [
    ("C01", "C01", 1, 100, "C02"),
    ("S01", "S01", 2, 150, "S02"),
    ("I01", "I04", 2, 160, "I02"),
    ("B01", "B02", 2, 180, "B03"),
    ("C02", "C03", 3, 400, "C06"),
]


def new(hero):
    deck = starter(hero)
    owned = Counter(
        deck
        + [
            "C01",
            "C01",
            "S01",
            "S01",
            "I01",
            "I04",
            "B01",
            "B02",
            "L01",
            "L02",
            "L03",
            "L04",
        ]
    )
    return dict(
        version=2,
        xp=0,
        echo=0,
        rounds=0,
        best=[0] * 8,
        hero=hero,
        deck=deck,
        owned=dict(owned),
        gold=0,
        mat=0,
        stage=0,
        wins=0,
        losses=0,
    )


def save(p, path=Path("save.json")):
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(p), encoding="utf8")
    tmp.replace(path)


def read(path=Path("save.json")):
    try:
        p = json.loads(path.read_text(encoding="utf8"))
        if isinstance(p, dict) and type(p.get("version")) is int and p["version"] == 1:
            if type(p.get("wins")) is not int:
                return None
            p.update(version=2, xp=p["wins"] * 25, echo=0, rounds=0, best=[0] * 8)
        if (
            all(
                type(p[k]) == int and p[k] >= 0
                for k in (
                    "version",
                    "hero",
                    "gold",
                    "mat",
                    "stage",
                    "wins",
                    "losses",
                    "xp",
                    "echo",
                    "rounds",
                )
            )
            and p["version"] == 2
            and isinstance(p["best"], list)
            and len(p["best"]) == 8
            and all(type(n) is int and n >= 0 for n in p["best"])
            and p["hero"] < 3
            and p["stage"] <= 8
            and isinstance(p["deck"], list)
            and all(
                k in cards and type(n) == int and n >= 0 for k, n in p["owned"].items()
            )
            and valid(p["deck"], p["owned"])
        ):
            return p
    except (OSError, RecursionError, ValueError, KeyError, AttributeError, TypeError):
        pass
    return None


def reward(p, l, turns=0):
    if not 0 <= l < len(stages) or l > p["stage"]:
        return
    previous = level(p)
    p["xp"] += 50 if l == p["stage"] else 10
    if level(p) > previous:
        p["echo"] += 10
    if turns and (not p["best"][l] or turns < p["best"][l]):
        p["best"][l] = turns
    p["wins"] += 1
    p["mat"] += 2 if l == 4 else 1
    if l == p["stage"]:
        p["stage"] += 1
        _, _, gold, k, _ = stages[l]
        p["gold"] += gold
        p["owned"][k] = p["owned"].get(k, 0) + 1
    else:
        p["gold"] += 25


def craft(p, i):
    if not 0 <= i < len(recipes):
        return False
    x, y, m, g, k = recipes[i]
    stock = Counter(p["owned"])
    stock.subtract([x, y])
    stock[k] += 1
    if (
        i == 0
        and p["stage"] < 7
        or min(stock.values()) < 0
        or p["gold"] < g
        or p["mat"] < m
        or not valid(p["deck"], stock)
    ):
        return False
    p.update(owned=dict(stock), gold=p["gold"] - g, mat=p["mat"] - m)
    return True
