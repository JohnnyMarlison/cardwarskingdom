import sys, json, math
sys.path.insert(0, "tools"); sys.path.insert(0, ".")
import blender_creatures as bc
import bpy
from mathutils import Matrix, Vector

data = json.load(open("godot/fighterC011.art"))
bc._reset()
OFFS = {"spine": (0,0.98,0), "neck": (0,1.27,0), "tail": (0,0.98,-0.48),
        "arm1": (0.34,0.99,0.06), "arm-1": (-0.34,0.99,0.06)}
for kind, (verts, faces, colors) in data.items():
    if kind in OFFS: off = OFFS[kind]
    else:
        idx = int(kind[-1]); off = (0.18 if idx%2 else -0.18, 0.84, 0.32 if idx<2 else -0.32)
    me = bpy.data.meshes.new(kind)
    me.from_pydata(verts, [], faces)
    mats = {}
    for cname in colors:
        if cname not in mats: mats[cname] = bc._mat(f"{kind}_{cname}", cname)
    for m in mats.values(): me.materials.append(m)
    for poly in me.polygons:
        poly.material_index = list(mats).index(colors[poly.vertices[0]])
    ob = bpy.data.objects.new(kind, me)
    ob.location = off
    bpy.context.collection.objects.link(ob)

cam_data = bpy.data.cameras.new("cam")
cam = bpy.data.objects.new("cam", cam_data)
bpy.context.collection.objects.link(cam)
loc = Vector((3.0, 1.0, 1.15)); target = Vector((0, 0.78, 0))
back = (loc - target).normalized()
right = Vector((0, 1, 0)).cross(back); right.normalize()
up = back.cross(right)
cam.location = loc
cam.rotation_euler = Matrix((right, up, back)).transposed().to_euler()
cam_data.type = "ORTHO"; cam_data.ortho_scale = 2.0
bpy.context.scene.camera = cam
sun = bpy.data.lights.new("s","SUN"); sun.energy=5
so = bpy.data.objects.new("s", sun); bpy.context.collection.objects.link(so)
so.rotation_euler=(math.radians(45), math.radians(-15), math.radians(35))
sc = bpy.context.scene
sc.render.engine="CYCLES"; sc.cycles.device="CPU"; sc.cycles.samples=16
sc.render.resolution_x=320; sc.render.resolution_y=320
sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes=True
sc.world.node_tree.nodes["Background"].inputs[1].default_value=1.0
from pathlib import Path
sc.render.filepath = str(Path(".local/prevtest3.png").resolve())
bpy.ops.render.render(write_still=True)
print("PT3_DONE")
