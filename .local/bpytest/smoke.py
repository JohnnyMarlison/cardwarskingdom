import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
# куб + свет + камера
bpy.ops.mesh.primitive_cube_add(size=2)
cube = bpy.context.active_object
cube.location = (0, 0, 0)
bpy.ops.object.light_add(type='SUN', location=(3, -2, 5))
bpy.ops.object.camera_add(location=(4, -4, 3), rotation=(1.1, 0, 0.785))
scene.camera = bpy.context.active_object
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 16
scene.render.resolution_x = 256
scene.render.resolution_y = 256
scene.render.filepath = '//smoke.png'
bpy.ops.render.render(write_still=True)
print('RENDER_DONE')
