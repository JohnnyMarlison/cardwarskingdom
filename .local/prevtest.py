import sys, json
sys.path.insert(0, "tools")
sys.path.insert(0, ".")
import blender_creatures as bc

data = json.load(open("godot/fighterC011.art"))
# патч: печать трансформаций перед рендером
orig_preview = bc._preview

def patched(key, mesh):
    import bpy
    from mathutils import Matrix, Vector
    # повторяем тело _preview, но с логом
    import math
    bc._reset()
    for kind, d in mesh.items():
        verts, faces, colors = d
        if kind in ("arm1", "arm-1"):
            off = (0.34 if kind == "arm1" else -0.34, 0.99, 0.06)
        elif kind == "neck":
            off = (0, 1.27, 0.0)
        elif kind == "tail":
            off = (0, 0.98, -0.48)
        elif kind.startswith("leg"):
            idx = int(kind[-1])
            off = (0.18 if idx % 2 else -0.18, 0.84, 0.32 if idx < 2 else -0.32)
        else:
            off = (0, 0.98, 0)
        me = bpy.data.meshes.new(kind)
        me.from_pydata([verts[i] for i in range(len(verts))], [], faces)
        mats = {}
        for cname in colors:
            if cname not in mats:
                mats[cname] = bc._mat(f"{kind}_{cname}", cname)
        for m in mats.values():
            me.materials.append(m)
        for poly in me.polygons:
            poly.material_index = list(mats).index(colors[poly.vertices[0]])
        ob = bpy.data.objects.new(kind, me)
        ob.location = off
        bpy.context.collection.objects.link(ob)
        # мировой bbox
        import mathutils
        ws = [ob.matrix_world @ mathutils.Vector(v) for v in me.vertices]
        ys = [w.y for w in ws]
        print(f"LOC {kind:6} off={off} worldY[{min(ys):+.2f},{max(ys):+.2f}]")
    orig_preview(key, mesh)  # отрендерит заново со своей сценой — но нам важен лог

patched("C01", data)
