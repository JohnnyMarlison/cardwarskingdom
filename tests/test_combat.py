from core.game import Unit, Battle, starter, cheap
from core.combat import resolve
from random import Random


def test_combat():
    rng = Random(31)
    archer = Unit("I02", 4, 3, 3)
    guard = Unit("S01", 1, 5, 5)
    assert not resolve(archer, guard, 2, rng).counter
    assert resolve(guard, archer, 1, rng).damage == 1
    assert resolve(archer, Unit("I03", 3, 8, 8), 4, rng).damage == 3
    fox = Unit("N02", 3, 3, 3)
    assert resolve(fox, Unit("S01", 1, 9, 9), 3, rng).damage == 6
    assert fox.hp == 2
    assert not resolve(fox, guard, 1, rng, True).counter


def test_tower():
    b = Battle(7, 0, starter(0), 42)
    a, e = b.s
    b.act("play", next(i for i, k in enumerate(a.hand) if cheap(k)), 0)
    a.row[0] = Unit("C03", 5, 7, 7, False)
    assert not b.act("flip", 0, 1)
    assert b.act("flip", 0, 3) and not e.forts[3] and b.pressure == 1
    assert a.row[0].tired


def test_limit_buffs_and_extra_strikes():
    b = Battle(7, 0, starter(0), 1)
    a, e = b.s
    b.act("play", next(i for i, k in enumerate(a.hand) if cheap(k)), 0)
    u = a.row[0] = Unit("C01", 2, 3, 3, False)
    u.strengthen(90)
    u.grow(50)
    # кап старой игры = cards.json atk + 4 (чат 19.12: C01 atk 3 → 7)
    assert u.atk == 7 and u.cap == 9
    a.hand = ["F06", "F06"]
    assert b.act("play") and not b.act("play")
    assert a.hand == ["F06"]


def test_mono_first_summon():
    from bench_decks import DECKS

    deck = DECKS["Кукуруза"].split() * 2
    b = Battle(7, 1, deck, 1)
    a = b.s[0]
    b.act("play", next(i for i, k in enumerate(a.hand) if cheap(k)), 0)
    b.act("end")
    b.act("end")
    assert b.specialty == "C" and b.rush
    a.hand = ["C04", "C04"]
    assert b.act("play", 0, 1) and not a.row[1].tired
    assert b.act("play", 0, 2) and a.row[2].tired


def test_bog_recovery():
    from bench_decks import DECKS

    b = Battle(7, 0, DECKS["Болото"].split() * 2, 1)
    a = b.s[0]
    b.act("play", next(i for i, k in enumerate(a.hand) if cheap(k)), 0)
    assert not b.rush
    a.recovery = 0
    for _ in range(4):
        b.act("end")
    assert b.round == 3 and b.rush
