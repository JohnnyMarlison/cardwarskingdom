"""Данные и заготовки колод. Числа и составы — старая игра (GDD F10, §6.0).

Источники: data/cards.json (46 карт), POOLS/SPECIALS/roster — godot/battle.gd.
"""
from __future__ import annotations

import json
import random
from pathlib import Path

DATA_DIR = Path(__file__).resolve().parent.parent / "data"

# Личные наборы существ: по 5 карт на экземпляр (R02, K34: индекс по модулю 5).
POOLS: dict[str, list[str]] = {
    "C01": ["SP03", "SP06", "SP02", "L01", "SP01"],
    "C02": ["SP03", "SP06", "L01", "SP03", "SP09"],
    "C03": ["SP01", "L01", "SP03", "SP11", "SP12"],
    "C04": ["L01", "SP03", "SP02", "SP11", "SP06"],
    "C05": ["SP06", "SP02", "L01", "SP06", "SP11"],
    "C06": ["SP09", "SP03", "L01", "SP11", "SP01"],
    "S01": ["SP06", "SP02", "L02", "SP01", "SP11"],
    "S02": ["L02", "SP06", "SP06", "SP02", "SP08"],
    "S03": ["SP01", "L02", "SP06", "SP12", "SP02"],
    "S04": ["SP02", "SP11", "L02", "SP02", "SP06"],
    "S05": ["SP11", "L02", "SP01", "SP06", "SP02"],
    "B01": ["SP05", "SP07", "L03", "SP05", "SP12"],
    "B02": ["SP07", "SP02", "SP08", "L03", "SP06"],
    "B03": ["L03", "SP07", "SP11", "SP07", "SP01"],
    "B04": ["SP12", "L03", "SP05", "SP01", "SP08"],
    "B05": ["SP05", "SP07", "SP04", "L03", "SP10"],
    "I01": ["SP04", "L04", "SP01", "SP06", "SP12"],
    "I02": ["SP01", "SP04", "SP12", "L04", "SP01"],
    "I03": ["SP06", "L04", "SP11", "SP04", "SP10"],
    "I04": ["SP04", "SP12", "L04", "SP01", "SP02"],
    "I05": ["SP10", "SP04", "SP04", "L04", "SP07"],
    "N01": ["SP02", "SP06", "SP01", "SP11", "SP08"],
    "N02": ["SP01", "SP12", "SP01", "SP07", "SP04"],
    "N03": ["SP12", "SP10", "SP11", "SP06", "SP01"],
}

# Очереди флопа по сторонам (K15/K36): 5 карт, цикл (F-карты шаг не добавляют).
SPECIALS: list[list[str]] = [
    ["F01", "F05", "F06", "F04", "F03"],
    ["F02", "F06", "F05", "F03", "F01"],
    ["F05", "F04", "F03", "F01", "F06"],
]

# Земли (позиция-владелец эффекта, R06).
LANDS = ("L01", "L02", "L03", "L04")

# Флаги существ: по текстам карт и старому коду (§6.0, F10).
TAUNT = {"C05", "I03"}                      # Провокация (L03: только карты)
PIERCE_TAUNT = {"B04", "I02"}               # Игнорирует провокацию / без провокации
NO_COUNTER_OUT = {"I02"}                    # Атаки I02 не вызывают контратаку
RUSH = {"S03", "I04", "B04", "C02"}          # Рывок: действуют в ход призыва
                                              # (C02: «рывок в пустую дорожку» →
                                              # рывок без линий, чат 19.12, §14#2)
NO_ATTACK = {"I03"}                         # Не может атаковать
COUNTER_CAPABLE = {"S01"}                   # «Ответ 1» (H25: 1 за раунд на сторону)
VAMP = {"B03": 2}                           # Вампиризм: лечение при нанесённом уроне
POISON_ON_HIT = {"B01"}                     # Яд при атаке (длительность 3, старая игра)
CRIT = {"N02": (12, 2)}                     # Шанс % и множитель (F04: шанс от карт)
FREEZE_LAND_CHANCE = {"L04": 10}            # Лёд: +10% к заморозке на позиции L04 (сут I)

F_CARDS = {"F01", "F02", "F03", "F04", "F05", "F06"}
SPECIAL_QUEUE_SIDE = [0, 1]                 # варианты SPECIALS для сторон


def load_cards(path: Path | None = None) -> dict[str, dict]:
    """Загрузить data/cards.json (ключи C/S/B/I/N/SP/L/F)."""
    with open(path or DATA_DIR / "cards.json", encoding="utf-8") as fh:
        return json.load(fh)


def creature_keys(cards: dict[str, dict]) -> list[str]:
    return [k for k, v in cards.items() if v.get("hp")]


def support_keys(cards: dict[str, dict]) -> list[str]:
    """Карты поддержки: заклинания и земли (без F-специальных, без существ)."""
    return [
        k
        for k, v in cards.items()
        if not v.get("hp") and k not in F_CARDS and k not in LANDS
    ] + [k for k in cards if k in LANDS]


def roster(cards: dict[str, dict], deck: list[str]) -> list[str]:
    """Отряд из колоды: до 7 существ (E06, чат 17.12), первый ≤3 — стартовый.

    В старой игре отряд был 5 (roster() <5); лимит K37 = размер отряда.
    """
    team: list[str] = []
    starter = ""
    for key in deck:
        if not cards[key].get("hp"):
            continue
        if cards[key]["cost"] <= 3 and not starter:
            starter = key
        if key not in team and len(team) < 7:
            team.append(key)
    if starter and starter not in team and team:
        if len(team) < 7:
            team.append(starter)
        else:
            team[6] = starter
    return team


def suit_squad(cards: dict[str, dict], suit: str) -> list[str]:
    """Отряд фракции: существа одного знака (C/S/B/I/N), правило roster()."""
    deck = [k for k in sorted(cards) if k.startswith(suit) and cards[k].get("hp")]
    return roster(cards, deck)


def initial_hand(cards: dict[str, dict], squad: list[str], rng: random.Random) -> list[str]:
    """Стартовая рука: существа отряда + 3 случайные карты поддержки (§6.0)."""
    pool = support_keys(cards)
    drawn = rng.sample(pool, min(3, len(pool)))
    hand = list(squad) + drawn
    rng.shuffle(hand)
    return hand
