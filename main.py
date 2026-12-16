from ui.tutorial import LESSONS, training
from ui.viewport import present, logical
from ui.art import portrait, RARITY, Effects
from core.economy import pack, salvage, forge, level
import random
import pygame as pg
import math, sys, json
from pathlib import Path
from functools import lru_cache
from array import array
from core.game import cards, stages, heroes, lands, Battle, valid, faction, cheap
from core.profile import new, read, save, craft, recipes, reward, prices, buy

W, H = 1280, 720
ink = "#111d34"
panel = "#213553"
edge = "#42627a"
white = "#fff4d7"
gold = "#ffcd61"
mint = "#78ebce"
dim = "#aec6d6"
red = "#ff9683"
colors = dict(C="#ffbd51", S="#fb92b0", B="#80d493", I="#82c9ff", N="#cdc1ff", F=gold)
abilities = [
    "+2 ATK союзнику на ход • раз за бой",
    "+3 ATK кукурузе на ход • раз в 3 хода",
    "+2 энергии • раз в 3 хода",
]


@lru_cache(None)
def font(n, b):
    path = Path("/usr/share/fonts/truetype/dejavu") / (
        "DejaVuSans-Bold.ttf" if b else "DejaVuSans.ttf"
    )
    if path.exists():
        return pg.font.Font(str(path), n)
    return pg.font.SysFont("dejavusans,arial,verdana", n, bold=b)


def text(t, x, y, n=18, c=white, b=False, center=False, w=1250):
    t = str(t)
    while n > 10 and font(n, b).size(t)[0] > w:
        n -= 1
    img = font(n, b).render(t, True, c)
    screen.blit(
        img, img.get_rect(**({"center": (x, y)} if center else {"midleft": (x, y)}))
    )


def rect(x, y, w, h, c=panel, r=14, line=None):
    box = pg.Rect(x, y, w, h)
    pg.draw.rect(screen, c, box, border_radius=r)
    if line:
        pg.draw.rect(screen, line, box, 2, border_radius=r)
    return box


def dot(x, y, r, c):
    pg.draw.circle(screen, c, (x, y), r)


