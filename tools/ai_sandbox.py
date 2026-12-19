"""Песочница ИИ-против-ИИ для референсного движка (чат 19.12).

Дублирует headless-песочницу `godot/sandbox_check.gd` на Python-движке
jck/engine.py: N полных матчей (жадный ИИ jck/ai.take_turn), сводка каждого,
трейс событий (turn/play/attack/damage/heal/death/win), проверка
детерминизма и JSON-лог для отладки.

Запуск: .venv/bin/python tools/ai_sandbox.py [--matches N] [--seed S]
       [--trace] [--out DIR]
Печатает AI_SANDBOX_OK при успехе, AI_SANDBOX_FAIL <причина> при провале.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from jck import data as D                      # noqa: E402
from jck.ai import take_turn                   # noqa: E402
from jck.engine import Battle                  # noqa: E402

SUIT_ROT = {"C": "S", "S": "B", "B": "I", "I": "N", "N": "C"}
MAX_TURNS = 400


def parse_args(argv: list[str]) -> tuple[int, int, bool, str]:
    matches, seed, trace, out = 10, 0, False, ""
    for i, a in enumerate(argv):
        if a == "--matches" and i + 1 < len(argv):
            matches = max(1, int(argv[i + 1]))
        elif a == "--seed" and i + 1 < len(argv):
            seed = int(argv[i + 1])
        elif a == "--trace":
            trace = True
        elif a == "--out" and i + 1 < len(argv):
            out = argv[i + 1]
    return matches, seed, trace, out


def run_match(cards: dict, seed: int, suit: str, trace: bool) -> dict:
    b = Battle(
        cards=cards,
        seed=seed,
        squads=(D.suit_squad(cards, suit), D.suit_squad(cards, SUIT_ROT[suit])),
    )
    turns = 0
    while b.winner is None and turns < MAX_TURNS:
        take_turn(b)
        turns += 1
    if trace:
        for ev in b.events:
            print(f"AI_SANDBOX_EVT seed={seed} {json.dumps(ev, ensure_ascii=False)}")
    return {
        "seed": seed,
        "suit": f"{suit}vs{SUIT_ROT[suit]}",
        "winner": b.winner,
        "turns": turns,
        "steps": turns,
        "events": b.events,
    }


def main() -> int:
    matches, base_seed, trace, out = parse_args(sys.argv[1:])
    cards = D.load_cards()
    fails = 0
    results = []
    suits = list(SUIT_ROT)
    for i in range(matches):
        res = run_match(cards, base_seed + i, suits[i % len(suits)], trace)
        results.append(res)
        print(
            f"AI_SANDBOX_MATCH seed={res['seed']} pair={res['suit']} "
            f"winner={res['winner']} turns={res['turns']} events={len(res['events'])}"
        )
        if res["winner"] not in (0, 1):
            fails += 1
            print(f"AI_SANDBOX_FAIL unfinished seed={res['seed']}")
        if not res["events"]:
            fails += 1
            print(f"AI_SANDBOX_FAIL empty-events seed={res['seed']}")
    # Детерминизм: тот же seed → те же события (паритет GM04).
    a = run_match(cards, base_seed, suits[0], False)
    b = run_match(cards, base_seed, suits[0], False)
    if a["winner"] != b["winner"] or json.dumps(a["events"]) != json.dumps(b["events"]):
        fails += 1
        print(f"AI_SANDBOX_FAIL determinism seed={base_seed}")
    if out:
        outdir = Path(out)
        outdir.mkdir(parents=True, exist_ok=True)
        brief = [{k: v for k, v in r.items() if k != "events"} for r in results]
        (outdir / "summary.json").write_text(
            json.dumps(brief, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        for r in results:
            (outdir / f"match-{r['seed']}.json").write_text(
                json.dumps(r, ensure_ascii=False, indent=2), encoding="utf-8"
            )
    if fails:
        print(f"AI_SANDBOX_FAIL {fails}")
        return 1
    print(f"AI_SANDBOX_OK matches={matches} seeds={base_seed}..{base_seed + matches - 1}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
