"""Build a portable, read-only 3D replay from legal Alpha actions."""

import json
from pathlib import Path
from core.catalog import cards, cheap, faction, stages, starter
from core.game import Battle
from simulate import use_skill

OUTPUT = Path(__file__).parent / "godot" / "match.json"


def replay(stage=2, hero=0, seed=7):
    b = Battle(stage, hero, starter(hero), seed)
    frames = []
    ids = {}
    keep = []  # prevent Python from reusing object identities during this match

    def snapshot(action, side, lane):
        units = []
        for p, team in enumerate(b.s):
            for j, u in enumerate(team.row):
                if not u:
                    continue
                if id(u) not in ids:
                    ids[id(u)] = len(ids)
                    keep.append(u)
                units.append(
                    dict(
                        uid=ids[id(u)],
                        side=p,
                        lane=j,
                        name=cards[u.k]["name"],
                        suit=faction(u.k),
                        atk=b.power(p, j),
                        hp=u.hp,
                        shield=u.shield,
                        ice=u.ice,
                        poison=u.poison,
                    )
                )
        frames.append(
            dict(
                action=action,
                side=side,
                lane=lane,
                turn=b.round,
                hp=[s.hp for s in b.s],
                units=units,
            )
        )

    first = next(i for i, k in enumerate(b.s[0].hand) if cheap(k))
    if not b.act("play", first, 0):
        raise ValueError("Deployment failed")
    snapshot("deploy", 0, 0)
    apply = b.act

    def record(kind, i=0, j=0):
        side = b.turn
        if not apply(kind, i, j):
            return False
        snapshot(kind, side, j)
        return True

    b.act = record
    for _ in range(800):
        if b.win is not None:
            return dict(
                version=1, opponent=stages[stage][0], winner=b.win, frames=frames
            )
        if not use_skill(b):
            b.bot()
    raise RuntimeError("Incomplete replay")


if __name__ == "__main__":
    OUTPUT.write_text(
        json.dumps(replay(), ensure_ascii=False, separators=(",", ":")), encoding="utf8"
    )
