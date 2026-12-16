"""Reproducible campaign benchmark. No pygame or profile writes."""

import statistics
from core.game import Battle, cheap, heroes, stages, starter


def simulate(level, hero, seed):
    battle = Battle(level, hero, starter(hero), seed)
    index = next(i for i, k in enumerate(battle.s[0].hand) if cheap(k))
    battle.act("play", index, 0)
    for _ in range(800):
        if battle.win is not None:
            return battle.round, battle.win == 0
        battle.bot()
    raise RuntimeError(f"Unfinished: {level=}, {hero=}, {seed=}")


def report(samples=100):
    print("Соперник | Раунды (среднее, мин–макс) | Победы |", *heroes)
    for level, stage in enumerate(stages):
        turns, wins = [], []
        for hero in range(len(heroes)):
            games = [simulate(level, hero, seed) for seed in range(samples)]
            turns.extend(t for t, _ in games)
            wins.append(sum(w for _, w in games))
        print(
            f"{stage[0]} | {statistics.mean(turns):.1f} ({min(turns)}–{max(turns)}) | {sum(wins)/len(turns):.1%} |",
            *wins,
        )


if __name__ == "__main__":
    report()
