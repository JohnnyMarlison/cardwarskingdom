import json, random
from .combat import resolve
from pathlib import Path
from collections import Counter
from dataclasses import dataclass

DATA = Path(__file__).resolve().parents[1] / "data"


def load(name):
    return json.loads((DATA / name).read_text(encoding="utf8"))


cards = load("cards.json")
stages = load("campaign.json")
balance = load("balance.json")
heroes = ["Финн", "Джейк", "BMO"]
lands = ["Кукуруза", "Конфеты", "Болото", "Лёд"]


def starter(h):
    return (
        "C02 S02 B03 I04 SP01 S05 C03 "
        + ["N02 B01 S03", "C01 C05 S03", "I01 SP04 S04"][h]
    ).split() * 2


def cheap(k):
    return cards[k]["hp"] and cards[k]["cost"] <= 3


def faction(k):
    if k.startswith("L"):
        return "CSBI"[int(k[-1]) - 1]
    if k.startswith("SP"):
        return "NSCIBSBNCISN"[int(k[-2:]) - 1]
    return k[0]


def valid(deck, owned):
    counts = Counter(faction(k) for k in deck if k in cards and faction(k) in "CSBI")
    if len(counts) > 1 and max(counts.values()) > 8:
        return False
    return (
        20 <= len(deck) <= 30
        and all(
            k in cards and n <= min(2, owned.get(k, 0))
            for k, n in Counter(deck).items()
        )
        and sum(k.startswith("F") for k in deck) <= 1
        and any(map(cheap, deck))
    )


@dataclass
class Unit:
    k: str
    atk: int
    hp: int
    cap: int
    tired: bool = True
    shield: bool = False
    ice: bool = False
    poison: int = 0
    temp: int = 0
    bonus: int = 0
    spell_available: bool = True

    def hit(self, n):
        if self.shield:
            self.shield = False
        else:
            self.hp -= n

    def heal(self, n):
        self.hp = min(self.cap, self.hp + n)

    def grow(self, n):
        self.hp += n
        self.cap += n


class Side:
    def __init__(self, deck, rng):
        self.deck = deck.copy()
        rng.shuffle(self.deck)
        self.rng = rng
        self.hand = []
        self.bin = []
        self.row = [None] * 4
        self.hp = self.cap = 20
        self.recovery = 2
        self.energy = self.meter = self.cd = 0
        for _ in range(4):
            self.draw()
        if not any(map(cheap, self.hand)):
            i = next(i for i, k in enumerate(self.deck) if cheap(k))
            self.hand[0], self.deck[i] = self.deck[i], self.hand[0]

    def heal(self, amount):
        gain = min(self.cap - self.hp, amount, self.recovery)
        self.recovery -= gain
        self.hp += gain

    def draw(self):
        if not self.deck:
            self.deck, self.bin = self.bin, []
            self.rng.shuffle(self.deck)
        if self.deck:
            self.hand.append(self.deck.pop())

    def units(self):
        return list(filter(None, self.row))


