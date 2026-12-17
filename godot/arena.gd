extends Node3D
## Presentation only: no rules or profile writes in this scene.
const COLORS = {"C": "ffbd43", "S": "ff83ad", "B": "79db88", "I": "77d7ff", "N": "c5a2ff"}
const BIOMES = ["ebae43", "e9809e", "54ae87", "6bbbd8"]
const MOVES = {
	"deploy": "Расстановка",
	"flip": "Флюп",
	"drag": "Атака",
	"attack": "Атака",
	"play": "Карта",
	"hero": "Сила героя",
	"end": "Смена хода"
}
var replay: Dictionary
var cursor := 0
var figures := {}
var camera := Camera3D.new()
var hud := Label.new()
var footer := Label.new()
var paused := false
var elapsed := 0.0
var angle := 0.0
var tilt := 12.0
var garden := preload("res://garden.gd").new()
var smoke := false
var shared_box := BoxMesh.new()
var shared_orb := SphereMesh.new()
var inks: Dictionary = {}


func shape(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.scale = size
	if not inks.has(color):
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://ink.gdshader")
		paint.set_shader_parameter("pigment", Color(color))
		paint.set_shader_parameter("timber", color in ["683e31", "754634", "59332c"])
		inks[color] = paint
	part.material_override = inks[color]
	parent.add_child(part)
	return part


func cube(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return shape(parent, shared_box, at, size, color)


func orb(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return shape(parent, shared_orb, at, size, color)


func point(lane: int, side: int) -> Vector3:
	return Vector3((lane - 1.5) * 2.8, 0.0, 1.65 if side == 0 else -1.65)


func landscape() -> void:
	shared_orb.radial_segments = 16
	shared_orb.rings = 8
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("182741")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9d5ff")
	env.ambient_light_energy = 0.44
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color("ffe3c0")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	add_child(sun)
	add_child(garden)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.3
	aim()
	var grass := Image.new()
	if grass.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://meadow.art")) != OK:
		push_error("Meadow texture missing")
	grass.generate_mipmaps()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(28, 25)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(grass)
	mat.albedo_color = Color("e7e4cf")
	floor_mesh.material = mat
	var field := MeshInstance3D.new()
	field.mesh = floor_mesh
	field.position.y = -0.06
	add_child(field)
	cube(self, Vector3.DOWN * 0.24, Vector3(65, 0.28, 65), "849243")
	var mill := Node3D.new()
	add_child(mill)
	mill.position = Vector3(-6, 0, -4.9)
	shape(mill, CylinderMesh.new(), Vector3.UP, Vector3(1.55, 1.2, 1.55), "ffe2a2")
	var roof := CylinderMesh.new()
	roof.top_radius = 0
	shape(mill, roof, Vector3.UP * 2.65, Vector3(2, 0.62, 2), "b7563a")
	var rotor := Node3D.new()
	mill.add_child(rotor)
	rotor.position = Vector3(0, 2, 1)
	for i in 4:
		var blade := Node3D.new()
		rotor.add_child(blade)
		blade.rotation.z = i * PI / 2
		cube(blade, Vector3.UP * 0.83, Vector3(0.12, 1.66, 0.12), "784436")
		cube(blade, Vector3(0.18, 1.13, 0), Vector3(0.31, 1.03, 0.07), "fff4ce")
	if not smoke:
		rotor.create_tween().set_loops().tween_property(rotor, "rotation:z", TAU, 14).as_relative()


func aim() -> void:
	camera.position = Vector3(12 * sin(angle), tilt, 12 * cos(angle))
	camera.look_at(Vector3(0, 0.5, 0))


func spirit(unit: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(root)
	root.position = point(int(unit.lane), int(unit.side))
	var hue: String = COLORS[unit.suit]
	var shadow := MeshInstance3D.new()
	shadow.mesh = shared_orb
	shadow.scale = Vector3(1.42, 0.015, 0.68)
	shadow.position = Vector3(0.08, 0, 0)
	var shade := StandardMaterial3D.new()
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.albedo_color = Color("39244366")
	shadow.material_override = shade
	root.add_child(shadow)
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var art := preload("res://paintings.gd").find(unit.get("key", ""))
	if art:
		var stand := Sprite3D.new()
		stand.texture = art
		stand.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stand.pixel_size = 0.0038
		stand.offset.y = 265
		stand.position.y = 0.34 if unit.key == "I04" else 0.03
		stand.flip_h = unit.side == 1
		stand.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		body.add_child(stand)
		if not smoke:
			var breathe := stand.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			breathe.tween_property(stand, "scale:y", 1.06, 0.52)
			breathe.tween_property(stand, "scale:y", 0.98, 0.58)
	else:
		body.rotation.y = 0.28 if unit.side == 0 else -0.28
		if unit.get("key", "") in ["C03", "C06", "I03", "S02", "S01"]:
			cube(body, Vector3.UP * 0.87, Vector3(1.28, 1.13, 0.96), hue)
		else:
			orb(body, Vector3.UP * 0.83, Vector3(1.3, 1.29, 1.14), hue)
		orb(body, Vector3(0, 0.94, 0.37), Vector3(1.09, 0.82, 0.63), "162841")
		for s in [-1, 1]:
			orb(body, Vector3(s * 0.21, 1.04, 0.65), Vector3(0.12, 0.24, 0.10), "fff2bd")
			var ear := orb(body, Vector3(s * 0.38, 1.38, 0), Vector3(0.3, 0.65, 0.3), hue)
			ear.rotation.z = -s * 0.55
		var rig := preload("res://puppet.gd").new()
		rig.name = "Rig"
		body.add_child(rig)
		rig.assemble(self, body, unit, hue)
	var label := Label3D.new()
	label.name = "Stats"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 0.35, 1)
	label.pixel_size = 0.007
	label.font_size = 30
	label.outline_size = 9
	label.modulate = Color("fff2d9")
	root.add_child(label)
	if not smoke:
		root.scale = Vector3.ONE * 0.02
		(
			root
			. create_tween()
			. tween_property(root, "scale", Vector3.ONE, 0.38)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		var idle := body.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		if art:
			idle.tween_interval(0.07 * (int(unit.uid) % 5) + 0.01)
		idle.tween_property(body, "scale:x", 1.035, 0.53)
		idle.tween_property(body, "scale:x", 1.0, 0.59)
	return root


func render_frame(frame: Dictionary) -> void:
	garden.sync(self, frame.get("land", [0, 1, 2, 3]), frame.get("forts", [0, 0]))
	var present := {}
	for unit in frame.units:
		var uid := int(unit.uid)
		present[uid] = true
		if not figures.has(uid):
			figures[uid] = spirit(unit)
		var root: Node3D = figures[uid]
		var stats: Label3D = root.get_node("Stats")
		var resting: bool = unit.get("tired", false)
		var tags := PackedStringArray()
		if unit.shield:
			tags.append("Щит")
		if unit.ice:
			tags.append("Лёд")
		if unit.poison:
			tags.append("Яд %d" % unit.poison)
		if resting:
			tags.append("отдых")
		stats.text = "%d АТК   %d HP" % [unit.atk, unit.hp] + "\n" + " · ".join(tags)
		var pos := point(int(unit.lane), int(unit.side))
		root.position = pos
		if (
			not smoke
			and frame.action in ["drag", "attack", "flip"]
			and unit.get("animate", true)
			and unit.side == frame.side
			and unit.lane == frame.lane
		):
			if root.has_node("Body/Rig"):
				root.get_node("Body/Rig").set("swing", 1.0)
			var actor: Node3D = root.get_node("Body")
			var tween := actor.create_tween()
			tween.set_trans(Tween.TRANS_SINE)
			tween.tween_property(actor, "scale:y", 0.8, 0.09)
			tween.parallel().tween_property(actor, "position:z", -0.14 if unit.side else 0.14, 0.09)
			tween.tween_property(actor, "scale:y", 1.1, 0.14)
			tween.parallel()
			var dest := point(frame.get("impact", unit.lane), 1 - int(unit.side)) - pos

			tween.tween_property(actor, "position", dest * 0.84 + Vector3.UP * 0.28, 0.14)
			tween.tween_property(actor, "scale:y", 0.9, 0.06)
			tween.tween_property(actor, "position", Vector3.ZERO, 0.19)
			tween.parallel().tween_property(actor, "scale:y", 1.0, 0.19).set_trans(Tween.TRANS_BACK)
		if not smoke and root.get_meta("hp", unit.hp) > unit.hp:
			float_number(pos, int(unit.hp - root.get_meta("hp")))
			var hit := root.create_tween()
			hit.tween_property(root.get_node("Body"), "rotation:z", 0.21, 0.11)
			hit.tween_property(root.get_node("Body"), "rotation:z", 0, 0.23)
		if not smoke and root.get_meta("hp", unit.hp) < unit.hp:
			float_number(pos, int(unit.hp - root.get_meta("hp")))
		root.set_meta("hp", unit.hp)
	for uid in figures.keys():
		if not present.has(uid):
			var gone: Node3D = figures[uid]
			if not smoke and gone.has_meta("hp"):
				float_number(gone.position, -int(gone.get_meta("hp")))
			figures.erase(uid)
			if smoke:
				gone.queue_free()
			else:
				var tween := gone.create_tween()
				tween.tween_interval(0.18)
				(
					tween
					. tween_property(gone.get_node("Body"), "rotation:z", 1.32, 0.21)
					. set_trans(Tween.TRANS_QUAD)
					. set_ease(Tween.EASE_IN)
				)
				tween.tween_property(gone, "scale", Vector3.ONE * 0.01, 0.16)
				tween.tween_callback(gone.queue_free)
	hud.text = (
		"ВЫ   %d HP       •       РАУНД %d       •       %s   %d HP"
		% [frame.hp[0], frame.turn, replay.opponent, frame.hp[1]]
	)
	var caption: String = MOVES[frame.action]
	if cursor == replay.frames.size() - 1:
		caption = "Победа" if replay.winner == 0 else "Поражение"
	footer.text = "%s     |     Пробел: пауза     •     ← →: камера     •     R: повтор" % caption


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	smoke = "--check-replay" in OS.get_cmdline_user_args()
	replay = JSON.parse_string(FileAccess.get_file_as_string("res://match.json"))
	landscape()
	var layer := CanvasLayer.new()
	add_child(layer)
	for label in [hud, footer]:
		layer.add_child(label)
		label.size = Vector2(1280, 54)
		label.position.y = 14 if label == hud else 650
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 25 if label == hud else 19)
		label.add_theme_color_override(
			"font_color", Color("ffdc94") if label == hud else Color("c4e1ec")
		)
	if smoke:
		for i in range(replay.frames.size()):
			cursor = i
			render_frame(replay.frames[i])
		print("REPLAY_OK ", replay.frames.size())
		get_tree().quit()
	else:
		render_frame(replay.frames[0])


func _process(delta: float) -> void:
	if smoke:
		return
	angle = clampf(angle + Input.get_axis("ui_left", "ui_right") * delta, -0.48, 0.48)
	aim()
	if paused or cursor >= replay.frames.size() - 1:
		return
	elapsed += delta
	if elapsed >= 0.95:
		elapsed = 0
		cursor += 1
		render_frame(replay.frames[cursor])


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_SPACE:
		paused = not paused
		get_tree().paused = paused
	elif event.keycode == KEY_R:
		get_tree().paused = false
		get_tree().reload_current_scene()


func float_number(at: Vector3, delta: int) -> void:
	var tag := Label3D.new()
	add_child(tag)
	tag.position = at + Vector3.UP * 1.6
	tag.text = "%+d" % delta
	tag.font_size = 52
	tag.outline_size = 12
	tag.modulate = Color("ff7261" if delta < 0 else "73ffc8")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var rise := tag.create_tween()
	rise.tween_property(tag, "position:y", 2.6, 0.55)
	rise.tween_callback(tag.queue_free)
