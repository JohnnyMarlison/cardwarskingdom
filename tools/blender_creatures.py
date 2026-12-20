"""Обновление визуальных моделей существ в Blender (чат 19.12).

Стилизованные процедурные модели (примитивы + Subdivision Surface,
vertex colors) → экспорт в формат godot/*.art (joint → [verts, faces,
colors], LOD0/1) + превью Cycles CPU в tools/creature_previews/.

Запуск:
  LD_LIBRARY_PATH=.local/x11libs .venv/bin/python tools/blender_creatures.py [ключи...]
  (без ключей — все существа + guardian; --no-preview только экспорт)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "godot"
PREV = ROOT / "tools" / "creature_previews"

DOGS = {"C01", "C02", "I04", "B04"}
INK = "281e39"

# Палитры фракций: тело, акцент, деталь.
SUIT_STYLE = {
    "C": ("ffd76a", "7ab648", "e8a33d"),  # кукуруза: золото, лист, початок
    "S": ("ff9ec4", "fff2d7", "e0558f"),  # конфеты: розовый, крем, варенье
    "B": ("6d8a44", "a8c46a", "54422c"),  # болото: мох, трава, ил
    "I": ("9fd8ef", "e8f7ff", "5fa8d8"),  # лёд: голубой, снег, кристалл
    "N": ("7a6bb5", "c9b8f2", "4b3f7a"),  # ночь: фиолет, лунный, тень
    "G": ("ffb632", "70ba42", "361e35"),  # страж (guardian)
}


def _reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _mat(name: str, hexcolor: str):
    m = bpy.data.materials.new(name)
    m["hex"] = hexcolor  # цвет — в custom prop для экспорта vertex colors
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    c = [int(hexcolor[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    # sRGB → линейный (Blender ожидает линейные входы)
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.65
    return m


def _add_sphere(loc, scale, mat, seg: int = 16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(6, seg // 2), location=loc)
    o = bpy.context.active_object
    o.scale = scale
    o.data.materials.append(mat)
    return o


def _add_cone(loc, r1, h, mat, rot=(0, 0, 0), verts: int = 10):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.data.materials.append(mat)
    return o


def _join(objs) -> object:
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def _finish(obj, levels: int = 1) -> object:
    mod = obj.modifiers.new("subsurf", "SUBSURF")
    mod.levels = levels
    mod.render_levels = levels
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth()
    return obj


def _colors_of(obj) -> list[str]:
    """Цвет (hex) каждого вертекса: min по соседним полигонам.

    Порядок полигонов после subsurf плавает — агрегируем детерминированно
    (лексикографический минимум), иначе цвет шва меняется между запусками.
    """
    mats = [
        m["hex"] if "hex" in m else "ffffff" for m in obj.data.materials
    ]
    best: dict[int, str] = {}
    for poly in obj.data.polygons:
        name = mats[poly.material_index] if poly.material_index < len(mats) else mats[0]
        for vi in poly.vertices:
            if vi not in best or name < best[vi]:
                best[vi] = name
    return [best.get(i, mats[0]) for i in range(len(obj.data.vertices))]


def _joint_export(obj) -> list:
    mesh = obj.data
    colors = _colors_of(obj)
    # Швы сфер дают дубли-вершины, а порядок полигонов subsurf плавает между
    # запусками. Канонизация: сварка дублей (позиция+цвет), сортировка вершин
    # и полигонов — иначе git diff в sculpt-джобе недетерминирован.
    raw = [
        (tuple(round(c, 5) for c in vertex.co), colors[i])
        for i, vertex in enumerate(mesh.vertices)
    ]
    keys = sorted(set(raw))                   # (pos, hex) — полный канонический порядок
    index = {key: i for i, key in enumerate(keys)}
    owner = [index[key] for key in raw]       # финальные индексы, не порядок вставки
    verts = [[*key[0]] for key in keys]
    vcolors = [key[1] for key in keys]
    faces: set[tuple] = set()
    for poly in mesh.polygons:
        face = tuple(owner[j] for j in poly.vertices)
        if len(set(face)) == len(face):       # вырожденный после сварки — мимо
            faces.add(face)
    faces = sorted(faces)                     # winding сохранён внутри кортежа
    return [verts, [list(f) for f in faces], vcolors]


def _decimate(obj, ratio: float) -> object:
    mod = obj.modifiers.new("dec", "DECIMATE")
    mod.ratio = ratio
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


# ------------------------------------------------------------------ модели

def _build_joint(kind: str, key: str, suit_style: tuple, scale: float) -> dict:
    """Собрать объекты одной части тела (в локальных координатах сустава)."""
    body, accent, detail = suit_style
    m_body = _mat("body_" + key + kind, body)
    m_acc = _mat("acc_" + key + kind, accent)
    m_det = _mat("det_" + key + kind, detail)
    m_ink = _mat("ink_" + key + kind, INK)
    parts = []

    if kind == "spine":
        if key == "C04":
            # Чат батча (п.7): «Кукурузный стрелок» — вытянутое тело-початок
            # с зёрнами вместо «мистера картошки».
            parts.append(_add_sphere((0, -0.02, 0), (0.21, 0.4, 0.21), m_body))
            parts.append(_add_sphere((0, 0.37, 0), (0.06, 0.06, 0.06), m_acc, seg=10))
            for row in range(4):
                for col in (-1, 1):
                    for side_z in (0.19, 0.11):
                        parts.append(
                            _add_sphere(
                                (
                                    col * (0.055 if side_z > 0.15 else 0.165),
                                    -0.18 + row * 0.11,
                                    side_z,
                                ),
                                (0.035, 0.03, 0.025),
                                m_det,
                                seg=8,
                            )
                        )
        elif key in DOGS:
            # собачье тело — вертикальное, как в оригинальном рендере
            parts.append(_add_sphere((0, -0.06, 0), (0.26, 0.3, 0.23), m_body))
            parts.append(_add_sphere((0, -0.04, 0.17), (0.17, 0.2, 0.12), m_acc))
            if key == "C02":
                # Чат батча-10: ВСАДНИК — всадник на скакуне (торс, голова
                # с венцом, руки в стороны к седлу), а не пехотинец/вторая собака.
                parts.append(_add_sphere((0, 0.4, -0.08), (0.17, 0.2, 0.13), m_det))
                for sx in (1, -1):
                    parts.append(
                        _add_sphere((sx * 0.17, 0.42, -0.04), (0.06, 0.13, 0.06), m_det)
                    )
                parts.append(_add_sphere((0, 0.63, -0.06), (0.13, 0.13, 0.13), m_body))
                parts.append(_add_cone((0, 0.76, -0.06), 0.09, 0.17, m_acc, verts=10))
        else:
            # торс + (если нет своих ног) — юбка/макушка в одной части
            parts.append(_add_sphere((0, -0.02, 0), (0.3, 0.32, 0.23), m_body))
            parts.append(_add_sphere((0, -0.02, 0.16), (0.2, 0.2, 0.12), m_acc))
            legs_in_spine = not _has_joint(key, "leg0")
            if legs_in_spine:
                parts.append(_add_cone((0, -0.5, 0), 0.34, 0.8, m_body, verts=14))
                parts.append(_add_sphere((0, -0.86, 0), (0.3, 0.1, 0.26), m_det))
            arms_in_spine = not _has_joint(key, "arm1")
            if arms_in_spine:
                for sx in (1, -1):
                    parts.append(
                        _add_sphere((sx * 0.36, -0.16, 0), (0.09, 0.26, 0.09), m_body)
                    )
                    parts.append(_add_sphere((sx * 0.37, -0.4, 0.02), (0.1, 0.1, 0.1), m_acc))
    elif kind == "neck":
        # голова + глаза + украшения по фракции (чат 19.12: крупные простые
        # глаза — стиль HoMM3 + Adventure Time; украшения «садятся» на голову)
        parts.append(_add_sphere((0, 0.02, 0.04), (0.21, 0.21, 0.2), m_body))
        for sx in (1, -1):
            parts.append(_add_sphere((sx * 0.09, 0.08, 0.2), (0.055, 0.055, 0.04), m_ink, seg=12))
        if key == "C01":
            # Чат батча-10: Цербер — три головы (боковые шире центральной,
            # чтобы читались в силуэте и в окне найма, и в бою).
            for sx in (1, -1):
                parts.append(_add_sphere((sx * 0.28, -0.03, 0.05), (0.14, 0.14, 0.16), m_body))
                parts.append(
                    _add_sphere((sx * 0.33, 0.03, 0.17), (0.045, 0.045, 0.035), m_ink, seg=12)
                )
                parts.append(
                    _add_sphere((sx * 0.22, 0.03, 0.18), (0.045, 0.045, 0.035), m_ink, seg=12)
                )
                parts.append(
                    _add_sphere((sx * 0.28, -0.06, 0.2), (0.07, 0.05, 0.055), m_det, seg=10)
                )
                parts.append(
                    _add_cone((sx * 0.33, 0.11, -0.01), 0.055, 0.16, m_body,
                              rot=(0, sx * 0.45, 0), verts=8)
                )
        suit = "G" if key == "C06" else key[0]   # чат 19.12: у стража свой венец
        if suit == "C" and key != "C02":
            # Чат батча-10: у C02 венец на ГОЛОВЕ ВСАДНИКА, не на скакуне.
            parts.append(_add_cone((0, 0.22, 0), 0.16, 0.26, m_acc, verts=12))
            parts.append(_add_sphere((0, 0.3, 0), (0.05, 0.05, 0.05), m_det, seg=10))
        elif suit == "S":
            parts.append(_add_sphere((0, 0.22, 0), (0.14, 0.1, 0.14), m_acc))
            parts.append(_add_sphere((0.1, 0.26, 0.06), (0.05, 0.05, 0.05), m_det, seg=10))
        elif suit == "B":
            for dx, dz in ((-0.1, 0.04), (0.08, -0.06), (0.02, 0.1)):
                parts.append(_add_sphere((dx, 0.2, dz), (0.07, 0.06, 0.07), m_acc, seg=10))
            for sx in (1, -1):
                parts.append(
                    _add_cone((sx * 0.1, -0.04, 0.16), 0.03, 0.14, m_det,
                              rot=(1.2, 0, sx * 0.4), verts=8)
                )
        elif suit == "I":
            for dx, rz in ((-0.09, -0.3), (0.02, 0.1), (0.1, 0.4)):
                parts.append(
                    _add_cone((dx, 0.22, 0), 0.06, 0.24, m_acc, rot=(0.15, rz, 0), verts=6)
                )
        elif suit == "N":
            for sx in (1, -1):
                parts.append(
                    _add_cone((sx * 0.13, 0.2, -0.02), 0.07, 0.24, m_det,
                              rot=(0, sx * 0.35, 0), verts=8)
                )
            parts.append(_add_sphere((0, -0.02, 0.21), (0.09, 0.07, 0.07), m_acc, seg=10))
        else:  # guardian
            parts.append(_add_cone((0, 0.24, 0), 0.18, 0.3, m_acc, verts=12))
            for sx in (1, -1):
                parts.append(
                    _add_cone((sx * 0.16, 0.16, 0), 0.05, 0.26, m_det,
                              rot=(0, sx * 0.5, 0), verts=8)
                )
        # пасть/улыбка
        parts.append(_add_sphere((0, -0.06, 0.18), (0.1, 0.05, 0.06), m_det, seg=10))
    elif kind in ("arm1", "arm-1"):
        sx = 1 if kind == "arm1" else -1
        # Чат 20.12 («модели не целостны»): шар плеча уходит ВГЛУБЬ
        # корпуса от точки сустава — рука срастается с торсом у любой
        # ширины тела (ранее руки висели рядом с телом с зазором).
        parts.append(_add_sphere((-sx * 0.05, -0.1, 0), (0.14, 0.17, 0.14), m_body))
        parts.append(_add_sphere((sx * 0.03, -0.17, 0), (0.1, 0.27, 0.1), m_body))
        parts.append(_add_sphere((sx * 0.04, -0.42, 0.02), (0.1, 0.1, 0.1), m_acc))
        if key == "C04" and kind == "arm-1":
            # Чат батча (п.7): крупный лук в левой руке (контур INK, чтобы
            # читался как «стрелок», а не картошка) — дуга, тетива, стрела.
            parts.append(_add_sphere((0.05, -0.3, 0.3), (0.05, 0.06, 0.05), m_ink, seg=10))
            parts.append(
                _add_cone((0.05, -0.08, 0.33), 0.045, 0.44, m_ink, rot=(-0.75, 0, 0), verts=8)
            )
            parts.append(
                _add_cone((0.05, -0.52, 0.33), 0.045, 0.44, m_ink, rot=(0.75, 0, 0), verts=8)
            )
            parts.append(
                _add_cone((0.05, -0.3, 0.305), 0.012, 0.44, m_ink, rot=(1.5708, 0, 0), verts=6)
            )
            parts.append(
                _add_cone((0.05, -0.3, 0.46), 0.03, 0.3, m_acc, verts=8)
            )
        if suit_style is SUIT_STYLE["I"]:
            parts.append(_add_cone((sx * 0.06, -0.1, 0), 0.05, 0.2, m_acc,
                                   rot=(0, sx * 0.7, 0), verts=6))
    elif kind.startswith("leg"):
        parts.append(_add_sphere((0, -0.2, 0), (0.11, 0.28, 0.13), m_body))
        parts.append(_add_sphere((0, -0.44, 0.04), (0.11, 0.08, 0.16), m_det))
    elif kind == "tail":
        # база тянется к корпусу (пивот z=-.48), кончик — вверх-назад
        parts.append(_add_sphere((0, 0.14, 0.14), (0.08, 0.18, 0.2), m_body))
        parts.append(_add_sphere((0, 0.3, -0.02), (0.07, 0.09, 0.1), m_acc))
    obj = _join(parts)
    _finish(obj, levels=1)
    if scale != 1.0:
        obj.scale = (scale, scale, scale)
        bpy.ops.object.transform_apply(scale=True)
    return obj


_cache_joints: dict = {}


def _has_joint(key: str, joint: str) -> bool:
    """Есть ли сустав у существа в ТЕКУЩЕМ файле (сохраняем топологию)."""
    if key not in _cache_joints:
        name = ("guardian" if key == "C06" else "fighter" + key) + "1.art"
        path = GODOT / name
        if path.exists():
            _cache_joints[key] = set(json.loads(path.read_text()))
        else:
            _cache_joints[key] = set()
    return joint in _cache_joints[key]


def generate(key: str, preview: bool = True) -> None:
    suit = "G" if key == "C06" else key[0]
    style = SUIT_STYLE[suit]
    cost = _COSTS.get(key, 3)
    scale = round(0.92 + cost * 0.03, 3)
    joints = sorted(_cache_joints.get(key) or _existing_joints(key))
    out: dict = {}
    _reset()
    for kind in joints:
        obj = _build_joint(kind, key, style, scale)
        out[kind] = _joint_export(obj)
        bpy.data.objects.remove(obj, do_unlink=True)
    name = ("guardian" if key == "C06" else "fighter" + key)
    (GODOT / f"{name}1.art").write_text(
        json.dumps(out, separators=(",", ":")), encoding="utf-8"
    )
    # LOD0 — та же геометрия с decimate (как в старом пайплайне).
    _reset()
    lod0: dict = {}
    for kind in joints:
        obj = _build_joint(kind, key, style, scale)
        _decimate(obj, 0.45)
        lod0[kind] = _joint_export(obj)
        bpy.data.objects.remove(obj, do_unlink=True)
    (GODOT / f"{name}0.art").write_text(
        json.dumps(lod0, separators=(",", ":")), encoding="utf-8"
    )
    print(f"{key}: joints={joints} → {name}0/1.art")
    if preview:
        _preview(key, out)


def _existing_joints(key: str) -> set:
    name = ("guardian" if key == "C06" else "fighter" + key) + "1.art"
    path = GODOT / name
    return set(json.loads(path.read_text())) if path.exists() else {"spine", "neck"}


def _pose(key: str) -> dict:
    """Мировые позы суставов — зеркало таблицы из godot/harvest.gd.

    Превью и Harvest.blend обязаны собирать модель так же, как бой:
    расхождение поз (чат 20.12) давало «нецелостные» модели — голова
    пса в одних координатах, в игре в других. Спина на UP*height,
    остальные — прибавки к ней.
    """
    dog = key in DOGS
    h = 0.61 if dog else (1.15 if key == "C06" else 0.98)
    off = {
        "spine": (0.0, h, 0.0),
        "neck": (0.0, h + 0.29, 0.16 if dog else 0.04),
        "tail": (0.0, h, -0.48),
        "arm1": (0.34, h + 0.01, 0.06),
        "arm-1": (-0.34, h + 0.01, 0.06),
    }
    for j in range(4):
        off["leg%d" % j] = (
            0.18 if j % 2 else -0.18,
            h - 0.14,
            ((0.32 if j < 2 else -0.32) if dog else 0.0),
        )
    return off


def _preview(key: str, mesh: dict) -> None:
    """Ортопревью Cycles CPU — для отчёта и контроля качества."""
    _reset()
    # Собрать все суставы в мировую позу (как mount() в harvest.gd).
    import math

    pose = _pose(key)
    for kind, data in mesh.items():
        verts, faces, colors = data
        off = pose.get(kind, pose["spine"])
        me = bpy.data.meshes.new(kind)
        me.from_pydata([verts[i] for i in range(len(verts))], [], faces)
        mats = {}
        for vi, cname in enumerate(colors):
            if cname not in mats:
                mats[cname] = _mat(f"{kind}_{cname}", cname)
        for m in mats.values():
            me.materials.append(m)
        for pi, poly in enumerate(me.polygons):
            # colors заданы по вертексам — берём цвет первого вертекса полигона
            poly.material_index = list(mats).index(colors[poly.vertices[0]])
        ob = bpy.data.objects.new(kind, me)
        ob.location = off
        bpy.context.collection.objects.link(ob)
    # камера + свет
    cam_data = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_data)
    bpy.context.collection.objects.link(cam)
    from mathutils import Matrix, Vector

    # Чат батча (п.7): у «Кукурузного стрелка» лук в левой руке — превью
    # смотрит с фронта-слева, чтобы оружие читалось.
    if key == "C04":
        # Зеркало дефолта: вид с запада, где левая рука с луком.
        loc = Vector((-3.0, 1.0, 1.15))
    else:
        loc = Vector((3.0, 1.0, 1.15))
    cam.location = loc
    target = Vector((0, 0.78, 0))
    back = (loc - target).normalized()
    right = Vector((0, 1, 0)).cross(back)
    if right.length < 1e-4:
        right = Vector((0, 0, 1))
    right.normalize()
    up = back.cross(right)
    rot = Matrix((right, up, back)).transposed()
    cam.location = loc
    cam.rotation_euler = rot.to_euler()
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.0
    bpy.context.scene.camera = cam
    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.energy = 5.0
    sun = bpy.data.objects.new("sun", sun_data)
    bpy.context.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(45), math.radians(-15), math.radians(35))
    fill_data = bpy.data.lights.new("fill", "SUN")
    fill_data.energy = 1.6
    fill = bpy.data.objects.new("fill", fill_data)
    bpy.context.collection.objects.link(fill)
    fill.rotation_euler = (math.radians(60), math.radians(20), math.radians(-140))
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.render.resolution_x = 320
    scene.render.resolution_y = 320
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.16, 0.17, 0.22, 1)
    bg.inputs[1].default_value = 1.0
    PREV.mkdir(exist_ok=True)
    scene.render.filepath = str(PREV / f"{key}.png")
    bpy.ops.render.render(write_still=True)
    print(f"  preview → {PREV / (key + '.png')}")


_CARDS = json.loads((ROOT / "data" / "cards.json").read_text(encoding="utf-8"))
_COSTS = {k: int(v.get("cost", 3)) for k, v in _CARDS.items()}


def _save_blend() -> None:
    """Harvest.blend из godot/*.art — артефакт sculpt-джоба в CI.

    Читает готовые LOD1-файлы, расставляет существа по сетке, добавляет
    камеру/свет (как в превью) и сохранит blend рядом с корнем репо.
    """
    import glob as _glob
    import math

    from mathutils import Matrix, Vector

    _reset()
    files = sorted(_glob.glob(str(GODOT / "fighter*.art"))) + [
        str(GODOT / "guardian0.art"),
        str(GODOT / "guardian1.art"),
    ]
    col = 0
    row = 0
    for idx, path in enumerate(files):
        if path.endswith("0.art"):
            continue                          # LOD1 — эталон, LOD0 пропускаем
        name = Path(path).name[:-5]           # fighterC011.art → fighterC011
        key = "C06" if name.startswith("guardian") else name[len("fighter"):-1]
        pose = _pose(key)
        data = json.loads(open(path, encoding="utf-8").read())
        base_x = (idx % 6) * 3.0
        base_y = -(idx // 6) * 3.0
        for kind, (verts, faces, colors) in data.items():
            off = pose.get(kind, pose["spine"])
            me = bpy.data.meshes.new(f"{name}_{kind}")
            me.from_pydata([list(v) for v in verts], [], [list(f) for f in faces])
            mats: dict = {}
            for cname in colors:
                if cname not in mats:
                    mats[cname] = _mat(f"{name}_{kind}_{cname}", cname)
            for m in mats.values():
                me.materials.append(m)
            order = list(mats)
            for poly in me.polygons:
                poly.material_index = order.index(colors[poly.vertices[0]])
            ob = bpy.data.objects.new(f"{name}_{kind}", me)
            ob.location = (base_x + off[0], base_y + off[1], off[2])
            bpy.context.collection.objects.link(ob)
        col += 1
        if col >= 6:
            col = 0
            row += 1
    # камера + свет (та же схема, что в _preview)
    cam_data = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_data)
    bpy.context.collection.objects.link(cam)
    loc = Vector((7.5, -4.5, 9.0))
    target = Vector((7.5, -4.5, 0.8))
    back = (loc - target).normalized()
    right = Vector((0, 1, 0)).cross(back)
    if right.length < 1e-4:
        right = Vector((0, 0, 1))
    right.normalize()
    up = back.cross(right)
    cam.location = loc
    cam.rotation_euler = Matrix((right, up, back)).transposed().to_euler()
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 18.0
    bpy.context.scene.camera = cam
    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.energy = 5.0
    sun = bpy.data.objects.new("sun", sun_data)
    bpy.context.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(45), math.radians(-15), math.radians(35))
    out = ROOT / "Harvest.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(out))
    print(f"BLEND_SAVED {out} objects={len(bpy.data.objects)}")


def main() -> int:
    keys = [a for a in sys.argv[1:] if not a.startswith("--")]
    preview = "--no-preview" not in sys.argv
    if not keys:
        keys = sorted(k for k in _CARDS if _CARDS[k].get("hp"))
    for key in keys:
        if key == "C06" or not key.startswith("F"):
            generate(key, preview=preview)
    print("BLEND_MODELS_OK")
    if "--blend" in sys.argv:
        _save_blend()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
