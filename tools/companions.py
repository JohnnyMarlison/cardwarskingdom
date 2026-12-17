"""Joint-local sculpts for the expedition. +Z faces the viewer."""

from math import sin, cos, tau
from harvest import Sculpt, GOLD, LIME, INK, MILK

JADE, SEA, VIOLET, HIDE = "36834e", "72d8cb", "703795", "784331"
KEYS = ("C01", "C02", "C03", "C04", "I01", "I02", "I03", "I04", "I05")


KEYS += tuple(f"{s}{i:02d}" for s in "SB" for i in range(1, 6))


class Companion(Sculpt):
    def spike(self, c, x, y, z, w, h, dx=0, dz=0):
        self.loft(
            c,
            [
                (y, w, w, x, z),
                (y + h * 0.4, w * 0.78, w * 0.78, x + 0.3 * dx, z + 0.3 * dz),
                (y + h, 0.008, 0.008, x + dx, z + dz),
            ],
            9,
        )

    def plate(self, c, x, y, z, w, h, d):
        self.loft(
            c,
            [
                (y + a * h, w * b, d * b, x, z)
                for a, b in [(-1, 0.92), (-0.8, 1), (0.8, 1), (1, 0.92)]
            ],
            8,
        )

    def eyes(self, x, y, z, gap, glow=False):
        for s in (-1, 1):
            self.oval("39dfff" if glow else INK, x + s * gap, y, z, 0.043, 0.071, 0.028)
            self.oval(
                "ffffff",
                x + s * gap - 0.009,
                y + 0.028,
                z + 0.023,
                0.014,
                0.022,
                0.01,
                6,
            )

    def book(self, x, y, z, cover, width):
        self.plate(MILK, x, y, z, width, 0.066, 0.21)
        for s in (-1, 1):
            self.plate(cover, x, y + s * 0.072, z, width + 0.02, 0.017, 0.235)
            self.plate(GOLD, x + s * width * 0.52, y, z, 0.022, 0.097, 0.24)

    def legs(self, n, skin, boots):
        for j in range(n):
            self.joint = "leg" + str(j)
            d = 1 if j % 2 else -1
            length = 0.49 if n == 4 else 0.86
            self.loft(
                skin,
                [
                    (-length + 0.06, 0.075, 0.086, d * 0.055, 0),
                    (-length * 0.63, 0.093, 0.1, d * 0.04, 0.049),
                    (-length * 0.41, 0.074, 0.094, d * 0.027, 0.06),
                    (-0.05, 0.134, 0.14, 0, 0),
                    (0.12, 0.115, 0.116, 0, 0),
                ],
            )
            self.oval(boots, d * 0.055, -length + 0.067, 0.055, 0.123, 0.097, 0.181)
            self.plate(GOLD, d * 0.05, -length + 0.174, 0.01, 0.098, 0.03, 0.106)
            for k in range(3):
                self.oval(
                    MILK,
                    d * 0.055 + 0.06 * (k - 1),
                    -length + 0.044,
                    0.201,
                    0.027,
                    0.033,
                    0.049,
                    6,
                )

    def beast(self, k):
        mount = k in ["C02", "B04"]
        tri = k == "C01"
        c = GOLD if tri else HIDE if mount else "3a596c"
        c = {"B02": "cf645d", "S03": "df2657", "B04": "cfa870"}.get(k, c)
        self.joint = "spine"
        self.loft(
            c,
            [
                (y, w, d, 0, z)
                for y, w, d, z in [
                    (-0.31, 0.2, 0.38, 0.02),
                    (-0.21, 0.36, 0.59, 0),
                    (0.04, 0.41, 0.68, 0),
                    (0.28, 0.32, 0.58, 0),
                    (0.36, 0.21, 0.43, -0.03),
                ]
            ],
            18,
        )
        self.oval("f8cf6a" if tri else "462e3c", 0, 0.015, 0.36, 0.36, 0.36, 0.31)
        for s in (-1, 1):
            for j in range(4):
                self.oval(
                    "ffdb52" if tri else "874733" if mount else INK,
                    s * 0.34,
                    0.084,
                    j * 0.18 - 0.29,
                    0.064,
                    0.19,
                    0.116,
                )
        self.joint = "tail"
        self.spike(c, 0, 0, 0, 0.124, 0.61, 0.13, -0.47)
        self.oval(JADE if tri else INK, 0.115, 0.55, -0.43, 0.105, 0.136, 0.11)
        self.joint = "neck"
        for j in ([-1, 0, 1] if tri else [0]):
            x, y, z = j * 0.44, 0.08 - abs(j) * 0.15, -abs(j) * 0.13
            if mount:
                y += 0.18
            self.oval(c, x, y - 0.16, z - 0.12, 0.24, 0.37, 0.27)
            self.oval(c, x, y, z, 0.284, 0.288, 0.27)
            self.oval(c, x, y - 0.077, z + 0.228, 0.213, 0.127, 0.264)
            self.oval(INK, x, y - 0.045, z + 0.463, 0.112, 0.072, 0.061)
            for s in (-1, 1):
                self.spike(
                    c,
                    x + s * 0.149,
                    y + 0.143,
                    z - 0.037,
                    0.117,
                    0.289,
                    s * 0.069,
                    -0.075,
                )
                self.spike(
                    "df805a",
                    x + s * 0.158,
                    y + 0.196,
                    z + 0.038,
                    0.06,
                    0.167,
                    s * 0.035,
                    -0.04,
                )
            self.eyes(x, y + 0.058, z + 0.24, 0.11)
            if tri:
                self.oval(JADE, x, y - 0.228, z, 0.27, 0.08, 0.25)
                for a in range(6):
                    self.oval(
                        "ffea81",
                        x + 0.21 * cos(a * tau / 6),
                        y + 0.211,
                        z + 0.14 * sin(a * tau / 6),
                        0.062,
                        0.065,
                        0.066,
                        7,
                    )
        if k == "I04":
            self.plate(INK, 0, 0.135, 0.24, 0.329, 0.088, 0.113)
            self.plate("57f7fa", 0, 0.15, 0.281, 0.293, 0.043, 0.089)
            self.oval("e75889", 0, -0.164, 0.34, 0.087, 0.142, 0.057)
            for a in range(7):
                self.spike(
                    VIOLET,
                    0,
                    0.257,
                    0.17 - 0.075 * a,
                    0.104,
                    0.34 - 0.011 * (a - 3) ** 2,
                    0,
                    0.04 - 0.021 * a,
                )
            self.oval(VIOLET, 0, -0.185, -0.013, 0.344, 0.116, 0.322)
            for a in range(7):
                self.oval(
                    "b6f7ff",
                    0.33 * cos(a * tau / 7),
                    -0.173,
                    0.32 * sin(a * tau / 7),
                    0.05,
                    0.051,
                    0.05,
                )
        if k == "C02":
            self.joint = "spine"
            self.plate("a62e2a", 0, 0.331, -0.112, 0.399, 0.091, 0.337)
            self.oval(JADE, 0, 0.574, -0.12, 0.217, 0.308, 0.188)
            self.oval(GOLD, 0, 0.88, -0.101, 0.239, 0.237, 0.232)
            self.spike(GOLD, 0, 0.93, -0.116, 0.283, 0.418, -0.1, -0.106)
            self.plate("ab6722", 0, 0.956, -0.111, 0.294, 0.032, 0.283)
            self.eyes(0, 0.879, 0.105, 0.091)
            for s in (-1, 1):
                self.oval(GOLD, s * 0.227, 0.61, -0.025, 0.077, 0.187, 0.119)
                self.oval(HIDE, s * 0.28, 0.305, -0.065, 0.104, 0.172, 0.113)
            self.loft(
                JADE,
                [(0.01, 0.034, 0.034, 0.225, 0.02), (1.12, 0.033, 0.033, 0.39, 0.02)],
            )
            self.cob(0.379, 1.035, 0.02, 0.067, 0.398, 0.054)
        self.legs(4, c, HIDE if mount else c)

    def serpent(self):
        for j in range(18):
            self.joint = "spine" if j < 9 else "tail"
            t = j / 17
            x = -0.87 * t + 0.19 * sin(8 * t)
            y = -0.75 * min(t * 2.1, 1) + 0.104 * sin(t * 14)
            z = -0.85 * t + (0.48 if j >= 9 else 0)
            r = 0.305 - 0.205 * t
            self.oval(JADE if j % 4 < 2 else "a5b726", x, y, z, r, r * 1.11, r, 13)
            if j % 3 == 0:
                self.spike(
                    LIME, x, y + r * 0.55, z - 0.06, r * 0.37, 0.2, -0.123, -0.075
                )
        self.joint = "neck"
        self.oval(JADE, 0, 0, 0, 0.475, 0.41, 0.427, 18)
        self.oval(INK, 0, -0.034, 0.321, 0.381, 0.297, 0.18, 17)
        self.oval("bd4467", 0, -0.209, 0.439, 0.183, 0.066, 0.074)
        self.oval(LIME, 0, -0.307, 0.302, 0.365, 0.067, 0.27)
        for i in range(7):
            x = (i - 3) * 0.091
            self.spike(MILK, x, -0.26, 0.48 - x * x, 0.038, 0.105)
            self.oval(MILK, x, 0.143 - x * x, 0.49 - x * x, 0.041, 0.088, 0.041)
        self.eyes(0, 0.264, 0.305, 0.183)
        for s in [-1, 1]:
            self.spike(LIME, s * 0.322, 0.157, 0, 0.101, 0.25, s * 0.189, -0.18)

    def person(self, k):
        corn = k == "C04"
        sage = k == "I05"
        archer = k in ("C04", "I02")
        robe = JADE if corn else "39205c" if sage else "4c375f"
        skin = GOLD if corn else INK if sage else SEA
        self.joint = "spine"
        self.loft(
            robe,
            [
                (-0.93 if sage else -0.43, 0.466 if sage else 0.297, 0.32, 0, 0),
                (-0.26, 0.238, 0.2, 0, 0),
                (0.019, 0.324, 0.216, 0, 0),
                (0.162, 0.185, 0.158, 0, 0),
            ],
            18,
        )
        self.plate(HIDE, 0, -0.273, 0, 0.276, 0.063, 0.248)
        self.plate(GOLD, 0, -0.271, 0.237, 0.079, 0.059, 0.033)
        self.joint = "neck"
        self.oval(skin, 0, 0.08, 0, 0.326, 0.348, 0.315, 17)
        if corn:
            self.cob(0, -0.177, 0, 0.247, 0.591, 0)
        if not sage:
            for s in [-1, 1]:
                self.spike(skin, 0.25 * s, 0.08, 0, 0.108, 0.21, 0.277 * s, -0.062)
        self.eyes(0, 0.099, 0.308, 0.12, sage)
        self.oval("49d4ff" if sage else INK, 0, -0.023, 0.304, 0.075, 0.016, 0.019)
        if archer:
            self.spike(robe, 0, 0.257, 0, 0.384, 0.54, -0.196, -0.12)
            self.plate(robe, 0, 0.264, 0, 0.397, 0.04, 0.356)
            self.spike(
                LIME if corn else GOLD, 0.184, 0.306, 0, 0.087, 0.41, 0.128, -0.06
            )
            self.joint = "spine"
            for j in range(4):
                self.spike(
                    JADE if corn else HIDE,
                    -0.19,
                    0.024,
                    -0.23,
                    0.076,
                    0.47,
                    -0.179 - j * 0.07,
                    -0.05,
                )
        elif sage:
            self.oval(robe, 0, 0.106, -0.115, 0.481, 0.499, 0.368, 17)
            self.spike(robe, 0, 0.318, -0.071, 0.422, 0.436, -0.093, -0.139)
            self.joint = "spine"
            self.book(0, -0.089, 0.435, "1b7090", 0.327)
        elif k == "I03":
            self.book(0, 0.414, 0, "8c285e", 0.37)
            self.joint = "spine"
            self.plate("bc572c", 0, -0.127, 0.214, 0.31, 0.276, 0.133)
            for s in [-1, 1]:
                self.loft(
                    GOLD,
                    [
                        (-0.393, 0.055, 0.03, -s * 0.246, 0.35),
                        (0.133, 0.055, 0.03, s * 0.246, 0.35),
                    ],
                )
        else:
            for j in range(4):
                self.spike(
                    "1b456b", -0.156 + j * 0.083, 0.289, 0, 0.098, 0.204, -0.135, -0.172
                )
            self.oval(GOLD, 0.381, 0.086, 0.055, 0.06, 0.088, 0.042)
        for s in [-1, 1]:
            self.joint = "arm" + str(s)
            self.loft(
                skin,
                [
                    (-0.265, 0.071, 0.075, 0.029 * s, 0.31),
                    (-0.159, 0.085, 0.084, 0.078 * s, 0.11),
                    (0.051, 0.123, 0.136, 0, 0),
                ],
            )
            self.oval(robe, 0, 0.041, 0, 0.141, 0.145, 0.147)
            self.oval(skin, 0.03 * s, -0.247, 0.321, 0.113, 0.105, 0.12)
            for j in range(3):
                self.oval(
                    skin, 0.04 * s, -0.311 + j * 0.061, 0.415, 0.077, 0.035, 0.055, 7
                )
            if s < 0:
                continue
            if archer:
                self.loft(
                    JADE if corn else HIDE,
                    [
                        (y - 0.25, 0.038, 0.038, 0.045 - 0.27 * y * y, 0.36)
                        for y in [-0.68, -0.47, -0.22, 0, 0.22, 0.47, 0.68]
                    ],
                )
                self.loft(
                    MILK,
                    [
                        (-0.93, 0.008, 0.008, -0.08, 0.36),
                        (0.43, 0.008, 0.008, -0.08, 0.36),
                    ],
                )
            if k == "I03":
                self.book(0.09, -0.14, 0.442, "e57134", 0.167)
            if k == "I01":
                self.oval(INK, 0, -0.122, 0.424, 0.265, 0.258, 0.624)
                for z in [0.093, 0.694, 0.899]:
                    self.oval(VIOLET, 0, -0.122, z, 0.278, 0.281, 0.079)
                self.oval("52edce", 0, -0.122, 0.99, 0.18, 0.181, 0.285)
        if not sage:
            self.legs(2, robe, HIDE)

    def frontier(self, k):
        sand, linen, reed, berry = "cda76c", "ffebbd", "528b30", "d73538"
        self.joint = "spine"
        if k == "B04":
            self.beast(k)
            self.joint = "spine"
            self.plate("326583", 0, 0.294, -0.1, 0.414, 0.093, 0.35)
            self.oval(linen, 0, 0.559, -0.119, 0.252, 0.311, 0.191)
            self.plate(sand, 0, 0.922, -0.1, 0.204, 0.299, 0.175)
            self.plate(INK, 0, 0.928, 0.076, 0.151, 0.037, 0.026)
            for j in [-1, 0, 1]:
                self.plate(linen, j * 0.148, 1.246, -0.1, 0.049, 0.074, 0.149)
            for d in [-1, 1]:
                self.oval(sand, d * 0.243, 0.572, -0.04, 0.081, 0.174, 0.129)
                self.plate(HIDE, d * 0.293, 0.322, -0.082, 0.079, 0.187, 0.109)
            for j in range(10):
                y = 0.161 * j
                w = 0.031 if j < 4 else 0.015 + 0.013 * (9 - j)
                self.loft(
                    HIDE if j < 4 else "419ad4" if j % 2 else linen,
                    [
                        (y, w, w, 0.266 + 0.117 * y, 0.034),
                        (y + 0.163, w, w, 0.285 + 0.117 * y, 0.034),
                    ],
                )
            return
        skin = {"B01": sand, "B02": "ab6636", "B03": reed, "B05": linen}[k]
        if k == "B01":
            self.oval(sand, 0, -0.074, 0, 0.531, 0.555, 0.513, 18)
            self.oval("86623e", 0, -0.054, 0.369, 0.361, 0.381, 0.196, 16)
            self.oval(linen, 0, -0.056, 0.399, 0.333, 0.354, 0.189, 16)
            self.oval("442c27", -0.049, -0.045, 0.575, 0.112, 0.132, 0.057)
            self.oval("ffffff", -0.089, 0.006, 0.618, 0.035, 0.04, 0.022)
            for d in [-1, 1]:
                self.spike(linen, d * 0.403, 0.113, 0, 0.157, 0.407, d * 0.275, -0.044)
            self.legs(2, sand, sand)
            return
        if k == "B02":
            for j, c in enumerate(
                ["a66236", "ffc549", "cd3937", "75ac36", "9e4e25", "f1c584"]
            ):
                z = -0.26 + j * 0.103
                self.plate(c, 0, -0.023, z, 0.554, 0.451, 0.081)
                self.oval(c, 0, 0.322, z, 0.614, 0.281, 0.086, 16)
            for j in range(7):
                self.oval(
                    "6cae39", j * 0.113 - 0.339, 0.567, 0.051, 0.079, 0.088, 0.089
                )
            self.oval(INK, -0.172, 0.199, 0.336, 0.034, 0.065, 0.023)
            self.oval(INK, 0.205, 0.174, 0.334, 0.121, 0.108, 0.038)
            for j in range(10):
                self.oval(
                    INK,
                    -0.177 + 0.069 * j,
                    0.586 - 0.067 * j,
                    0.344,
                    0.039,
                    0.041,
                    0.019,
                    6,
                )
            self.oval("562432", 0, 0.021, 0.341, 0.173, 0.093, 0.028)
            self.oval(berry, 0, -0.021, 0.363, 0.095, 0.031, 0.011)
        if k == "B03":
            self.oval("24582d", 0, -0.064, 0, 0.527, 0.579, 0.4, 16)
            for j in range(10):
                a = tau * j / 10
                x = 0.398 * cos(a)
                z = 0.29 * sin(a)
                self.oval(
                    reed if j % 2 else "6ca633", x, -0.062, z, 0.153, 0.523, 0.137
                )
                for h in [-0.27, 0, 0.21]:
                    self.spike(
                        linen,
                        x * 1.3,
                        h,
                        z * 1.35,
                        0.017,
                        0.052,
                        0.059 * cos(a),
                        0.068 * sin(a),
                    )
            self.joint = "neck"
            self.oval(reed, 0, 0.187, 0, 0.316, 0.326, 0.289)
            self.eyes(0, 0.19, 0.267, 0.118)
            self.oval(INK, 0, 0.063, 0.27, 0.109, 0.053, 0.029)
            for d in [-1, 1]:
                self.spike(linen, d * 0.054, 0.083, 0.298, 0.023, -0.047)
            for j in range(6):
                self.oval(
                    berry,
                    0.117 + 0.087 * cos(j * tau / 6),
                    0.487,
                    0.082 * sin(j * tau / 6),
                    0.077,
                    0.069,
                    0.066,
                )
        if k == "B05":
            for j in range(7):
                y = -0.33 + 0.104 * j
                w = 0.192 + 0.014 * j
                self.loft(
                    linen if j % 3 else "b29778",
                    [(y, w, 0.15, 0, 0), (y + 0.124, w + 0.009, 0.16, 0, 0)],
                    10,
                    0.23 if j % 2 else -0.23,
                )
            self.joint = "neck"
            for j in range(6):
                self.plate(
                    INK if j == 2 else linen if j % 2 else sand,
                    0.018 * j,
                    0.069 + 0.095 * j,
                    0,
                    0.178,
                    0.062,
                    0.166,
                )
            for d in [-1, 1]:
                self.oval(GOLD, 0.039 + 0.074 * d, 0.26, 0.164, 0.019, 0.028, 0.016)
        for j, d in enumerate([-1, 1]):
            self.joint = "leg" + str(j)
            self.loft(
                skin,
                [
                    (-0.834, 0.047, 0.049, d * 0.135, 0),
                    (-0.554, 0.068, 0.066, d * 0.062, 0.059),
                    (-0.138, 0.083, 0.081, 0, 0),
                ],
            )
            self.oval(skin, d * 0.135, -0.797, 0.048, 0.074, 0.067, 0.113)
            self.joint = "arm" + str(d)
            w = 0.142 if k == "B03" else 0.053
            self.loft(
                skin,
                [
                    (-0.343, w * 0.69, w * 0.68, d * 0.332, 0.141),
                    (-0.134, w, w, d * 0.302, 0.057),
                    (0.142, w * 1.12, w, d * 0.156, 0),
                    (0.177, w, w, 0, 0),
                ],
            )
            self.oval(skin, d * 0.333, -0.324, 0.15, w * 1.35, w * 1.33, w * 1.33)
            if k == "B05":
                for h in range(4):
                    self.plate(
                        sand,
                        d * (0.045 + 0.032 * h),
                        -0.25 - h * 0.146,
                        0,
                        0.069,
                        0.037,
                        0.073,
                    )
                    self.plate(
                        sand,
                        d * (0.265 + 0.03 * h),
                        -0.032 - 0.087 * h,
                        0.045 * h,
                        0.067,
                        0.024,
                        0.077,
                    )
                self.loft(
                    linen,
                    [
                        (-0.735, 0.047, 0.012, d * 0.389, 0.147),
                        (-0.544, 0.051, 0.013, d * 0.295, 0.147),
                        (-0.317, 0.046, 0.013, d * 0.335, 0.147),
                    ],
                )
            if d == 1 and k == "B03":
                self.oval(berry, 0.178, 0.194, 0.091, 0.107, 0.099, 0.112)
                self.loft(
                    HIDE,
                    [
                        (-0.456, 0.048, 0.043, 0.33, 0.16),
                        (-0.171, 0.071, 0.069, 0.356, 0.159),
                        (0.227, 0.109, 0.111, 0.443, 0.159),
                        (0.342, 0.073, 0.072, 0.46, 0.158),
                    ],
                )
            if d == 1 and k == "B02":
                self.plate("4263a6", 0.334, -0.324, 0.147, 0.048, 0.15, 0.047)
                self.plate("e2edfa", 0.341, -0.042, 0.147, 0.084, 0.162, 0.023)

    def sweets(self, k):
        cream, red, rose, crust = "fff4db", "e52642", "ff8ca1", "c57637"
        self.joint = "spine"
        if k == "S01":
            for j in range(48):
                t = j / 47
                a = t * tau * 2.45
                r = 0.55 - 0.34 * t
                self.oval(
                    red if j % 4 < 2 else cream,
                    r * cos(a),
                    -0.79 + t * 0.73,
                    r * sin(a),
                    0.194,
                    0.18,
                    0.19,
                )
            self.loft(
                red,
                [
                    (-0.27, 0.16, 0.16, -0.21, 0),
                    (0.04, 0.18, 0.17, -0.12, 0),
                    (0.26, 0.18, 0.16, 0, 0),
                ],
            )
            self.joint = "neck"
            self.oval(cream, 0, 0.043, 0.104, 0.332, 0.311, 0.376, 16)
            self.oval(INK, 0, -0.036, 0.365, 0.271, 0.141, 0.173)
            self.oval(red, 0, -0.096, 0.465, 0.194, 0.067, 0.096)
            for d in [-1, 1]:
                self.spike(cream, d * 0.18, 0.059, 0.467, 0.045, -0.154)
                self.oval(INK, d * 0.225, 0.136, 0.337, 0.036, 0.063, 0.031)
            return
        if k == "S03":
            for j in range(13):
                self.oval(
                    "789639" if j % 2 else "a1b84d",
                    0.33 * sin(j * 0.36),
                    0.12 - 0.049 * j,
                    -0.06 - 0.064 * j,
                    0.084,
                    0.087,
                    0.108,
                )
            self.joint = "neck"
            self.oval(cream, 0, 0, 0, 0.456, 0.46, 0.446, 18)
            self.oval(rose, 0, 0, 0.368, 0.261, 0.265, 0.112, 16)
            self.oval("a33961", 0, 0.002, 0.463, 0.108, 0.12, 0.039)
            self.oval("ffffff", -0.054, 0.057, 0.503, 0.041, 0.049, 0.021)
        if k == "S02":
            self.oval("75505a", 0, 0.025, -0.133, 0.611, 0.62, 0.234, 18)
            self.oval(crust, 0, 0.025, 0.054, 0.61, 0.61, 0.211, 18)
            self.oval("ffda86", 0, 0.025, 0.138, 0.539, 0.54, 0.192, 18)
            for j in range(22):
                a = tau * j / 22
                self.oval(
                    "efac57",
                    0.569 * cos(a),
                    0.025 + 0.569 * sin(a),
                    0.151,
                    0.104,
                    0.098,
                    0.118,
                )
            self.eyes(0, 0.084, 0.324, 0.148)
            for j in range(7):
                self.oval(
                    INK,
                    (j - 3) * 0.038,
                    -0.119 + 0.006 * (j - 3) ** 2,
                    0.32,
                    0.026,
                    0.022,
                    0.021,
                )
            for d in [-1, 1]:
                self.oval(rose, d * 0.29, -0.014, 0.301, 0.08, 0.04, 0.018)
                self.joint = "leg" + str(int(d > 0))
                self.oval(red, 0, -0.528, 0, 0.06, 0.32, 0.06)
                self.oval(red, 0, -0.773, 0.047, 0.113, 0.095, 0.183)
                self.joint = "spine"
        if k == "S04":
            self.loft(
                cream,
                [
                    (-0.74, 0.524, 0.449, 0, 0),
                    (-0.64, 0.51, 0.43, 0, 0),
                    (-0.26, 0.241, 0.223, 0, 0),
                    (0.015, 0.17, 0.159, 0, 0),
                    (0.18, 0.252, 0.176, 0, 0),
                ],
                18,
            )
            self.oval(GOLD, 0, -0.12, 0, 0.232, 0.06, 0.202)
            self.joint = "neck"
            self.oval("f5bd89", 0, 0.111, 0, 0.238, 0.241, 0.214)
            self.eyes(0, 0.102, 0.202, 0.091)
            for j in range(9):
                a = j * tau / 9
                self.oval(
                    "ffd16d",
                    0.226 * cos(a),
                    0.238,
                    0.185 * sin(a) - 0.08,
                    0.102,
                    0.145,
                    0.103,
                )
            self.oval("ffd16d", 0, 0.449, -0.049, 0.151, 0.167, 0.168)
            for j in range(18):
                self.oval(
                    "fff395",
                    0.27 * cos(j * tau / 18),
                    0.692,
                    0.195 * sin(j * tau / 18),
                    0.058,
                    0.025,
                    0.05,
                    6,
                )
        if k == "S05":
            self.oval(red, 0, -0.136, -0.28, 0.477, 0.598, 0.15)
            for j in range(4):
                self.oval(
                    cream, 0, -0.52 + j * 0.195, 0, 0.33 + 0.046 * (j % 2), 0.21, 0.309
                )
            self.oval(red, 0, 0.075, 0, 0.418, 0.105, 0.346)
            self.oval(GOLD, 0, 0.058, 0.343, 0.081, 0.083, 0.055)
            self.joint = "neck"
            for j in range(9):
                a = tau * j / 9
                self.oval(
                    "fffafd",
                    0.321 * cos(a),
                    0.088 + 0.24 * sin(a),
                    0,
                    0.206,
                    0.191,
                    0.287,
                )
            self.oval(cream, 0, 0.086, 0.097, 0.39, 0.269, 0.243)
            self.eyes(0, 0.114, 0.327, 0.144)
            self.loft(GOLD, [(0.383, 0.209, 0.192, 0, 0), (0.753, 0.125, 0.113, 0, 0)])
            for j in range(3):
                self.oval(
                    red, (j - 1) * 0.078, 0.525 + j * 0.064, 0.157, 0.043, 0.047, 0.033
                )
            for j in range(2):
                self.joint = "leg" + str(j)
                self.oval("bd775f", 0, -0.633, 0, 0.048, 0.202, 0.059)
                self.oval(INK, 0, -0.794, 0.062, 0.081, 0.067, 0.123)
        for d in [-1, 1]:
            self.joint = "arm" + str(d)
            if k in ["S03", "S04"]:
                for j in range(5):
                    self.loft(
                        "fffdf7" if j % 2 else "ffe6ca",
                        [
                            (-0.203 + j * 0.072, 0.081, 0.078, d * 0.032, -0.123),
                            (
                                0.012 + j * 0.101,
                                0.21,
                                0.087,
                                d * (0.235 + j * 0.048),
                                -0.166,
                            ),
                            (
                                0.129 + j * 0.125,
                                0.019,
                                0.022,
                                d * (0.318 + j * 0.088),
                                -0.222,
                            ),
                        ],
                    )
                if k == "S04":
                    self.oval("f8bd95", -d * 0.09, -0.073, 0.186, 0.074, 0.22, 0.096)
            else:
                c = red if k == "S02" else cream
                self.loft(
                    c,
                    [
                        (-0.447, 0.056, 0.059, d * 0.341, 0.225),
                        (-0.173, 0.067, 0.068, d * 0.33, 0.074),
                        (0.081, 0.067, 0.071, d * 0.077, 0),
                    ],
                )
                self.oval(c, d * 0.341, -0.421, 0.224, 0.109, 0.119, 0.106)
                if k == "S05" and d == 1:
                    self.loft(
                        crust,
                        [
                            (-0.934, 0.039, 0.039, 0.342, 0.25),
                            (0.553, 0.04, 0.04, 0.342, 0.25),
                        ],
                    )
                    self.oval(GOLD, 0.342, 0.552, 0.25, 0.139, 0.142, 0.146)
                    self.oval(red, 0.342, 0.674, 0.25, 0.092, 0.105, 0.091)

    def create(self, k):
        if k[0] == "S":
            self.sweets(k)
        elif k[0] == "B":
            self.frontier(k)
        elif k == "C03":
            self.serpent()
        elif k in ("C01", "C02", "I04"):
            self.beast(k)
        else:
            self.person(k)
        return self.parts
