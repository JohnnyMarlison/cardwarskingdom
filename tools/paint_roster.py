"""Offline orthographic renders of the expedition meshes. No AI or runtime viewports."""

import json
from math import sin, cos
import numpy as np
from PIL import Image, ImageFilter
from harvest import ROOT


def render(key):
    src = "guardian" if key == "C06" else "fighter" + key
    parts = json.loads((ROOT / "godot" / f"{src}1.art").read_text())
    dog = key in ("C01", "C02", "I04", "B04")
    pivot = {
        # Чат 20.12: у псов .52 отрывало голову от корпуса — .16, как
        # в godot/harvest.gd (одна таблица поз на рендер и на бой).
        "neck": (0, 0.29, 0.16 if dog else 0.04),
        "tail": (0, 0, -0.48),
        "arm1": (0.34, 0.01, 0.06),
        "arm-1": (-0.34, 0.01, 0.06),
    }
    for j in range(4):
        pivot[f"leg{j}"] = (
            0.18 if j % 2 else -0.18,
            -0.14,
            (0.32 if j < 2 else -0.32) if dog else 0,
        )
    yaw = {
        "C01": 0.08,
        "B04": 0.9,
        "C02": 1.5,  # чат батча-10: профиль — силуэт «всадник на скакуне»
        "C03": 0.64,
        "C06": -0.16,
        "I01": 0.55,
        "I04": 0.77,
    }.get(key, 0.32)
    a = 0.135
    turn = np.array([[cos(yaw), 0, sin(yaw)], [0, 1, 0], [-sin(yaw), 0, cos(yaw)]])
    view = np.array([[1, 0, 0], [0, cos(a), -sin(a)], [0, sin(a), cos(a)]]) @ turn
    triangles = []
    colors = []
    for name, (pts, faces, inks) in parts.items():
        v = (np.asarray(pts) + pivot.get(name, (0, 0, 0))) @ view.T
        # Чат батча-10: .art хранит полигоны (квады subsurf) — триангулируем
        # веером, иначе рендер падал на разупаковке и иконки не обновлялись.
        tris = []
        for face in faces:
            for j in range(1, len(face) - 1):
                tris.append([face[0], face[j], face[j + 1]])
        if not tris:
            continue
        triangles.extend(v[tris])
        colors.extend([list(bytes.fromhex(inks[t[0]])) for t in tris])
    tri = np.array(triangles)
    norm = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    norm /= np.maximum(np.linalg.norm(norm, axis=1)[:, None], 1e-9)
    light = np.maximum(0, norm @ [-0.42, 0.61, 0.66])
    shades = np.where(light > 0.66, 1.08, np.where(light > 0.24, 0.92, 0.69))
    rgb = np.clip(np.asarray(colors) * shades[:, None], 0, 255).astype("uint8")
    size = 512
    bounds = tri.reshape(-1, 3)
    tri -= (bounds.max(0) + bounds.min(0)) / 2
    tri *= (size - 42) / np.ptp(bounds, axis=0)[:2].max()
    tri[:, :, 1] *= -1
    tri[:, :, :2] += size / 2
    zbuf = np.full((size, size), -np.inf)
    pixels = np.zeros((size, size, 4), dtype="uint8")
    for t, color in zip(tri, rgb):
        p, q, r = t
        u = q - p
        v = r - p
        det = u[0] * v[1] - v[0] * u[1]
        if det >= -1e-8:
            continue
        x, y = t.min(0)[:2].astype(int)
        X, Y = t.max(0)[:2].astype(int) + 1
        dx = np.arange(x, X) - p[0]
        dy = np.arange(y, Y)[:, None] - p[1]
        b = (dx * v[1] - dy * v[0]) / det
        c = (dy * u[0] - dx * u[1]) / det
        z = p[2] + b * u[2] + c * v[2]
        buf = zbuf[y:Y, x:X]
        visible = (b >= 0) & (c >= 0) & (b + c <= 1) & (z > buf)
        buf[visible] = z[visible]
        pixels[y:Y, x:X][visible] = [*color, 255]
    im = Image.fromarray(pixels)

    def outline(c, n):
        layer = Image.new("RGBA", im.size, c)
        layer.putalpha(im.getchannel("A").filter(ImageFilter.MaxFilter(n)))
        return layer

    final = outline("#ffeec4", 25)
    final.alpha_composite(outline("#271935", 17))
    final.alpha_composite(im)
    final.resize((256, 256), Image.Resampling.LANCZOS).save(
        ROOT / "godot" / "art" / f"unit_{key}.art", "PNG"
    )


if __name__ == "__main__":
    # Чат 19.12: иконки всех существ hp-списка (страницы бестиария), а не
    # только скульптур KEYS — C05 и нейтральные N01–03 рисуются так же,
    # как и меши blender_creatures (ключи из duel.json).
    cards = json.loads((ROOT / "godot" / "duel.json").read_text(encoding="utf-8"))["cards"]
    for k in sorted(
        key
        for key, card in cards.items()
        if isinstance(card, dict) and int(card.get("hp", 0)) > 0
    ):
        render(k)
