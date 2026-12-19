import bpy, math
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)

def sph(loc, scale, color, name):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color, 1)
    o.data.materials.append(m)

# позы как mount() в harvest.gd
sph((0, 0.98, 0), (0.26, 0.3, 0.23), (0, 0, 1), "spine")            # синий
sph((0, 1.33, 0), (0.2, 0.2, 0.19), (0, 1, 0), "neck")              # зелёный (1.27+.06)
for i, (x, z) in enumerate(((0.18, 0.32), (-0.18, 0.32), (0.18, -0.32), (-0.18, -0.32))):
    sph((x, 0.6, z), (0.1, 0.27, 0.12), (1, 0, 0), f"leg{i}")        # красный (0.84-0.24)
    sph((x, 0.36, z + 0.04), (0.11, 0.07, 0.16), (1, 0.6, 0), f"foot{i}")
sph((0, 1.16, -0.48), (0.08, 0.2, 0.08), (1, 1, 0), "tail")          # жёлтый

from mathutils import Matrix, Vector
cam_data = bpy.data.cameras.new("cam")
cam = bpy.data.objects.new("cam", cam_data)
bpy.context.collection.objects.link(cam)
loc = Vector((3.0, 1.0, 1.15)); target = Vector((0, 0.78, 0))
back = (loc - target).normalized()
right = Vector((0, 1, 0)).cross(back); right.normalize()
up = back.cross(right)
cam.location = loc
cam.rotation_euler = Matrix((right, up, back)).transposed().to_euler()
cam_data.type = "ORTHO"; cam_data.ortho_scale = 2.4
bpy.context.scene.camera = cam
sun = bpy.data.lights.new("s", "SUN"); sun.energy = 4
so = bpy.data.objects.new("s", sun); bpy.context.collection.objects.link(so)
so.rotation_euler = (math.radians(45), 0, math.radians(35))
sc = bpy.context.scene
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 8
sc.render.resolution_x = 240; sc.render.resolution_y = 240
sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[1].default_value = 1.5
sc.render.filepath = str(Path(".local/dogtest.png").resolve())
bpy.ops.render.render(write_still=True)
print("DOG_DONE")
