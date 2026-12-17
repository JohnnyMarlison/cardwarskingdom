"""Build an engine-independent trace, including invalid inputs."""

import json
from pathlib import Path
from core.game import Battle, starter

PATH = Path(__file__).resolve().parents[1] / "godot" / "commands.json"


def trace():
    b = Battle(0, 0, starter(0), 1)
    b.land = [-1] * 4  # Controlled trace without equipped landscapes.
    setup = [
        dict(hand=["C02", "S03", "SP01", "S02"], deck=["I04", "B03", "B01"]),
        dict(hand=["S01", "B02", "N01", "SP06"], deck=["SP02", "B02", "N01"]),
    ]
    for side, base in zip(b.s, setup):
        side.hand = base["hand"].copy()
        side.deck = base["deck"].copy()
    steps = []
    for cmd in [
        ("end", 0, 0),
        ("play", 2, 0),
        ("play", 0, 0),
        ("play", 0, 0),
        ("play", 0, 1),
        ("drag", 0, 1),
        ("drag", 0, 0),
        ("attack", 0, 0),
        ("hero", 0, 1),
        ("hero", 0, 0),
        ("attack", 1, 1),
        ("end", 0, 0),
        ("play", 0, 3),
        ("end", 0, 0),
        ("flip", 0, 3),
        ("play", 0, 2),
        ("attack", 1, 1),
        ("end", 0, 0),
        ("attack", 3, 3),
    ]:
        # Godot shares its budget and cycles personal cards. This fixture uses
        # straight attacks only; diagonal hits are covered by native checks.
        kind, i, j = cmd
        side = b.s[b.turn]
        unit = side.row[i]
        hit = b.s[1 - b.turn].row[j]
        opening = not b.round
        if kind in ("attack", "drag"):
            cost = {"C02": 2, "S03": 1, "B02": 1}[unit.k]
            ok = side.energy >= cost and b.act("attack", i, j)
            if ok:
                side.energy -= cost
                unit.tired = False
                if hit:
                    side.hand.append({"B02": "SP07"}[unit.k])
        else:
            ok = b.act(*cmd)
            if ok and (opening or kind == "end"):
                b.s[b.turn].energy = min(10, b.round + 2)

        def view(side):
            return [
                side.hp,
                side.energy,
                side.meter,
                side.hand.copy(),
                [[u.k, u.hp, u.tired] if u else None for u in side.row],
            ]

        steps.append([list(cmd), [ok, b.round, b.turn, b.pressure, *map(view, b.s)]])
    return dict(setup=setup, steps=steps)


def test_duel_contract():
    assert trace() == json.loads(PATH.read_text())


if __name__ == "__main__":
    PATH.write_text(json.dumps(trace(), separators=(",", ":")))
