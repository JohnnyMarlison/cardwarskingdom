extends SubViewportContainer
## Independent tabletop set, lit and rendered only while the hub is visible.
var lens := Camera3D.new()
var stage := Node3D.new()
var travel: Tween


func build(b) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.own_world_3d = true
	add_child(view)
	view.add_child(stage)
	stage.add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 12
	lens.position = Vector3(0, 11, 16)
	lens.look_at(Vector3.ZERO)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("84d7ee")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("fff2df")
	sky.ambient_light_energy = 0.45
	lens.environment = sky
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-49, -32, 0)
	sun.shadow_enabled = true
	for i in 10:
		b.orb(stage, Vector3(i * 3 - 13, -2, -10), Vector3(9, 6 + i % 4, 9), "599b88")
	b.orb(stage, Vector3(0, -3, 0), Vector3(26, 5.5, 21), "875645")
	b.orb(stage, Vector3(0, -2.8, 0), Vector3(26, 6, 21), "93bd53")
	for i in 30:
		var a := i * TAU / 30
		var at := Vector3(9 * cos(a), -0.7, 7 * sin(a))
		b.cube(stage, at, Vector3(0.31, 1.6, 0.32), "754634")
		b.orb(
			stage,
			at + Vector3.UP,
			Vector3(1.55, 2 + i % 3 * 0.5, 1.55),
			"318861" if i % 2 else "60a74f"
		)
	for i in 24:
		b.orb(
			stage,
			Vector3(3 + sin(i * 0.35), 0.18 - i * 0.015, i * 0.3),
			Vector3(1.8, 0.07, 0.63),
			"eed591"
		)
	for i in 3:
		var hut := Node3D.new()
		stage.add_child(hut)
		hut.position = [Vector3(3, 0, -2), Vector3(-3, 0, -3), Vector3(7, -0.4, 1)][i]
		hut.scale = Vector3.ONE * (1.3 if i == 0 else 0.8)
		b.shape(hut, CylinderMesh.new(), Vector3.UP, Vector3(3, 1.35, 3), "ffe1a1")
		var cone := CylinderMesh.new()
		cone.top_radius = 0.04
		b.shape(
			hut, cone, Vector3.UP * 3.25, Vector3(4.1, 1, 4.1), ["c44934", "7547a7", "1b8c97"][i]
		)
		b.cube(hut, Vector3(0, 0.82, 1.47), Vector3(0.81, 1.51, 0.2), "754634")
		for x in [-1, 1]:
			b.orb(hut, Vector3(x, 1.41, 1.12), Vector3(0.56, 0.58, 0.37), "71d1ed")
		if i == 0:
			var wheel := Node3D.new()
			hut.add_child(wheel)
			wheel.position = Vector3(0, 2.91, 2.15)
			for j in 4:
				var vane := Node3D.new()
				wheel.add_child(vane)
				vane.rotation.z = j * PI / 2
				b.cube(vane, Vector3.UP, Vector3(0.11, 2, 0.12), "754634")
				b.cube(vane, Vector3(0.22, 1.39, 0), Vector3(0.37, 1.22, 0.08), "fff7d1")
			(
				wheel
				. create_tween()
				. set_loops()
				. tween_property(wheel, "rotation:z", TAU, 17)
				. as_relative()
			)
	for j in 16:
		var a := j * TAU / 16
		var stone = b.cube(
			stage,
			Vector3(-2 + cos(a) * 2.45, 0.31, 3 + sin(a) * 2.45),
			Vector3(0.5, 1.1, 0.88),
			"e5bf89"
		)
		stone.rotation.y = -a


func frame(home: bool) -> void:
	if travel:
		travel.kill()
	travel = lens.create_tween().set_parallel()
	travel.tween_property(lens, "size", 12.0 if home else 15.0, 0.45)
	travel.tween_property(lens, "position:x", 0.0 if home else -1.5, 0.45)
