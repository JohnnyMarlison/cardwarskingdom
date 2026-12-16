"""Bundle the campaign, not a second editable balance database."""

import json
from pathlib import Path
from bench_decks import DECKS
from core.catalog import balance, cards, stages, starter, heroes, faction
from core.profile import new, recipes, prices

OUTPUT = Path(__file__).parent / "godot" / "duel.json"


def content():
    decks = [starter(0), stages[0][4].split()]
    return {
        "cards": cards,
        "samples": {name: keys.split() * 2 for name, keys in DECKS.items()},
        "stages": stages,
        "balance": balance,
        "heroes": heroes,
        "profiles": [new(h) for h in range(3)],
        "recipes": list(map(list, recipes)),
        "prices": {k: list(v) for k, v in prices.items()},
        "factions": {k: faction(k) for k in cards},
        "decks": decks,
        "hp": balance[0][:2],
        "opponent": stages[0][0],
    }


if __name__ == "__main__":
    OUTPUT.write_text(
        json.dumps(content(), ensure_ascii=False, indent=2), encoding="utf8"
    )
