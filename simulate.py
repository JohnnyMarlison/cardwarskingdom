"""Reproducible campaign benchmark. No pygame or profile writes."""

import argparse
import statistics
from core.game import Battle, cards, cheap, heroes, stages, starter


def use_skill(battle):
    player, enemy = battle.s
    if battle.turn or player.cd:
        return False
    if battle.hero == 2:
        for key in player.hand:
            card = cards[key]
            if player.energy < card["cost"] <= min(10, player.energy + 2):
                if card["hp"] and None in player.row:
                    return battle.act("hero")
        return False
    for lane, unit in enumerate(player.row):
        target = enemy.row[lane]
        if not unit or unit.tired or not target or target.shield:
            continue
        if battle.hero == 1 and not unit.k.startswith("C"):
            continue
        gap = target.hp - battle.power(0, lane)
        if 0 < gap <= 2 + battle.hero:
            return battle.act("hero", 0, lane)
    return False


def simulate(level, hero, seed, skills=True, deck=None):
    battle = Battle(level, hero, starter(hero) if deck is None else deck, seed)
    index = next(i for i, k in enumerate(battle.s[0].hand) if cheap(k))
    battle.act("play", index, 0)
    for _ in range(800):
        if battle.win is not None:
            return battle.round, battle.win == 0
        if not skills or not use_skill(battle):
            battle.bot()
    raise RuntimeError(f"Unfinished: {level=}, {hero=}, {seed=}")


def report(samples=100, start=0, skills=True, final=False):
    print("Соперник | Раунды (среднее, мин–макс) | Победы |", *heroes)
    for level, stage in enumerate(stages):
        if final and level != 7:
            continue
        turns, wins = [], []
        for hero in range(len(heroes)):
            games = [
                simulate(level, hero, seed, skills)
                for seed in range(start, start + samples)
            ]
            turns.extend(t for t, _ in games)
            wins.append(sum(w for _, w in games))
        print(
            f"{stage[0]} | {statistics.mean(turns):.1f} ({min(turns)}–{max(turns)}) | {sum(wins)/len(turns):.1%} |",
            *wins,
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--samples", type=int, default=100)
    parser.add_argument("--start", type=int, default=0)
    parser.add_argument("--no-skills", action="store_true")
    parser.add_argument("--final", action="store_true")
    args = parser.parse_args()
    if args.samples < 1:
        parser.error("--samples must be positive")
    report(args.samples, args.start, not args.no_skills, args.final)
