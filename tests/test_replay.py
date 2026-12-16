import json
from export_replay import OUTPUT, replay


def test_replay_contract():
    result = replay()
    assert result == json.loads(OUTPUT.read_text(encoding="utf8"))
    assert result["version"] == 1
    assert result["frames"][-1]["hp"][1 - result["winner"]] == 0
    for frame in result["frames"]:
        units = frame["units"]
        assert len({u["uid"] for u in units}) == len(units)
        assert len({(u["side"], u["lane"]) for u in units}) == len(units)
        assert all(0 <= u["lane"] < 4 and u["hp"] > 0 for u in units)


def test_native_duel_content():
    import export_duel

    assert (
        json.loads(export_duel.OUTPUT.read_text(encoding="utf8"))
        == export_duel.content()
    )
