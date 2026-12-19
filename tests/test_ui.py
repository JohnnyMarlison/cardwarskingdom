import os

os.environ["SDL_VIDEODRIVER"] = "dummy"
os.environ["SDL_AUDIODRIVER"] = "dummy"
import main as m


def test_screens(tmp_path, monkeypatch):
    monkeypatch.chdir(tmp_path)
    m.init()
    a = m.App()

    def click(x, y):
        a.draw()
        for t in [m.pg.MOUSEBUTTONDOWN, m.pg.MOUSEBUTTONUP]:
            a.event(m.pg.event.Event(t, pos=(x, y), button=1))

    click(126, 321)
    assert a.scene == "hero"
    click(171, 525)
    assert a.scene == "map"
    click(957, 623)
    assert a.scene == "battle"
    i = next(i for i, k in enumerate(a.b.s[0].hand) if m.cheap(k))
    click(120 + 162 * i, 580)
    click(92, 300)
    assert a.b.round == 1
    click(1001, 31)
    assert a.scene == "help"
    click(87, 45)
    assert a.scene == "battle"
    click(1180, 34)
    a.update()
    assert a.scene == "result"
    click(436, 461)
    assert a.scene == "map"
    for scene in ["workshop", "lab", "deck", "settings", "home"]:
        a.go(scene)
        a.draw()
    assert m.App().p["losses"] == 1


def test_mouse_campaign(tmp_path, monkeypatch):
    from copy import deepcopy
    from random import Random

    monkeypatch.chdir(tmp_path)
    m.init()
    app = m.App()
    rng = Random(41)
    battle = m.Battle
    monkeypatch.setattr(
        m, "Battle", lambda *args: battle(*args, seed=rng.randrange(100000))
    )

    def gesture(x, y, to=None):
        app.draw()
        app.event(m.pg.event.Event(m.pg.MOUSEBUTTONDOWN, pos=(x, y), button=1))
        app.event(m.pg.event.Event(m.pg.MOUSEBUTTONUP, pos=to or (x, y), button=1))

    gesture(126, 321)
    gesture(171, 525)
    for attempt in range(60):
        gesture(957, 623)
        assert app.scene == "battle"
        b = app.b
        app.delay = 0
        index = next(i for i, k in enumerate(b.s[0].hand) if m.cheap(k))
        gesture(120 + 162 * index, 580, (100, 330))
        for _ in range(500):
            app.update()
            if app.scene == "result":
                break
            if b.turn or b.win != None:
                continue
            # Use a copy to plan a single legal action, then execute via SDL mouse events.
            plan = deepcopy(b)
            actions = []
            act = plan.act

            def record(*args):
                if act(*args):
                    actions.append(args)
                    return True
                return False

            plan.act = record
            plan.bot()
            kind, *args = actions[0]
            if kind == "end":
                gesture(1000, 450)
            elif kind == "play":
                i, j = args
                for _ in range(max(0, i - 6)):
                    gesture(1234, 560)
                gesture(120 + 162 * min(i, 6), 580, (100 + 226 * j, 330))
            elif kind == "flip":
                # Аудит: автоигрок теперь флюпит — жест через кнопку «Флюп».
                gesture(725, 456)
                gesture(100 + 226 * args[0], 330)
                gesture(100 + 226 * args[1], 330)
            else:
                # Режим мог остаться «Флюп» — возвращаем «Атаку» перед ударом.
                gesture(605, 456)
                gesture(100 + 226 * args[0], 330, (100 + 226 * args[1], 150))
            assert b.log == plan.log and b.turn == plan.turn
        assert app.scene == "result"
        app.draw()
        if app.p["stage"] == 8:
            break
        gesture(430, 460)
    assert m.App().p["stage"] == 8


def test_portraits():
    m.init()
    for k, c in m.cards.items():
        if c["hp"]:
            img = m.portrait(k, m.colors[m.faction(k)])
            assert img.get_size() == (88, 72) and img.get_bounding_rect().width > 40


def test_training(tmp_path, monkeypatch):
    monkeypatch.chdir(tmp_path)
    m.init()
    app = m.App()

    def gesture(pos, to=None):
        app.draw()
        app.event(m.pg.event.Event(m.pg.MOUSEBUTTONDOWN, pos=pos, button=1))
        app.event(m.pg.event.Event(m.pg.MOUSEBUTTONUP, pos=to or pos, button=1))

    gesture((890, 670))
    gesture((1000, 450))
    assert app.lesson == 0
    gesture((102, 554), (100, 300))
    gesture((100, 300), (100, 140))
    gesture((780, 550), (100, 300))
    gesture((1010, 450))
    gesture((706, 455))
    gesture((100, 300))
    gesture((100, 300))
    assert (
        app.scene == "home"
        and app.lesson is None
        and not (tmp_path / "save.json").exists()
    )


def test_viewports():
    m.init()
    for size in (
        (800, 600),
        (1280, 720),
        (1920, 1080),
        (1024, 768),
        (720, 1280),
        (1600, 700),
    ):
        m.present(m.screen, m.pg.Surface(size))
        x, y = m.logical((size[0] // 2, size[1] // 2), size)
        assert abs(x - 640) < 3 and abs(y - 360) < 3
    assert m.logical((5, 5), (800, 600)) == (-1, -1)


def test_save_retry(tmp_path, monkeypatch):
    monkeypatch.chdir(tmp_path)
    app = m.App()
    original = m.save

    def fail(p):
        raise OSError("disk error")

    monkeypatch.setattr(m, "save", fail)
    app.begin(0)
    assert app.unsaved
    monkeypatch.setattr(m, "save", original)
    app.persist()
    assert not app.unsaved and m.read() == app.p


def test_cancel_reset(tmp_path, monkeypatch):
    monkeypatch.chdir(tmp_path)
    m.init()
    m.save(m.new(2))
    app = m.App()
    for pos in [(200, 437), (400, 436)]:
        app.draw()
        app.event(m.pg.event.Event(m.pg.MOUSEBUTTONDOWN, pos=pos, button=1))
    assert app.scene == "home" and m.read() == m.new(2)
