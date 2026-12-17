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
	cube(self, Vector3(0, -0.68, 0), Vector3(12.6, 0.8, 7.9), "59332c")
	cube(self, Vector3(0, -0.36, 0), Vector3(12.7, 0.1, 8), "edb969")
	cube(self, Vector3(0, -0.22, 0), Vector3(12.5, 0.2, 7.8), "754634")
	for lane in range(4):
		for side in range(2):
			var pos := point(lane, side)
			cube(self, pos + Vector3.DOWN * 0.12, Vector3(2.65, 0.23, 3.02), BIOMES[lane])
			cube(self, pos, Vector3(2.26, 0.03, 2.65), "39485d")
			for sign_x in [-1, 1]:
				for sign_z in [-1, 1]:
					var mark := pos + Vector3(sign_x * 1.08, 0.041, sign_z * 1.25)
					cube(self, mark, Vector3(0.17, 0.045, 0.17), "ffdc92").rotation.y = PI / 4
	# Wide planks continue past the widest camera framing.
	for i in range(-10, 11):
		cube(
			self,
			Vector3(0, -1.25, i * 1.86),
			Vector3(40, 0.32, 1.83),
			["683e31", "754634", "59332c"][posmod(i, 3)]
		)
	for x in [-6.0, 6.0]:
		for z in [-3.5, 3.5]:
			orb(self, Vector3(x, -0.1, z), Vector3(0.32, 0.16, 0.32), "edb969")


func aim() -> void:
	camera.position = Vector3(12 * sin(angle), tilt, 12 * cos(angle))
	camera.look_at(Vector3(0, 0.5, 0))


func spirit(unit: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(root)
	root.position = point(int(unit.lane), int(unit.side))
	var hue: String = COLORS[unit.suit]
	var base_color := "61ebd0" if unit.side == 0 else "ff7865"
	shape(root, CylinderMesh.new(), Vector3.UP * 0.12, Vector3(1.54, 0.10, 1.54), base_color)
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var art := preload("res://paintings.gd").find(unit.get("key", ""))
	if art:
		var stand := Sprite3D.new()
		stand.texture = art
		stand.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stand.pixel_size = 0.0038
		stand.position.y = 1.30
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
		var idle := body.create_tween().set_loops()
		idle.tween_property(body, "position:y", 0.085, 0.72)
		idle.tween_property(body, "position:y", 0, 0.72)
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
		var state := (
			"Щит" if unit.shield else ("Лёд" if unit.ice else ("Яд" if unit.poison else ""))
		)
		if resting:
			state += " • отдых"
		stats.text = "%s\n%d ATK   %d HP   %s" % [unit.name, unit.atk, unit.hp, state]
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
			var tween := root.create_tween()
			tween.tween_property(
				root, "position", pos + Vector3(0, 0.34, -1 if unit.side == 0 else 1), 0.19
			)
			tween.tween_property(root, "position", pos, 0.26)
		if not smoke and root.get_meta("hp", unit.hp) > unit.hp:
			float_number(pos, int(unit.hp - root.get_meta("hp")))
			var hit := root.create_tween()
			hit.tween_property(root, "rotation:z", 0.21, 0.11)
			hit.tween_property(root, "rotation:z", 0, 0.23)
		if not smoke and root.get_meta("hp", unit.hp) < unit.hp:
			float_number(pos, int(unit.hp - root.get_meta("hp")))
		root.set_meta("hp", unit.hp)
	for uid in figures.keys():
		if not present.has(uid):
			var gone: Node3D = figures[uid]
			figures.erase(uid)
			if smoke:
				gone.queue_free()
			else:
				var tween := gone.create_tween()
				tween.tween_interval(0.18)
				tween.tween_property(gone, "scale", Vector3.ONE * 0.01, 0.24)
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
