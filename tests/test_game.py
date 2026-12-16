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
        if level == 7:
            assert b.round >= 21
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
    assert a.hand[-1] == "SP03" and e.hp == e.cap - 1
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
    assert b.win is None and "S02" in e.bin and e.hp == e.cap - 1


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


def test_reinforcement_from_discard():
    b = start()
    a = b.s[0]
    a.row = [None] * 4
    a.deck = ["SP01"]
    a.bin = ["C04", "C03"]
    a.energy = 1
    b.reinforce(a)
    assert a.hand[-1] == "C04" and a.bin == ["C03"] and a.deck == ["SP01"]
    size = len(a.hand)
    b.reinforce(a)
    assert len(a.hand) == size


def test_breach_cap_reset_and_lethal():
    b = start()
    a, e = b.s
    a.row = [Unit("C01", 2, 3, 3, False) for _ in range(4)]
    e.row = [None] * 4
    for i in range(4):
        assert b.act("attack", i, i)
    assert e.hp == e.cap - 2 and b.pressure == 2 and b.win is None
    assert b.act("end") and b.pressure == 0
    assert b.act("end")
    e.hp = 1
    assert b.act("attack", 0, 0) and b.win == 0
    assert not b.act("end")


def test_boss_phases_and_heal_budget():
    b = start(7)
    a, e = b.s
    e.hp = 28
    b.act("end")
    assert b.phase == 2 and b.rush
    e.heal(5)
    assert e.hp == 30 and e.recovery == 0
    b.act("end")
    b.act("end")
    assert b.phase == 2
    b.act("end")
    e.hp = 14
    b.act("end")
    assert b.phase == 3
    b.act("end")
    size = len(e.hand)
    b.act("end")
    assert len(e.hand) == size + 2


def test_first_summon_rush_only():
    b = start(7)
    b.act("end")
    e = b.s[1]
    e.hand = ["C04", "C04"]
    e.energy = 2
    assert b.act("play", 0, 0) and not e.row[0].tired
    assert b.act("play", 0, 1) and e.row[1].tired


@pytest.mark.parametrize("hero", range(3))
def test_benchmark_skill(hero):
    from simulate import use_skill

    b = start(1, hero)
    a, e = b.s
    a.row[0] = Unit("C01", 2, 3, 3, False)
    e.row[0] = Unit("S01", 1, 5, 5)
    a.hand = ["C02"]
    assert use_skill(b) and not use_skill(b)
    if hero == 2:
        assert a.energy == 3
    else:
        assert b.power(0, 0) == 5 + hero
    assert b.act("end") and not use_skill(b)
    assert a.row[0].temp == 0


@pytest.mark.parametrize("key", ["SP02", "SP06", "SP04", "SP09", "F02"])
def test_ai_keeps_unnecessary_spell(key):
    b = start(2)
    a, e = b.s
    b.act("end")
    e.energy = 10
    e.hand = [key]
    e.row[2] = Unit("S01", 1, 5, 5, shield=True)
    a.row[0].ice = True
    b.bot()
    assert e.hand == [key] and e.energy == 10


def test_ai_heals_injured_ally():
    b = start(2)
    a, e = b.s
    b.act("end")
    e.energy = 2
    e.hand = ["SP02"]
    e.row[1] = Unit("S01", 1, 1, 5)
    b.bot()
    assert e.row[1].hp == 5 and e.energy == 0
