from core.profile import new, save, read, reward
from core.economy import pack, forge, salvage, level
from random import Random


def test_v1(tmp_path):
    path = tmp_path / "old"
    p = new(1)
    p.update(version=1, wins=3)
    for key in ("xp", "echo", "best", "rounds"):
        del p[key]
    save(p, path)
    q = read(path)
    assert q["xp"] == 75 and q["deck"] == p["deck"]
    save(q, path)
    assert read(path) == q


def test_trade():
    p = new(0)
    assert not pack(p)
    p["gold"] = 250
    assert len(set(pack(p, Random(25)))) == 3 and p["gold"] == 0
    p["owned"]["C01"] = 2
    assert salvage(p, "C01") and not salvage(p, "C01")
    assert not salvage(p, "C02") and not forge(p, "C01")
    p["echo"] = 20
    assert forge(p, "C01") and p["echo"] == 0


def test_progress():
    p = new(0)
    reward(p, 0, 8)
    reward(p, 1, 10)
    reward(p, 0, 7)
    assert level(p) == 2 and p["echo"] == 10 and p["best"][0] == 7 and p["xp"] == 110
