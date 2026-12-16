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


def test_preserve_existing_on_replace_error(tmp_path, monkeypatch):
    from pathlib import Path

    path = tmp_path / "save.json"
    save(new(1), path)

    def fail(*args):
        raise OSError("disk error")

    monkeypatch.setattr(Path, "replace", fail)
    import pytest

    with pytest.raises(OSError):
        save(new(2), path)
    assert read(path) == new(1)


def test_malformed_v2(tmp_path):
    for key, value in [
        ("xp", False),
        ("echo", -1),
        ("best", [1]),
        ("deck", [{}]),
        ("version", 3),
    ]:
        p = new(1)
        p[key] = value
        f = tmp_path / "save.json"
        save(p, f)
        assert read(f) is None


def test_content_validation(monkeypatch):
    from core import catalog
    import pytest

    monkeypatch.setattr(catalog, "balance", [[0, 1, 0]] * 8)
    with pytest.raises(ValueError, match="tuning"):
        catalog.validate_content()
