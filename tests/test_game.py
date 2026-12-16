import pytest
from core.game import Battle, Unit, starter, valid, cheap, cards, stages
from core.profile import new, save, read, reward, craft


def start(l=1, h=0, seed=0):
    b = Battle(l, h, starter(h), seed)
    a = b.s[0]
    assert len(a.hand) == 4
    assert not b.act("end")
    assert b.act("play", next(i for i, k in enumerate(a.hand) if cheap(k)), 0)
    assert (
        (a.energy == 1 or l == 5 and a.energy == 2)
        and b.round == 1
        and all(len(s.units()) == 1 for s in b.s)
    )
    return b


@pytest.mark.parametrize("hero", range(3))
@pytest.mark.parametrize("level", range(8))
def test_simulate(level, hero):
    wins = 0
    turns = 0
    for seed in range(30):
        b = start(level, hero, seed)
        for _ in range(500):
            if b.win != None:
                break
            b.bot()
            assert all(0 <= s.energy <= 10 for s in b.s)
        assert b.win != None
        wins += b.win == 0
        turns += b.round
    assert wins > 0
    print(hero, level, wins, turns / 30)


@pytest.mark.parametrize("hero", range(3))
def test_campaign(tmp_path, hero):
    f = tmp_path / "save.json"
    p = new(hero)
    save(p, f)
    for level in range(8):
        p = read(f)
        assert p["stage"] == level
        for seed in range(30):
            b = start(level, hero, seed)
            assert p["deck"] == starter(hero)
            for _ in range(500):
                if b.win != None:
                    break
                b.bot()
            if b.win == 0:
                reward(p, level)
                break
            p["losses"] += 1
        save(p, f)
    assert read(f)["stage"] == 8


def test_deck_and_recipe():
    p = new(0)
    d = p["deck"]
    assert valid(d, p["owned"])
    assert not valid(d[:-1], p["owned"])
    assert not valid(d + d, p["owned"])
    assert not valid(d + ["C02"], p["owned"])
    assert not craft(p, 1)
    for i in range(3):
        reward(p, i)
    assert craft(p, 1)
    assert p["owned"]["S01"] == 0 and p["owned"]["S02"] == 3 and not craft(p, 1)
    before = p["stage"]
    reward(p, 1)
    assert p["stage"] == before


def test_broken_save(tmp_path):
    f = tmp_path / "broken"
    for data in ("{", "null", "[]", '{"version":70}'):
        f.write_text(data)
        assert read(f) == None


def test_flip_and_attack():
    b = start()
    a, e = b.s
    a.row[0] = Unit("C01", 2, 3, 3, False)
    assert b.act("flip")
    assert not b.act("attack")
    assert a.row[0].atk == 3
    for _ in range(2):
        b.act("end")
    assert b.act("drag")
    assert a.hand[-1] == "SP03" and e.hp == 19
    for _ in range(2):
        b.act("end")
    size = len(a.hand)
    assert b.act("drag")
    assert len(a.hand) == size


def test_damage_and_meter():
    b = start()
    a, e = b.s
    e.row[2] = Unit("S02", 4, 3, 6, shield=True)
    a.hand = ["SP01"] * 2
    a.meter = 4
    assert not b.act("play", 0, 2)
    assert a.energy == 1
    a.energy = 4
    assert b.act("play", 0, 2)
    assert e.row[2].hp == 3 and a.hand[-1].startswith("F") and not a.meter
    assert b.act("play", 0, 2)
    assert b.win == 0 and "S02" in e.bin


def test_ice_poison_and_healing():
    b = start()
    a, e = b.s
    u = e.row[2]
    u.grow(5)
    u.ice = True
    u.poison = 3
    b.act("end")
    assert u.tired and u.hp == u.cap - 1 and u.poison == 2
    u.heal(7)
    assert u.hp == u.cap


@pytest.mark.parametrize("k", cards)
def test_card_play(k):
    b = start()
    a, e = b.s
    a.energy = 10
    a.hand = [k]
    a.row[0] = Unit("C01", 2, 3, 3)
    e.row[0] = Unit("S02", 4, 6, 6)
    assert b.act("play", 0, 1 if cards[k]["hp"] else 0)
    assert a.energy == 10 - cards[k]["cost"]


def test_shop():
    from core.profile import buy

    p = new(1)
    p["gold"] = 500
    assert not buy(p, "S02") and not buy(p, "F01")
    before = p["owned"]["I04"]
    assert buy(p, "I04") and p["gold"] == 400 and p["owned"]["I04"] == before + 1
