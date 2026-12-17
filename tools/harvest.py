"""Bake the harvest guardian. Python 3, or Blender --background --python tools/harvest.py.
Coordinates are Godot-local, relative to each existing animation joint.
"""

import json
import sys
from math import cos, sin, pi, tau
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GOLD, LIME, INK, MILK = "ffb632", "70ba42", "361e35", "ffefad"


class Sculpt:
    def __init__(self, detail):
        self.parts = {}
        self.detail = detail

    def loft(self, color, rings, sides=12, tilt=0):
        # Horizontal sections: height, x radius, z radius, x offset, z offset.
        vertices, faces, colors = self.parts.setdefault(self.joint, [[], [], []])
        n = sides if self.detail else max(5, sides // 2)
        for row, (y, w, d, x, z) in enumerate(rings):
            base = len(vertices)
            for j in range(n):
                a = tau * j / n
                dx = w * cos(a)
                vertices.append(
                    [
                        round(v, 5)
                        for v in (
                            x + dx * cos(tilt),
                            y + dx * sin(tilt),
                            z + d * sin(a),
                        )
                    ]
                )
                colors.append(color)
                if row:
                    u, v = base + j, base + (j + 1) % n
                    faces.extend([(u - n, u, v), (u - n, v, v - n)])
            for j in range(1, n - 1):
                if row == 0:
                    faces.append((base, base + j, base + j + 1))
                if row == len(rings) - 1:
                    faces.append((base, base + j + 1, base + j))

    def oval(self, c, x, y, z, w, h, d, n=10):
        self.loft(
            c,
            [
                (y + a * h, w * b, d * b, x, z)
                for a, b in [
                    (-1, 0.22),
                    (-0.58, 0.86),
                    (0.1, 1),
                    (0.72, 0.78),
                    (1, 0.21),
                ]
            ],
            n,
        )

    def cob(self, x, y, z, r, h, lean):
        def center(t):
            return x + lean * t, y + h * t

        self.loft(
            "d58021",
            [
                (y + h * t, r * a, r * a, x + lean * t, z)
                for t, a in [(0, 0.65), (0.32, 1), (0.75, 0.84), (1, 0.15)]
            ],
        )
        rows, cols = (7, 9) if self.detail else (5, 6)
        for j in range(rows):
            t = (j + 0.5) / rows
            cx, cy = center(t)
            radius = r * (1 - 0.88 * (t - 0.4) ** 2)
            for i in range(cols):
                a = tau * (i + 0.12 * (j % 2)) / cols
                color = (
                    "ff9662"
                    if j >= rows - 2
                    else [GOLD, "ffca41", "ffe061"][(i + j * 2) % 3]
                )
                self.oval(
                    color,
                    cx + radius * cos(a),
                    cy,
                    z + radius * sin(a),
                    radius * 3.5 / cols,
                    h * 0.55 / rows,
                    radius * 3.5 / cols,
                    6,
                )

    def build(self):
        self.joint = "spine"
        self.loft(
            "ffe46d",
            [
                (y, w, d, 0, z)
                for y, w, d, z in [
                    (-0.55, 0.19, 0.18, 0.03),
                    (-0.42, 0.44, 0.34, 0.04),
                    (-0.13, 0.62, 0.48, 0),
                    (0.17, 0.66, 0.45, 0),
                    (0.39, 0.51, 0.38, 0),
                    (0.53, 0.21, 0.15, 0),
                ]
            ],
            24,
        )
        for i in range(13):
            a = tau * i / 13
            self.loft(
                ["43894a", LIME, "96ce3a"][i % 3],
                [
                    (y, w, w * 0.64, r * cos(a), r * 0.78 * sin(a))
                    for y, w, r in [
                        (0.06 + 0.06 * (i % 2), 0.014, 0.71),
                        (0.29, 0.155, 0.55),
                        (0.43, 0.16, 0.34),
                        (0.61, 0.025, 0.12),
                    ]
                ],
                8,
            )
        for side in [-1, 1]:
            self.oval("ff9f57", 0.35 * side, -0.12, 0.39, 0.103, 0.041, 0.03)
        for j in range(-5, 6):
            self.oval(
                INK,
                j * 0.044,
                -0.245 + 0.003 * j * j,
                0.444 - 0.002 * j * j,
                0.032,
                0.018,
                0.018,
                6,
            )
        self.joint = "neck"
        for s in [-1, 1]:
            self.cob(0.28 * s, 0.028, 0, 0.186, 0.83, 0.25 * s)
            self.oval(INK, 0.38 * s, 0.28, 0.22, 0.082, 0.116, 0.047)
            self.oval("fffde3", 0.38 * s - 0.019, 0.329, 0.264, 0.03, 0.034, 0.014)
            self.loft(
                INK,
                [
                    (0.427, 0.012, 0.02, 0.29 * s, 0.218),
                    (0.482, 0.033, 0.027, 0.445 * s, 0.212),
                ],
                7,
            )
        for s in [-1, 1]:
            self.joint = "arm" + str(s)
            self.loft(
                "ffcc47",
                [
                    (y, w, w, x * s, z)
                    for y, w, x, z in [
                        (-0.49, 0.078, 0.43, 0.2),
                        (-0.25, 0.088, 0.34, 0.08),
                        (0.03, 0.135, 0.14, 0),
                        (0.14, 0.11, 0.09, 0),
                    ]
                ],
            )
            self.oval("609838", 0.43 * s, -0.41, 0.19, 0.125, 0.092, 0.125)
            self.oval(GOLD, 0.45 * s, -0.54, 0.24, 0.136, 0.15, 0.14)
            for j in range(3 if s < 0 else 0):
                self.oval(
                    "ffde62",
                    s * (0.37 + 0.077 * j),
                    -0.59,
                    0.343,
                    0.048,
                    0.088,
                    0.061,
                    7,
                )
            if s == 1:
                # The hand, wrapped fingers and handle share one moving pivot.
                self.loft(
                    "42773c",
                    [
                        (-0.84, 0.075, 0.075, 0.439, 0.317),
                        (-0.12, 0.075, 0.075, 0.574, 0.25),
                    ],
                )
                for j in range(3):
                    self.oval(
                        "ffde62",
                        0.507 + j * 0.009,
                        -0.622 + 0.065 * j,
                        0.369,
                        0.087,
                        0.041,
                        0.051,
                    )
                self.oval(GOLD, 0.412, -0.478, 0.351, 0.066, 0.081, 0.065)
                self.oval("99c348", 0.439, -0.837, 0.317, 0.096, 0.05, 0.096)
                self.cob(0.55, -0.19, 0.25, 0.19, 0.85, 0.21)
                for j in [-1, 1]:
                    self.loft(
                        LIME,
                        [
                            (-0.26, 0.075, 0.08, 0.56, 0.25),
                            (-0.01, 0.128, 0.19, 0.62 + j * 0.113, 0.25),
                            (0.3, 0.012, 0.01, 0.68 + j * 0.27, 0.25),
                        ],
                    )
            self.joint = "leg" + str(int(s > 0))
            self.loft(
                "ffcf50",
                [
                    (y, w, w, x * s, z)
                    for y, w, x, z in [
                        (-0.94, 0.074, 0.12, 0.01),
                        (-0.48, 0.106, 0.14, 0.075),
                        (-0.16, 0.126, 0.05, 0),
                        (0.09, 0.11, 0.02, 0),
                    ]
                ],
            )
            self.oval("5b9235", 0.12 * s, -0.83, 0.03, 0.118, 0.084, 0.119)
            self.oval("f6ac32", 0.13 * s, -0.92, 0.094, 0.152, 0.098, 0.221)
            for i in range(3):
                self.oval(
                    MILK,
                    0.13 * s + 0.08 * (i - 1),
                    -0.94,
                    0.263,
                    0.048,
                    0.045,
                    0.068,
                    6,
                )
        return self.parts


def bake():
    from companions import Companion, KEYS

    models = {}
    for key in ("C06",) + KEYS:
        for detail in (0, 1):
            parts = (
                Sculpt(detail).build()
                if key == "C06"
                else Companion(detail).create(key)
            )
            count = sum(len(f) for _, f, _ in parts.values())
            assert count < (24000 if detail else 12000), count
            print(key, detail, count, "triangles", len(parts), "surfaces")
            prefix = "guardian" if key == "C06" else "fighter" + key
            path = ROOT / "godot" / f"{prefix}{detail}.art"
            path.write_text(json.dumps(parts, separators=(",", ":")))
        models[key] = parts
    if "--blend" in sys.argv:
        import bpy

        bpy.ops.wm.read_factory_settings(use_empty=True)
        for slot, (key, parts) in enumerate(models.items()):
            for name, (verts, faces, colors) in parts.items():
                mesh = bpy.data.meshes.new(name)
                mesh.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
                assert not mesh.validate(), name
                attr = mesh.color_attributes.new(
                    name="Pigment", type="BYTE_COLOR", domain="POINT"
                )
                for item, c in zip(attr.data, colors):
                    item.color_srgb = tuple(x / 255 for x in bytes.fromhex(c)) + (1,)
                obj = bpy.data.objects.new(name, mesh)
                bpy.context.collection.objects.link(obj)
                dog = key in ["C01", "C02", "I04", "S03", "B02", "B04"]
                obj.location = {
                    "tail": (0, 0.48, 0),
                    "neck": (0, -0.52 if dog else -0.04, 0.29),
                    "arm1": (0.34, -0.06, 0.01),
                    "arm-1": (-0.34, -0.06, 0.01),
                    "leg0": (-0.18, 0, -0.14),
                    "leg1": (0.18, 0, -0.14),
                }.get(name, (0, 0, 0))
                if name.startswith("leg") and dog:
                    obj.location = (
                        0.18 if int(name[-1]) % 2 else -0.18,
                        -0.32 if int(name[-1]) < 2 else 0.32,
                        -0.14,
                    )
                obj.location.x += 3 * (slot % 5)
                obj.location.y += 4 * (slot // 5)
                obj.name = key + "_" + name
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "Harvest.blend"))


if __name__ == "__main__":
    bake()
