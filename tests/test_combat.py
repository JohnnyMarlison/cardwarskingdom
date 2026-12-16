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
