import bpy, math
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)

def box(loc, color, name):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.active_object
    o.name = name
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color, 1)
    o.data.materials.append(m)

box((0, 2.0, 0), (1, 0, 0), "Y_UP")      # +Y красный
box((2.0, 0, 0), (0, 1, 0), "X_FR")      # +X зелёный
box((0, 0, 2.0), (0, 0, 1), "Z_RI")      # +Z синий

cam_data = bpy.data.cameras.new("cam")
cam = bpy.data.objects.new("cam", cam_data)
bpy.context.collection.objects.link(cam)
from mathutils import Matrix, Vector
loc = Vector((3.0, 1.0, 1.15))
target = Vector((0, 0.78, 0))
back = (loc - target).normalized()
right = Vector((0, 1, 0)).cross(back)
right.normalize()
up = back.cross(right)
rot = Matrix((right, up, back)).transposed()
cam.location = loc
cam.rotation_euler = rot.to_euler()
cam_data.type = "ORTHO"
cam_data.ortho_scale = 6
bpy.context.scene.camera = cam

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 8
scene.render.resolution_x = 240
scene.render.resolution_y = 240
scene.world = bpy.data.worlds.new("w")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[1].default_value = 2.0
scene.render.filepath = str(Path(".local/axistest.png").resolve())
bpy.ops.render.render(write_still=True)
print("AXIS_DONE")
