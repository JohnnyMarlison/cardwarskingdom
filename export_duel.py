"""Bundle the tutorial matchup, not a second editable balance database."""

import json
from pathlib import Path
from core.catalog import balance, cards, stages, starter

OUTPUT = Path(__file__).parent / "godot" / "duel.json"


def content():
    decks = [starter(0), stages[0][4].split()]
    keys = set(decks[0] + decks[1] + ["SP03", "SP04", "SP07", "F01", "F06"])
    return {
        "cards": {key: cards[key] for key in sorted(keys)},
        "decks": decks,
        "hp": balance[0][:2],
        "opponent": stages[0][0],
    }


if __name__ == "__main__":
    OUTPUT.write_text(
        json.dumps(content(), ensure_ascii=False, indent=2), encoding="utf8"
    )
