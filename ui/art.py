"""Cached vector miniatures and non-blocking changes on the battlefield."""

from functools import lru_cache
from array import array
import math
import pygame as pg

RARITY = {
    "Common": "#9fb7cc",
    "Rare": "#51cafa",
    "Epic": "#d598ff",
    "Legendary": "#ffd15a",
}
INK = "#13203b"


@lru_cache(None)
def portrait(key, color):
    s = pg.Surface((192, 156), pg.SRCALPHA)

    def circle(x, y, r, c):
        pg.draw.circle(s, c, (x, y), r)

    def poly(c, *ps):
        pg.draw.polygon(s, c, ps)

    ivory = "#fff4dc"
    accent = {
        "B": "#306550",
        "N": "#745796",
        "I": "#3867bc",
        "C": "#bf632f",
        "S": "#b6396d",
    }[key[0]]
    index = int(key[-1])
    circle(96, 87, 63, INK)
    for d in (-1, 1):
        x = 96 + d * 49
        if key in ("I04", "B03", "I01"):
            poly(
                accent,
                (x, 95),
                (x + d * 45, 24),
                (x + d * 39, 100),
                (x + d * 25, 85),
                (x, 110),
            )
        elif key in ("B05", "C01", "B02", "N03", "N01"):
            circle(x, 55, 30 if key != "N03" else 43, accent)
            circle(x, 55, 19, color)
        else:
            poly(accent, (x - d * 32, 55), (x + d * 16, 5 + index * 3), (x + d * 9, 85))
    pg.draw.rect(s, color, (36, 28, 120, 114), border_radius=22 + index * 6)
    pg.draw.rect(s, INK, (48, 63, 96, 60), border_radius=24)
    for d in (-1, 1):
        circle(96 + d * 23, 88, 8, ivory)
        circle(96 + d * 23, 86, 3, color)
        if key in ("B03", "I04", "C06"):
            poly(ivory, (91 + d * 23, 117), (101 + d * 23, 117), (96 + d * 23, 135))
    if key in ("C02", "S01", "S05", "I02", "C06"):
        poly(
            accent,
            (25, 64),
            (39, 28),
            (96, 12),
            (153, 28),
            (167, 64),
            (103, 58),
            (96, 87),
            (89, 58),
        )
        circle(96, 39, 11, ivory)
    elif key in ("C04", "C05", "I05", "B05"):
        poly(accent, (37, 43), (75, 4), (117, 4), (155, 43))
        pg.draw.rect(s, accent, (12, 36, 168, 17), border_radius=8)
    elif key in ("B02", "N03", "N01", "C01", "N02"):
        pg.draw.rect(
            s,
            accent,
            (74, 101, 44, 48 if key.startswith("N0") and key != "N02" else 26),
            border_radius=12,
        )
        for x in (88, 104):
            circle(x, 112, 4, INK)
    else:
        for x in range(index):
            circle(96 + (2 * x - index + 1) * 7, 46, 5, accent)
    if key == "S04":
        pg.draw.rect(s, ivory, (88, 16, 16, 42))
        pg.draw.rect(s, ivory, (75, 29, 42, 16))
    return pg.transform.smoothscale(s, (88, 72))


@lru_cache(None)
def tone(freq):
    return pg.mixer.Sound(
        buffer=array(
            "h",
            (
                int(2400 * math.sin(i * math.tau * freq / 44100) * (1 - i / 5500))
                for i in range(5500)
            ),
        )
    )


class Effects:
    def __init__(self):
        self.last = {}
        self.active = {}

    def observe(self, battle, sound):
        now = pg.time.get_ticks()
        for p, side in enumerate(battle.s):
            for j, u in enumerate(side.row):
                key = (p, j)
                old = self.last.get(key)
                new = (u, u.hp, u.tired, u.shield, u.ice, u.poison) if u else None
                self.last[key] = new
                if old == new:
                    continue
                if not new:
                    label, c, n = "Уход", "#ff987c", 152
                elif not old or old[0] is not u:
                    label, c, n = "Призыв", "#ffdb74", 523
                elif new[1] != old[1]:
                    delta = new[1] - old[1]
                    label = f"{delta:+} HP"
                    c, n = ("#7ef4be", 740) if delta > 0 else ("#ff9578", 196)
                elif u.ice:
                    label, c, n = "Лёд", "#87dbff", 890
                elif u.shield != old[3]:
                    label, c, n = "Щит", "#ffe388", 659
                elif u.poison:
                    label, c, n = "Яд", "#b8ea79", 277
                elif u.tired:
                    label, c, n = "Ход", "#fff3ce", 330
                else:
                    continue
                self.active[key] = (now, label, c)
                if sound and pg.mixer.get_init():
                    tone(n).play()

    def draw(self, screen, text):
        for (p, j), (start, label, c) in list(self.active.items()):
            t = (pg.time.get_ticks() - start) / 470
            if t >= 1:
                del self.active[p, j]
                continue
            x = 138 + 226 * j
            y = (155 if p else 339) - int(t * 32)
            for i in range(8):
                a = i * math.pi / 4 + t
                radius = 35 + 42 * t
                pg.draw.circle(
                    screen,
                    c,
                    (int(x + math.cos(a) * radius), int(y + math.sin(a) * radius)),
                    int(4 * (1 - t)) + 1,
                )
            pg.draw.rect(screen, INK, (x - 44, y - 14, 88, 28), border_radius=10)
            text(label, x, y, 16, c, True, True)