class Battle:
    def __init__(self, level, hero, deck, seed=None):
        self.r = random.Random(seed)
        self.level = level
        self.hero = hero
        self.s = [Side(d, self.r) for d in (deck, stages[level][4].split())]
        self.turn = 0
        self.pressure = 0
        self.phase = 1
        config = balance[level]
        self.rush_interval = config[2]
        self.rush = False
        for side, hp in zip(self.s, config[:2]):
            side.hp = side.cap = hp
        for side in self.s:
            side.forts = [0, 0, 0, 6 if level >= 5 else 0]
        self.round = 0
        self.land = [0] * 4 if level == 1 else list(range(4))
        self.win = None
        self.log = []

    def terrain(self, i):
        for s in self.s:
            u = s.row[i]
            if u:
                b = int(self.land[i] == 1 and u.k[0] == "S") + int(
                    self.land[i] == 0 and u.k == "C04"
                )
                u.cap += b - u.bonus
                u.hp = min(u.cap, u.hp + max(0, b - u.bonus))
                u.bonus = b

    def power(self, p, i):
        u = self.s[p].row[i]
        return u.atk + u.temp + int(self.land[i] == 0 and u.k[0] == "C")

    def breach(self, victim):
        if self.pressure < 2:
            self.log.append(
                ("Вы" if victim is self.s[0] else "Враг") + " • чемпион −1 HP"
            )
            self.pressure += 1
            victim.hp = max(0, victim.hp - 1)

    def clean(self):
        for p, s in enumerate(self.s):
            for i, u in enumerate(s.row):
                if u and u.hp <= 0:
                    s.bin.append(u.k)
                    s.row[i] = None
                    if p != self.turn:
                        self.breach(s)
            if s.hp <= 0:
                self.win = 1 - p

    def reinforce(self, side):
        # Search the existing draw pile and discard, never duplicate a card.
        if side.units():
            return
        for pile in (side.deck, side.bin):
            for n, k in enumerate(pile):
                if cards[k]["hp"] and cards[k]["cost"] <= side.energy:
                    side.hand.append(pile.pop(n))
                    self.log.append("Подкрепление: " + cards[k]["name"])
                    return

    def start(self):
        p = self.turn
        a, b = self.s[p], self.s[1 - p]
        self.pressure = 0
        self.round += int(not p)
        a.energy = min(10, self.round)
        a.cd = max(0, a.cd - 1)
        a.draw()
        for u in a.units():
            u.tired = u.ice
            u.ice = False
            if u.poison:
                u.hit(1)
                u.poison -= 1
        self.clean()
        self.reinforce(a)
        if p and self.level == 7:
            phase = 1 + int(a.hp * 3 <= 2 * a.cap) + int(a.hp * 3 <= a.cap)
            if phase > self.phase:
                self.phase = phase
                a.draw()
                self.log.append(f"Джейк: фаза {phase}")

            if self.phase == 3 and self.round % 2 == 0:
                a.draw()
        self.rush = bool(
            p and self.rush_interval and self.round % self.rush_interval == 0
        )
        if self.level == 5:
            if self.r.randrange(2):
                a.draw()
            else:
                a.energy = min(10, a.energy + 1)
        if p and self.round % (2 if self.phase >= 2 else 3) == 0:
            if self.level == 4 and b.units():
                self.r.choice(b.units()).ice = True
            if self.level >= 6:
                self.boom(a)
                self.log.append("Бум: +3 ATK кукурузе")

    def boom(self, a):
        for u in a.units():
            u.temp += 3 * (u.k[0] == "C")

    def act(self, kind, i=0, j=0):
        if self.win != None or not 0 <= j < 4 or i < 0:
            return False
        p = self.turn
        a, b = self.s[p], self.s[1 - p]
        x, y = a.row[j], b.row[j]
        msg = ["Вы", "Враг"][p] + ": "
        if kind == "play":
            if i >= len(a.hand):
                return False
            k = a.hand[i]
            d = cards[k]
            cost = d["cost"]
            msg += d["name"]
            if not self.round:
                if not cheap(k):
                    return False
                cost = 0
            if cost > a.energy:
                return False
            if d["hp"]:
                if x:
                    return False
                hp = d["hp"] + 2 * (p and self.level == 2)
                a.row[j] = Unit(
                    k, d["atk"], hp, hp, k not in ("I04", "S03"), k == "S02"
                )
                if self.rush:
                    a.row[j].tired = False
                    self.rush = False
                    msg += " • рывок"
                self.terrain(j)
            else:
                if (
                    k in "SP01 SP04 SP05 SP07 F01".split()
                    and not y
                    or k in "SP02 SP03 SP06 SP08 SP11".split()
                    and not x
                ):
                    return False
                if k.startswith("L"):
                    self.land[j] = int(k[-1]) - 1
                    self.terrain(j)
                elif k == "SP01":
                    y.hit(3)
                elif k == "SP02":
                    x.heal(4)
                elif k == "SP03":
                    if x.k[0] != "C":
                        return False
                    x.atk += 2
                elif k == "SP04":
                    y.ice = True
                elif k == "SP05":
                    y.hit(2)
                    y.poison = 3
                elif k == "SP06":
                    x.shield = True
                elif k == "SP07":
                    y.hit(2)
                    a.heal(2)
                elif k == "SP08":
                    a.hand.append(x.k)
                    a.row[j] = None
                elif k == "SP11":
                    x.grow(3)
                elif k == "SP12":
                    if not b.units():
                        return False
                    self.r.choice(b.units()).hit(2)
                elif k == "F01":
                    y.hit(4)
                elif k == "F02":
                    self.boom(a)
                elif k in ("F04", "SP10"):
                    for u in b.units():
                        u.hit(2 if k == "F04" else 1)
                        u.ice |= k == "SP10"
                elif k in ("F03", "F05"):
                    for u in a.units():
                        if k == "F03":
                            u.heal(5)
                        else:
                            u.shield = True
                elif k in ("SP09", "F06"):
                    for lane, u in enumerate(a.row):
                        if u and (k == "F06" or u.k[0] == "C"):
                            self.strike(lane, safe=k == "F06")
                a.bin.append(k)
                if k.startswith("SP"):
                    a.meter += 1
                    if a.meter == 5:
                        a.meter = 0
                        a.hand.append(
                            self.r.choice(
                                [["F01", "F06"], ["F02", "F04"], ["F03", "F05"]][
                                    1 if p else self.hero
                                ]
                            )
                        )
            a.energy -= cost
            a.hand.pop(i)
            if not self.round:
                self.turn = 1 - p
                if not p:
                    return self.act(
                        "play",
                        next(n for n, c in enumerate(b.hand) if cheap(c)),
                        (j + 2) % 4,
                    )
                self.start()
                return True
        elif not self.round:
            return False
        elif kind == "hero":
            if p or a.cd:
                return False
            if self.hero == 0:
                if not x:
                    return False
                x.temp += 2
            elif self.hero == 1:
                self.boom(a)
            else:
                a.energy = min(10, a.energy + 2)
            a.cd = 3 if self.hero else 999
            msg += heroes[self.hero]
        elif kind == "end":
            for u in a.units():
                u.temp = 0
            self.turn = 1 - p
            self.start()
            return True
        else:
            if i >= 4 or not (u := a.row[i]) or u.tired:
                return False
            k = u.k
            msg += cards[k]["name"]
            if kind in ("attack", "drag"):
                if k == "I03" or i != j:
                    return False
                self.strike(i)
                msg += " → " + str(i + 1)
                if kind == "drag" and u.spell_available:
                    u.spell_available = False
                    a.hand.append(
                        dict(C="SP03", S="SP06", I="SP04", B="SP07", N="SP01")[k[0]]
                    )
            elif kind == "flip":
                if k in ("C01", "S04") and x:
                    if k == "C01":
                        x.atk += 1
                    else:
                        x.heal(3)
                elif k == "C03" and b.forts[j]:
                    self.siege(b, j, self.power(p, i) * 3)
                elif k == "C02" and not x:
                    a.row[i], a.row[j] = None, u
                    self.terrain(j)
                elif k == "S01":
                    u.grow(2)
                elif k in ("B02", "N02"):
                    a.draw()
                elif k == "N01":
                    a.energy = min(10, a.energy + 1)
                elif k == "B05" and y:
                    y.poison = 3
                elif k == "I01" and y:
                    y.ice = True
                elif k in ("I05", "N03"):
                    for v in b.units():
                        if k == "I05":
                            v.ice = True
                        else:
                            v.hit(2)
                elif k in ("S05", "C06"):
                    for v in a.units():
                        if k == "S05":
                            v.atk += 1
                            v.grow(1)
                        elif v.k[0] == "C":
                            v.atk += 2
                else:
                    return False
            else:
                return False
            u.tired = True
        self.log.append(msg)
        self.clean()
        return True

    def siege(self, side, lane, power):
        loss = min(side.forts[lane], power)
        side.forts[lane] -= loss
        self.log.append(f"Башня {lane+1}: −{loss} HP")
        if not side.forts[lane]:
            self.log.append("Башня разрушена")
            self.breach(side)

    def strike(self, i, safe=False):
        p = self.turn
        a, b = self.s[p], self.s[1 - p]
        u = a.row[i]
        v = b.row[i]
        if u.k == "I03":
            return
        if u.k not in ("B04", "I02"):
            v = next((t for t in b.units() if t.k in ("C05", "I03") and t.hp > 0), v)
        damage = 1
        if v:
            if v.hp <= 0:
                return
            impact = resolve(u, v, self.power(p, i), self.r, safe)
            damage = impact.damage
            self.log.append(
                f"{cards[v.k]['name']}: −{damage} HP"
                + (" • крит" if impact.critical else "")
            )
            if impact.counter:
                self.log.append("Ответ: −1 HP")
            if u.k == "B01":
                v.poison = 3
            if u.k[0] == "I" and self.land[i] == 3 and self.r.random() < 0.1:
                v.ice = True
        elif b.forts[i]:
            self.siege(b, i, self.power(p, i))
            return
        else:
            self.breach(b)
        a.heal(
            (damage if u.k == "B03" else 0)
            + int(self.land[i] == 2 and u.k[0] == "B")
            + int(p and self.level == 3),
        )

    def bot(self):
        p = self.turn
        a, b = self.s[p], self.s[1 - p]
        for n in sorted(range(len(a.hand)), key=lambda n: -cards[a.hand[n]]["cost"]):
            k = a.hand[n]
            if k == "SP08":
                continue

            def priority(j):
                target = b.row[j]
                if not p or self.level < 2:
                    return int(not target)
                d = cards[k]
                if d["hp"]:
                    if not target:
                        return 0
                    if (
                        (self.rush or k in ("S03", "I04"))
                        and target.hp <= d["atk"]
                        and not target.shield
                    ):
                        return -2
                    return 1 if self.power(1 - p, j) >= d["hp"] else -1
                if k in ("SP02", "SP06", "SP03", "SP11"):
                    ally = a.row[j]
                    return (
                        -(ally.cap - ally.hp if k == "SP02" else ally.atk)
                        if ally
                        else 1
                    )
                return -target.atk if target else 0

            for j in sorted(range(4), key=priority):
                if p and self.level >= 2:
                    ally, target = a.row[j], b.row[j]
                    if k == "SP02" and ally and ally.hp == ally.cap:
                        continue
                    if k == "SP06" and ally and ally.shield:
                        continue
                    if k == "SP04" and target and (target.ice or target.k == "I03"):
                        continue
                    if k in ("SP09", "F02") and not any(
                        u.k.startswith("C") for u in a.units()
                    ):
                        continue
                    if k == "SP10" and not b.units():
                        continue
                if self.act("play", n, j):
                    return
        if p and self.level >= 6:
            for j, u in enumerate(a.row):
                if u and u.k == "C06" and self.act("flip", j, j):
                    return
        if not (p and self.level == 0 and self.round == 1):
            for j in range(4):
                if self.act("attack" if p and self.level < 2 else "drag", j, j):
                    return
        self.act("end")