def mascot(x, y, r, c, style=0):
    # Little paper spirits: ears, mask and eyes
    for sign in (-1, 1):
        a = x + sign * r * 2 // 3
        if style % 2:
            dot(a, y - r * 2 // 3, r // 2, c)
        else:
            pg.draw.polygon(
                screen,
                c,
                [
                    (a - sign * r // 2, y - r // 2),
                    (x + sign * r, y - r * 5 // 4),
                    (a + sign * r // 3, y),
                ],
            )
    dot(x, y, r, c)
    rect(x - r * 3 // 4, y - r // 3, r * 3 // 2, r, ink, r // 2)
    for sign in (-1, 1):
        dot(x + sign * r // 3, y + r // 9, max(2, r // 8), white)
    pg.draw.arc(
        screen, c, (x - r // 5, y + r // 4, 2 * r // 5, r // 4), math.pi, math.tau, 2
    )


def scenery():
    rng = random.Random(33)
    for y in range(H):
        t = min(1, y / 460)
        pg.draw.line(
            screen,
            tuple(
                round(a + (b - a) * t) for a, b in zip((34, 40, 90), (253, 156, 121))
            ),
            (0, y),
            (W, y),
        )
    for _ in range(170):
        dot(rng.randrange(W), rng.randrange(360), rng.choice([1, 1, 2]), white)
    for r, c in [(103, "#eb9486"), (90, "#ffb370"), (79, "#ffe09a")]:
        dot(875, 295, r, c)
    for k, c in enumerate(["#985b81", "#674978", "#423967", "#252d50", "#121e34"]):
        y = 365 + 62 * k
        for x in range(-100, 1510, 130):
            top = y - rng.randint(20, 145)
            pg.draw.polygon(
                screen,
                c,
                [(x - 210, y + 80), (x - 50, top + 30), (x, top), (x + 180, y + 80)],
            )
            pg.draw.rect(screen, c, (0, y + 77, W, H))
        if k > 1:
            for x in range(0, W, 16):
                base = y + 30 - round(75 * math.cos(x / 140))
                size = rng.randint(25, 90)
                for j in range(3):
                    pg.draw.polygon(
                        screen,
                        c,
                        [
                            (x, base - size + j * size // 4),
                            (x - 10 - j * 5, base + j * 10),
                            (x + 10 + j * 5, base + j * 10),
                        ],
                    )
    return screen.copy()


class App:
    def __init__(self):
        self.lesson = None
        self.p = read()
        self.unsaved = False
        self.scene = "home"
        self.note = (
            "Сохранение повреждено. Начните новую игру."
            if not self.p and Path("save.json").exists()
            else ""
        )
        self.buttons = []
        self.prev = "home"
        self.sound = True
        self.delay = 440
        self.next = 0
        self.sel = None
        self.page = 0
        self.drag = None
        self.filters = [0, 0, 0]
        self.result = ""
        try:
            s = json.loads(Path("save.settings").read_text())
            self.sound = s["sound"] is True
            self.delay = 180 if s["fast"] else 440
        except (OSError, ValueError, KeyError, TypeError):
            pass

    def button(self, t, x, y, w, fn, active=False, h=46, c=None):
        box = pg.Rect(x, y, w, h)
        hover = box.collidepoint(mouse())
        color = c or (gold if active else edge if hover else panel)
        rect(x, y + 4, w, h, ink)
        rect(x, y, w, h, color, 12, white if hover else None)
        text(
            t,
            x + w // 2,
            y + h // 2,
            17,
            ink if active or c else white,
            True,
            True,
            w - 16,
        )
        self.buttons.append((box, fn))

    def go(self, s):
        self.note = ""
        self.scene = s
        self.sel = None
        self.page = 0
        if s == "deck":
            self.draft = self.p["deck"].copy()

    def menu(self):
        text("К А Р Т О Ч Н Ы Е    В О Й Н Ы", 76, 102, 18, mint, True)
        text("Путь к Джейку", 70, 177, 68, white, True)
        text("Кампания   /   8 испытаний", 77, 242, 22, white)
        for j, (x, y, r, c) in enumerate(
            [
                (780, 446, 93, colors["I"]),
                (1060, 431, 104, colors["S"]),
                (920, 490, 139, gold),
            ]
        ):
            mascot(x, y, r, c, j)
        self.button("Тренировка • 5 шагов", 805, 649, 310, lambda: self.fight(0, True))
        items = []
        if self.p:
            items = [
                ("Продолжить   •   " + heroes[self.p["hero"]], lambda: self.go("map")),
                ("Коллекция и колода", lambda: self.go("deck")),
            ]
        items += [
            (
                "Новая игра",
                lambda: self.go(
                    "confirm" if self.p or Path("save.json").exists() else "hero"
                ),
            ),
            ("Как играть", lambda: self.overlay("help")),
            ("Настройки", lambda: self.overlay("settings")),
            ("Выход", sys.exit),
        ]
        for i, (t, f) in enumerate(items):
            self.button(t, 78, 303 + 57 * i, 337, f, i == 0)

    def overlay(self, s):
        self.prev = self.scene
        self.scene = s

    def header(self, title, back="home"):
        self.button("‹  Назад", 32, 24, 128, lambda: self.go(back))
        text(title, 190, 47, 29, white, True)
        if self.p:
            text(
                f"{self.p['gold']} золота     /     {self.p['mat']} мат.     /     {self.p['wins']} : {self.p['losses']}",
                900,
                46,
                17,
                gold,
                True,
            )

    def choose(self):
        self.header("Выберите героя")
        text(
            "Выбор начнёт новую кампанию и заменит старый прогресс.",
            640,
            135,
            20,
            white,
            False,
            True,
        )
        for h, name in enumerate(heroes):
            x = 53 + 400 * h
            rect(x, 195, 374, 390, ink, 26, edge)
            mascot(x + 187, 309, 65, [mint, gold, colors["I"]][h], h)
            text(name, x + 187, 405, 30, white, True, True)
            text(
                [
                    "Универсал • яд и рывок",
                    "Натиск • кукуруза и рывок",
                    "Контроль • лёд и лечение",
                ][h],
                x + 187,
                440,
                16,
                mint,
                True,
                True,
            )
            text(abilities[h], x + 187, 469, 17, dim, False, True, 350)
            self.button(
                "Начать путь", x + 42, 507, 290, lambda h=h: self.begin(h), True
            )

    def persist(self):
        try:
            save(self.p)
        except OSError:
            self.unsaved = True
        else:
            self.unsaved = False

    def begin(self, h):
        self.p = new(h)
        self.persist()
        self.go("map")

    def campaign(self):
        p = self.p
        self.header("Карта кампании")
        text(
            heroes[p["hero"]]
            + "   /   "
            + ("Чемпион" if p["stage"] == 8 else str(p["stage"]) + " из 8"),
            42,
            113,
            22,
            mint,
            True,
        )
        pts = [
            (105, 470),
            (249, 353),
            (407, 406),
            (557, 294),
            (710, 383),
            (863, 310),
            (1013, 223),
            (1173, 150),
        ]
        pg.draw.lines(screen, ink, False, pts, 10)
        pg.draw.lines(screen, gold, False, pts, 3)
        for i, (x, y) in enumerate(pts):
            locked = i > p["stage"]
            if i == p["stage"]:
                pg.draw.circle(
                    screen,
                    gold,
                    (x, y),
                    round(51 + 4 * math.sin(pg.time.get_ticks() / 280)),
                    3,
                )
            dot(x, y, 43, ink)
            dot(x, y, 37, edge if locked else gold if i == p["stage"] else mint)
            text(i + 1, x, y, 27, white if locked else ink, True, True)
            rect(x - 77, y + 46, 154, 32, ink)
            text(stages[i][0], x, y + 62, 15, dim if locked else white, True, True, 148)
            if not locked:
                self.buttons.append(
                    (pg.Rect(x - 43, y - 43, 86, 86), lambda i=i: self.fight(i))
                )
        self.button("Колода", 38, 611, 180, lambda: self.go("deck"))
        self.button("Лаборатория", 234, 611, 180, lambda: self.go("lab"))
        self.button("Правила", 430, 611, 155, lambda: self.overlay("help"))
        self.button("Мастерская", 600, 611, 195, lambda: self.go("workshop"))
        l = min(7, p["stage"])
        self.button(
            "В бой   /   " + stages[l][0],
            869,
            605,
            370,
            lambda: self.fight(l),
            True,
            56,
        )

    def fight(self, i, practice=False):
        self.go("battle")
        self.lesson = 0 if practice else None
        self.b = training() if practice else Battle(i, self.p["hero"], self.p["deck"])
        self.effects = Effects()
        self.mode = "attack"
        self.offset = 0
        self.next = 0

    def trade(self, fn, k=None):
        result = fn(self.p, k) if k else fn(self.p)
        if not result:
            self.note = "Нужны ресурсы, открытая редкость или лишняя копия вне колоды."
            return
        self.persist()
        self.note = (
            "Набор: " + ", ".join(cards[c]["name"] for c in result)
            if not k
            else ("Создано: " if fn == forge else "Разобрано: ") + cards[k]["name"]
        )

    def workshop(self):
        p = self.p
        self.header("Мастерская", "map")
        rect(35, 90, 1210, 110, ink)
        text(
            f"Ур. {level(p)}   •   Опыт {p['xp']%100}/100    •    Эхо {p['echo']}    •    Всего раундов: {p['rounds']}",
            58,
            120,
            20,
            mint,
            True,
        )
        text(
            "Лучшие раунды по главам:  "
            + "   /   ".join(str(n or "—") for n in p["best"]),
            58,
            164,
            17,
            white,
        )
        self.button(
            "3 карты • 250 золота", 959, 120, 262, lambda: self.trade(pack), True
        )
        keys = [k for k in cards if not k.startswith("F")]
        pages = (len(keys) + 5) // 6
        for i, k in enumerate(keys[6 * self.page : 6 * self.page + 6]):
            y = 214 + i * 62
            v = cards[k]
            price, stage = prices[v["rarity"]]
            rect(35, y, 1210, 57, ink)
            text(v["name"], 54, y + 28, 19, colors[faction(k)], True, w=320)
            text(
                f"В колоде {p['deck'].count(k)} / всего {p['owned'].get(k,0)}",
                390,
                y + 28,
                17,
                dim,
            )
            self.button(
                f"Разобрать  +{price//20} эха",
                678,
                y + 5,
                250,
                lambda k=k: self.trade(salvage, k),
            )
            self.button(
                (
                    f"Создать  −{price//5} эха"
                    if p["stage"] >= stage
                    else f"После боя {stage}"
                ),
                947,
                y + 5,
                267,
                lambda k=k: self.trade(forge, k),
            )
        for x, d in [(490, -1), (710, 1)]:
            self.button(
                "‹" if d < 0 else "›",
                x,
                603,
                78,
                lambda d=d: setattr(self, "page", (self.page + d) % pages),
            )
        text(f"{self.page+1} / {pages}", 640, 628, 18, white, True, True)

    def laboratory(self):
        self.header("Лаборатория", "map")
        text(
            "Используются только копии вне колоды. Слияние необратимо.",
            46,
            129,
            19,
            white,
            True,
        )
        for i, (a, b, m, g, k) in enumerate(recipes):
            y = 178 + i * 91
            rect(44, y, 1190, 78, ink)
            text(
                cards[a]["name"] + " + " + cards[b]["name"],
                67,
                y + 39,
                19,
                white,
                True,
                w=375,
            )
            text("→   " + cards[k]["name"], 450, y + 39, 20, mint, True)
            text(f"{g} золота   /   {m} мат.", 775, y + 39, 17, gold)
            self.button(
                "После боя 7" if not i and self.p["stage"] < 7 else "Создать",
                1020,
                y + 15,
                190,
                lambda i=i: self.make(i),
            )

    def make(self, i):
        if craft(self.p, i):
            self.persist()
            self.note = "Создано: " + cards[recipes[i][-1]]["name"]
        else:
            self.note = "Проверьте рецепт, ресурсы и свободные копии."

    def filter(self, i, n):
        self.filters[i] = (self.filters[i] + 1) % n
        self.page = 0

    def deck(self):
        self.header("Коллекция", "map")
        d = self.draft
        o = self.p["owned"]
        opts = [
            ["Все типы", "Существа", "Заклинания", "Ландшафты", "Герои"],
            ["Все редкости", "Common", "Rare", "Epic", "Legendary"],
            ["Все фракции"] + lands + ["Нейтральные"],
        ]
        for i, labels in enumerate(opts):
            self.button(
                labels[self.filters[i]],
                34 + i * 194,
                96,
                182,
                lambda i=i: self.filter(i, len(opts[i])),
            )
        a, b, c = self.filters
        keys = [
            k
            for k, v in cards.items()
            if (
                not a
                or a
                == (
                    1
                    if v["hp"]
                    else 2 if k.startswith("SP") else 3 if k.startswith("L") else 4
                )
            )
            and (not b or opts[1][b] == v["rarity"])
            and (not c or faction(k) == "CSBIN"[c - 1])
        ]
        pages = max(1, (len(keys) + 11) // 12)
        text(
            f'{len(d)} / 30    •    Средняя цена {sum(cards[k]["cost"] for k in d)/max(1,len(d)):.1f}',
            666,
            119,
            18,
            white,
            True,
        )
        self.button("Сохранить", 1030, 96, 215, self.keep, True)
        text(
            "Одна фракция: рывок в чётный ход или при пустом поле",
            32,
            636,
            14,
            mint,
            w=438,
        )
        for i, k in enumerate(keys[12 * self.page : 12 * self.page + 12]):
            x = 34 + i % 3 * 408
            y = 161 + i // 3 * 110
            v = cards[k]
            col = colors[faction(k)]
            rect(x, y, 394, 100, ink, 13, col if d.count(k) else edge)
            text(f"{v['cost']}  {v['name']}", x + 12, y + 22, 17, col, True, w=275)
            text(v["text"], x + 12, y + 50, 15, white, w=367)
            text(
                f"{v['atk']}/{v['hp']}    {v['rarity']}    •    в колоде {d.count(k)} из {o.get(k,0)}",
                x + 12,
                y + 78,
                15,
                dim,
                w=247,
            )
            if not k.startswith("F"):
                price, stage = prices[v["rarity"]]
                self.button(
                    f"Купить {price}" if self.p["stage"] >= stage else f"После {stage}",
                    x + 268,
                    y + 60,
                    116,
                    lambda k=k: self.buy(k),
                    h=31,
                )
            self.button(
                "−",
                x + 300,
                y + 6,
                40,
                lambda k=k: d.remove(k) if k in d else None,
                h=31,
            )
            self.button(
                "+",
                x + 345,
                y + 6,
                40,
                lambda k=k: (
                    d.append(k)
                    if d.count(k) < min(2, o.get(k, 0)) and len(d) < 30
                    else None
                ),
                h=31,
            )
        for t, x, step in [("‹", 500, -1), ("›", 710, 1)]:
            self.button(
                t,
                x,
                614,
                65,
                lambda step=step: setattr(self, "page", (self.page + step) % pages),
            )
        text(f"{self.page+1} / {pages}", 638, 636, 18, white, True, True)

    def buy(self, k):
        if buy(self.p, k):
            self.persist()
            self.note = "Куплено: " + cards[k]["name"]
        else:
            self.note = "Недостаточно золота или не пройден нужный этап."

    def keep(self):
        if valid(self.draft, self.p["owned"]):
            self.p["deck"] = self.draft.copy()
            self.persist()
            self.go("map")
        else:
            self.note = "Нужно 20–30 карт, существо за 1–3, до 8 карт фракции в смешанной колоде и до 1 героической."

    def act(self, *args):
        if self.b.turn or self.b.win is not None:
            return
        if self.lesson is not None and args != LESSONS[self.lesson][0]:
            self.note = "Повторите шаг. ПКМ отменяет выбор."
            self.sel = None
            return
        if self.b.act(*args):
            if self.lesson is not None:
                if self.b.turn:
                    self.b.act("end")
                self.lesson += 1
                if self.lesson == len(LESSONS):
                    self.lesson = None
                    self.go("home")
                    self.note = "Тренировка завершена. Вы готовы к кампании!"
                    return
            self.sel = None
            self.note = ""
            self.offset = 0
            self.next = pg.time.get_ticks() + self.delay
        else:
            kind = args[0]
            a = self.b.s[0]
            if not self.b.round:
                self.note = "Сначала выставьте существо стоимостью 1–3."
            elif kind == "play" and cards[a.hand[args[1]]]["cost"] > a.energy:
                self.note = "Не хватает энергии. Завершите ход или выберите более дешёвую карту."
            elif (
                kind in ("flip", "attack", "drag")
                and a.row[args[1]]
                and a.row[args[1]].tired
            ):
                self.note = "Боец отдыхает до следующего хода."
            elif kind == "hero" and a.cd:
                self.note = "Способность пока недоступна."
            elif kind == "hero":
                self.note = "Финн: выберите бойца. Джейк: нужна кукуруза. BMO: освободите энергию."
            elif kind == "flip":
                self.note = "Проверьте, есть ли у бойца активный флюп, и выберите подходящую цель."
            else:
                self.note = "Неверная цель. Проверьте дорожку и описание карты."

    def target(self, p, j):
        if self.sel:
            self.act(*self.sel, j)
        elif not p and self.b.s[0].row[j]:
            self.sel = (self.mode, j)

    def board(self):
        b = self.b
        self.effects.observe(b, self.sound)
        a, e = b.s
        rect(0, 0, W, H, ink, 0)
        text(stages[b.level][0] + f"    ♥ {e.hp}/{e.cap}", 32, 33, 23, red, True, w=292)
        text(stages[b.level][1], 335, 22, 17, dim)
        info = (
            f"Рывок первого призыва: каждый {b.rush_interval}-й ход"
            if b.rush_interval
            else "Пустое поле → добор доступного бойца"
        )
        if b.level == 7:
            info = (
                f"Фаза {b.phase}/3   •   Рывок каждый ход   •   Бум раз в {3 if b.phase==1 else 2} х."
                + ("   •   Добор ×2" if b.phase == 3 else "")
            )
        if b.specialty and not b.turn and b.rush:
            info = "Одна фракция • первый профильный боец получит рывок"
        text(info, 335, 49, 16, gold, w=590)
        self.button("Правила", 953, 12, 133, lambda: self.overlay("help"))
        self.button(
            "В меню" if self.lesson is not None else "Сдаться",
            1098,
            12,
            148,
            self.surrender,
        )
        for j, l in enumerate(b.land):
            x = 31 + 226 * j
            col = colors["CSBI"[l]]
            rect(x, 78, 214, 339, panel, 19)
            text(lands[l], x + 107, 245, 18, col, True, True)
            for p, y in [(1, 85), (0, 269)]:
                if b.s[p].forts[j]:
                    text(
                        f"♜ {b.s[p].forts[j]}",
                        x + 32 + 150 * p,
                        245,
                        16,
                        gold,
                        True,
                        True,
                    )
                u = b.s[p].row[j]
                box = rect(
                    x + 7,
                    y,
                    200,
                    140,
                    ink,
                    15,
                    (
                        gold
                        if self.sel in [("attack", j), ("flip", j)] and not p
                        else edge
                    ),
                )
                self.buttons.append((box, lambda p=p, j=j: self.target(p, j)))
                if u:
                    v = cards[u.k]
                    tint = colors[faction(u.k)]
                    bob = (
                        round(2 * math.sin(pg.time.get_ticks() / 370 + j))
                        if not u.tired
                        else 0
                    )
                    effect = self.effects.active.get((p, j))
                    if effect and effect[1] == "Ход":
                        progress = min(1, (pg.time.get_ticks() - effect[0]) / 240)
                        bob += round((14 if p else -14) * math.sin(math.pi * progress))
                    screen.blit(portrait(u.k, tint), (x + 63, y + 23 + bob))
                    for n, (on, c) in enumerate(
                        [
                            (u.shield, gold),
                            (u.ice, colors["I"]),
                            (u.poison, colors["B"]),
                        ]
                    ):
                        if on:
                            pg.draw.circle(screen, c, (x + 107, y + 59), 37 + 3 * n, 2)
                    text(v["name"], x + 107, y + 17, 16, white, True, True, 184)
                    text(
                        f"{b.power(p,j)} ATK     {u.hp} HP",
                        x + 107,
                        y + 106,
                        17,
                        tint,
                        True,
                        True,
                    )
                    text(
                        ("Щит " if u.shield else "")
                        + ("Яд " if u.poison else "")
                        + ("Лёд" if u.ice else "Отдых" if u.tired else "Готов"),
                        x + 107,
                        y + 126,
                        13,
                        dim,
                        False,
                        True,
                    )
                    if box.collidepoint(mouse()):
                        self.hint = v["text"]
                else:
                    text("+", x + 107, y + 70, 32, edge, False, True)
        text(
            f"{heroes[b.hero]}   ♥ {a.hp}/{a.cap}      Энергия  {a.energy}      Флюп  {a.meter}/5",
            34,
            457,
            20,
            mint,
            True,
            w=500,
        )
        self.button(
            "Атака", 550, 433, 110, lambda: self.switch("attack"), self.mode == "attack"
        )
        self.button(
            "Флюп", 670, 433, 110, lambda: self.switch("flip"), self.mode == "flip"
        )
        self.button(
            "Сила",
            790,
            433,
            126,
            lambda: self.select(("hero", 0)),
            self.sel == ("hero", 0),
        )
        if pg.Rect(790, 433, 126, 46).collidepoint(mouse()):
            status = (
                "использовано"
                if a.cd and b.hero == 0
                else f"осталось ходов: {a.cd}" if a.cd else "готово"
            )
            self.hint = abilities[b.hero] + " • " + status
        rect(947, 79, 300, 338, panel)
        text(
            "Ход "
            + str(b.round)
            + "   /   "
            + ("Противник" if b.turn else "Вы" if b.round else "Старт"),
            969,
            110,
            20,
            gold,
            True,
        )
        text(f"Урон герою   {b.pressure}/2", 969, 148, 17, white, True)
        for n in range(2):
            rect(1144 + 43 * n, 141, 36, 14, red if n < b.pressure else ink, 6)
        text(f"Лечение: вы {a.recovery}  /  враг {e.recovery}", 969, 178, 16, mint)
        text("ЖУРНАЛ БОЯ", 969, 211, 14, dim, True)
        for i, t in enumerate(b.log[-6:]):
            text(t, 969, 240 + 28 * i, 16, white, w=258)
        self.button(
            "Завершить ход" if not b.turn else "Ход соперника…",
            947,
            433,
            300,
            lambda: self.act("end"),
            not b.turn,
        )
        self.offset = min(self.offset, max(0, len(a.hand) - 7))
        self.button(
            "‹", 20, 542, 44, lambda: setattr(self, "offset", max(0, self.offset - 1))
        )
        self.button(
            "›", 1216, 542, 44, lambda: setattr(self, "offset", self.offset + 1)
        )
        for i, k in enumerate(a.hand[self.offset : self.offset + 7]):
            n = i + self.offset
            x = 76 + 162 * i
            v = cards[k]
            ok = cheap(k) if not b.round else a.energy >= v["cost"]
            sel = self.sel == ("play", n)
            y = 493 - 9 * sel
            col = colors[faction(k)]
            box = rect(x, y, 151, 155, panel, 15, gold if sel else col if ok else edge)
            rect(x + 118, y + 12, 21, 6, RARITY[v["rarity"]], 3)
            dot(x + 23, y + 23, 16, col if ok else dim)
            text(v["cost"], x + 23, y + 23, 18, ink, True, True)
            text(v["name"], x + 75, y + 109, 16, white, True, True, 139)
            if v["hp"]:
                screen.blit(portrait(k, col), (x + 32, y + 20))
                label = f"{v['atk']} ATK   {v['hp']} HP"
            else:
                text("✦", x + 75, y + 55, 54, col, True, True)
                label = "Ландшафт" if k[0] == "L" else "Заклинание"
            text(label, x + 75, y + 134, 15, col, True, True)
            self.buttons.append((box, lambda n=n: self.select(("play", n))))
            if box.collidepoint(mouse()):
                self.hint = v["name"] + "   /   " + v["text"]
        if not self.hint:
            self.hint = (
                "Выберите существо ценой 1–3, затем нижнюю ячейку. Первый призыв бесплатный."
                if not b.round
                else (
                    "Укажите дорожку цели. Правая кнопка отменяет выбор."
                    if self.sel
                    else "Цена карты списывается из энергии. Тяните бойца вверх для атаки с добором или выберите «Флюп» вместо удара."
                )
            )

        if (
            b.level == 0
            and not b.turn
            and not self.sel
            and b.round
            and self.hint.startswith("Цена")
        ):
            self.hint = [
                "Энергия растёт на 1 за ход. Атакуйте бойцом и нажмите «Завершить ход».",
                "Тяните бойца на ячейку напротив: первая такая атака даёт заклинание.",
                "Флюп заменяет атаку. Выберите «Флюп», готового бойца с активным умением и цель.",
                "Уничтожайте бойцов и атакуйте пустые дорожки: до 2 урона герою за ход.",
            ][min(3, b.round - 1)]
        if self.lesson is not None:
            _, tip, box = LESSONS[self.lesson]
            self.hint = f"{self.lesson+1}/5   •   " + tip
            pg.draw.rect(screen, mint, pg.Rect(box).inflate(6, 6), 3, border_radius=12)
        self.effects.draw(screen, text)
        if self.drag and self.sel:
            pg.draw.line(screen, gold, self.drag, mouse(), 3)
            dot(*mouse(), 6, gold)

    def select(self, pair):
        self.sel = None if self.sel == pair else pair
        self.note = ""

    def switch(self, m):
        self.mode = m
        self.sel = None
        self.note = ""

    def surrender(self):
        if self.lesson is not None:
            self.lesson = None
            self.go("home")
            return
        if self.b.win is None:
            self.b.win = 1

    def update(self):
        if self.scene != "battle":
            return
        b = self.b
        if b.win != None:
            l = b.level
            self.p["rounds"] += b.round
            fresh = l == self.p["stage"]
            self.result = "Поражение"
            if b.win == 0:
                reward(self.p, l, b.round)
                self.result = "Победа   /   " + (
                    cards[stages[l][3]]["name"] + f"  +{stages[l][2]} золота"
                    if fresh
                    else "+25 золота и материал"
                )
            else:
                self.p["losses"] += 1
            self.persist()
            self.go("result")
        elif b.turn and pg.time.get_ticks() >= self.next:
            b.bot()
            self.next = pg.time.get_ticks() + self.delay

    def settings(self, key):
        if key:
            self.sound = not self.sound
        else:
            self.delay = 180 if self.delay == 440 else 440
        try:
            Path("save.settings").write_text(
                json.dumps(dict(sound=self.sound, fast=self.delay == 180))
            )
        except OSError:
            self.note = "Не удалось сохранить настройки."

    def draw(self):
        self.buttons = []
        self.hint = ""
        screen.blit(bg, (0, 0))
        s = self.scene
        if s == "home":
            self.menu()
        elif s == "confirm":
            rect(192, 162, 896, 383, ink, 26)
            text("Начать заново?", 640, 233, 36, gold, True, True)
            text(
                "После выбора героя прежний профиль будет заменён.",
                640,
                325,
                21,
                white,
                True,
                True,
            )
            self.button("Отмена", 319, 418, 295, lambda: self.go("home"), True)
            self.button("К выбору героя", 666, 418, 295, lambda: self.go("hero"))
        elif s == "hero":
            self.choose()
        elif s == "map":
            self.campaign()
        elif s == "deck":
            self.deck()
        elif s == "workshop":
            self.workshop()
        elif s == "lab":
            self.laboratory()
        elif s == "battle":
            self.board()
        elif s == "result":
            rect(190, 155, 900, 410, ink, 30)
            text(self.result, 640, 255, 36, gold, True, True, 850)
            text(
                f"Уровень {level(self.p)}   •   Опыт {self.p['xp']%100}/100   •   Эхо {self.p['echo']}",
                640,
                395,
                17,
                mint,
                True,
                True,
            )
            final = self.b.level == 7 and self.b.win == 0
            text(
                (
                    "Вы — чемпион!   •   Конец   /   Спасибо за игру"
                    if final
                    else f"Ходов: {self.b.round}"
                ),
                640,
                340,
                24,
                white,
                True,
                True,
            )
            self.button("К карте", 366, 440, 250, lambda: self.go("map"), True)
            self.button("Повторить", 660, 440, 250, lambda: self.fight(self.b.level))
        elif s == "settings":
            self.header("Настройки")
            self.button(
                "Звук: " + ("вкл" if self.sound else "выкл"),
                430,
                265,
                420,
                lambda: self.settings(True),
            )
            self.button(
                "Темп ИИ: " + ("обычный" if self.delay == 440 else "быстрый"),
                430,
                335,
                420,
                lambda: self.settings(False),
            )
        elif s == "help":
            self.header("Правила и словарь", self.prev)
            rect(60, 105, 1160, 532, ink)
            for i, t in enumerate(
                [
                    "01    Снизьте HP чемпиона до нуля. Без бойцов вы получаете подкрепление, если оно есть.",
                    "02    Сначала бесплатно выставьте бойца ценой 1–3 в нижнюю ячейку.",
                    "03    В начале хода доберите карту. Энергия восстанавливается и растёт с 1 до 10.",
                    "04    Карта → дорожка. Новый боец отдыхает до следующего хода, кроме бойцов с рывком.",
                    "05    Убийство или удар в пустую линию: −1 HP герою, до 2 за ход. Лечение героя: 2 HP за бой.",
                    "06    Перетащите бойца на врага, чтобы также получить заклинание его фракции.",
                    "07    Флюп → боец → цель: способность вместо атаки. Пять заклинаний дают бесплатную карту.",
                    "08    Сила → дорожка: навык героя. Наведите курсор для описания. ПКМ — отмена.",
                    "09    Щит гасит удар. Яд: −1 HP три хода. Лёд: пропуск действия. Провокация отвлекает удары.",
                    "10    Кукуруза: +1 ATK, конфеты: +1 HP, болото: лечение, лёд: шанс заморозки для своей фракции.",
                    "11    Башня на четвёртой линии блокирует прямой удар. Разрушение: −1 HP герою.",
                    "12    Одна фракция: рывок в чётный ход или без бойцов. Болото: также при исчерпанном лечении.",
                    "13    Бонусы бойца: до +4 ATK и +6 HP постоянно. Одна массовая доп. атака за ход.",
                ]
            ):
                text(
                    t, 94, 132 + 39 * i, 19, mint if i in (0, 5, 10) else white, w=1080
                )
        if self.unsaved:
            self.button(
                "Не удалось записать профиль. Проверьте права и нажмите для повтора.",
                185,
                666,
                910,
                self.persist,
                h=42,
                c=red,
            )
        elif self.note or self.hint:
            text(
                self.note or self.hint,
                640,
                689,
                17,
                red if self.note else white,
                True,
                True,
                1230,
            )

    def event(self, e):
        if e.type == pg.QUIT:
            sys.exit()
        if e.type == pg.MOUSEBUTTONDOWN:
            self.drag = None
            if e.button == 3:
                self.sel = None
                self.note = ""
                return
            if e.button != 1:
                return
            pos = mouse(e.pos)
            for box, fn in reversed(self.buttons):
                if box.collidepoint(pos):
                    if self.scene == "battle" and self.b.turn and 65 < pos[1] < 666:
                        return
                    if self.scene == "battle" and not self.sel and not self.b.turn:
                        self.drag = pos
                    previous = self.scene
                    fn()
                    if self.scene != previous:
                        self.buttons = []
                        self.drag = None
                    if self.sound and beep:
                        beep.play()
                    break
        if e.type == pg.MOUSEBUTTONUP and e.button == 1 and self.drag:
            x, y = mouse(e.pos)
            self.drag = None
            if self.scene == "battle" and self.sel and 31 <= x < 935 and 85 <= y <= 409:
                kind, i = self.sel
                j = (x - 31) // 226
                if kind == "play" or kind == "attack" and y < 225:
                    self.act("drag" if kind == "attack" else kind, i, j)


def mouse(pos=None):
    return logical(pos or pg.mouse.get_pos(), window.get_size())


def init():
    global window, screen, bg, beep
    pg.mixer.pre_init(44100, -16, 1)
    pg.init()
    window = pg.display.set_mode((W, H), pg.RESIZABLE)
    pg.display.set_caption("Путь к Джейку")
    screen = pg.Surface((W, H))
    bg = scenery()
    beep = (
        pg.mixer.Sound(
            buffer=array(
                "h",
                (int(3000 * math.sin(i * 0.08) * (1 - i / 3000)) for i in range(3000)),
            )
        )
        if pg.mixer.get_init()
        else None
    )


if __name__ == "__main__":
    init()
    app = App()
    if "--smoke" in sys.argv:
        app.draw()
        pg.quit()
        sys.exit(0)
    clock = pg.time.Clock()
    while True:
        app.update()
        app.draw()
        for e in pg.event.get():
            app.event(e)
        present(screen, window)
        pg.display.flip()
        clock.tick(60)
