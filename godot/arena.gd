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
var turf := ShaderMaterial.new()
var mill := Node3D.new()
var grass := MultiMeshInstance3D.new()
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
	return Vector3((lane - 1.5) * 2.8, 0.0, 2.08 if side == 0 else -2.08)


func landscape() -> void:
	shared_orb.radial_segments = 16
	shared_orb.rings = 8
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("182741")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d6dcff")
	env.ambient_light_energy = 0.56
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
	cube(self, Vector3.DOWN * 0.24, Vector3(65, 0.3, 65), "658448")
	var ground := shape(self, BoxMesh.new(), Vector3(0, -.055, 0), Vector3(28, .044, 22), "749550")
	turf.shader = preload("res://turf.gdshader")
	turf.set_shader_parameter("grass", Color("7fae3f"))
	ground.material_override = turf
	_meadow()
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
	var aura := preload("res://aura.gd").new()
	aura.name = "Aura"
	root.add_child(aura)
	body.rotation.y = PI if unit.side == 0 else 0.0
	var rig := preload("res://puppet.gd").new()
	rig.name = "Rig"
	body.add_child(rig)
	rig.assemble(self, unit)
	rig.scale = Vector3.ONE * 0.79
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
	return root


func render_frame(frame: Dictionary) -> void:
	garden.sync(self, frame.get("land", [-1, -1, -1, -1]), frame.get("forts", [0, 0]))
	var present := {}
	for unit in frame.units:
		var uid := int(unit.uid)
		present[uid] = true
		if not figures.has(uid):
			figures[uid] = spirit(unit)
		var root: Node3D = figures[uid]
		var biome: int = unit.get("land", -1)
		if biome != root.get_meta("biome", -1):
			root.set_meta("biome", biome)
			terrain(root, biome)
		var stats: Label3D = root.get_node("Stats")
		var resting: bool = unit.get("tired", false)
		var rig = root.get_node("Body/Rig")
		rig.frozen = bool(unit.ice)
		rig.tired = resting
		root.get_node("Aura").sync(self, unit)
		rig.poisoned = unit.poison > 0
		if unit.hp > root.get_meta("hp", unit.hp) or unit.atk > root.get_meta("attack", unit.atk):
			rig.cheer = 1.0
		if root.get_meta("shield", false) and not unit.shield:
			rig.velocity -= 3 / rig.mass
		root.set_meta("attack", unit.atk)
		root.set_meta("shield", unit.shield)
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
		if not root.has_meta("slot"):
			root.position = pos
		elif root.get_meta("slot") != pos:
			var old: Tween = root.get_meta("slide") if root.has_meta("slide") else null
			if old and old.is_valid():
				old.kill()
			var slide := root.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			slide.tween_property(root, "position", pos, .24)
			root.set_meta("slide", slide)
		root.set_meta("slot", pos)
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
			if actor.has_meta("action"):
				var previous: Tween = actor.get_meta("action")
				if previous and previous.is_valid():
					previous.kill()
			var tween := actor.create_tween()
			actor.set_meta("action", tween)
			tween.set_trans(Tween.TRANS_SINE)
			tween.tween_property(actor, "scale:y", 0.91, 0.12)
			tween.parallel().tween_property(actor, "position:z", -0.14 if unit.side else 0.14, 0.12)
			tween.tween_property(actor, "scale:y", 1.06, 0.19)
			tween.parallel()
			var dest: Vector3 = (
				frame.get("contact", point(frame.get("impact", unit.lane), 1 - int(unit.side)))
				- pos
			)

			rig.heading = atan2(dest.x, dest.z) - (PI if unit.side == 0 else 0.0)
			rig.heading = wrapf(rig.heading, -PI, PI)
			tween.tween_property(actor, "position", dest * 0.84 + Vector3.UP * 0.28, 0.19)
			tween.tween_property(actor, "scale:y", 0.9, 0.06)
			tween.tween_property(actor, "position", Vector3.ZERO, 0.26)
			tween.parallel().tween_property(actor, "scale:y", 1.0, 0.26)
		if not smoke and root.get_meta("hp", unit.hp) > unit.hp:
			float_number(pos, int(unit.hp - root.get_meta("hp")))
			rig.velocity -= 3.0 / rig.mass
			var hit := root.create_tween().set_trans(Tween.TRANS_SINE)
			hit.tween_property(root.get_node("Body"), "rotation:z", 0.14, 0.15)
			hit.tween_property(root.get_node("Body"), "rotation:z", 0, 0.23)
		if not smoke and root.get_meta("hp", unit.hp) < unit.hp:
			float_number(pos, int(unit.hp - root.get_meta("hp")))
		root.set_meta("hp", unit.hp)
	for uid in figures.keys():
		if not present.has(uid):
			var gone: Node3D = figures[uid]
			if not smoke and gone.has_meta("hp"):
				if has_method("_on_departure"):
					call("_on_departure", gone.position)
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
	if frame.has("hp"):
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


func terrain(root: Node3D, biome: int) -> void:
	var patch := root.get_node_or_null("Terrain")
	if patch:
		patch.free()
	if biome < 0:
		return
	patch = Node3D.new()
	patch.name = "Terrain"
	root.add_child(patch)
	shape(patch, CylinderMesh.new(), Vector3.ZERO, Vector3(2.15, 0.055, 1.83), "533d43")
	shape(patch, CylinderMesh.new(), Vector3.UP * 0.046, Vector3(2.05, 0.03, 1.74), BIOMES[biome])
	for side in [-1, 1]:
		var at := Vector3(0.8 * side, 0.11, -0.16)
		match biome:
			0:
				orb(patch, at + Vector3.UP * 0.15, Vector3(0.18, 0.49, 0.18), "ffd64d")
				orb(patch, at, Vector3(0.13, 0.4, 0.15), "58803a").rotation.z = side * 0.65
			1:
				cube(patch, at, Vector3(0.06, 0.45, 0.06), "fff6ec")
				orb(patch, at + Vector3.UP * 0.24, Vector3.ONE * 0.31, "f75299")
			2:
				orb(patch, at, Vector3(0.43, 0.07, 0.36), "326e47")
				orb(patch, at + Vector3.UP * 0.08, Vector3(0.17, 0.18, 0.17), "ffa1c5")
			3:
				cube(patch, at, Vector3(0.23, 0.6, 0.2), "a5f3ff").rotation.z = side * 0.42


func _meadow() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var leaf := SphereMesh.new()
	leaf.radial_segments = 6
	leaf.rings = 3
	batch.mesh = leaf
	batch.instance_count = 320 * 4
	var n := 0
	for i in 320:
		var theta := i * 2.39996
		var r := .79 + .27 * sin(i * 31.43) * sin(i * 31.43)
		var pos := Vector3(cos(theta) * 8 * r, 0, sin(theta) * 6 * r)
		for j in 4:
			var bloom := j == 3 and i % 4 == 0
			var dims := Vector3(.115, .041, .115) if bloom else Vector3(.062, .105, .047)
			# Чат батча (п.8): трава прямее (было криво .68 → .40) и сочнее.
			var basis := (
				Basis(Vector3.UP, j * 1.76) * Basis(Vector3.BACK, .40) * Basis.from_scale(dims)
			)
			batch.set_instance_transform(
				n, Transform3D(basis, pos + Vector3.UP * (.134 if bloom else .041))
			)
			batch.set_instance_color(
				n, Color("ffd23a" if bloom else ["4f8f2e", "7bb536", "3f7d27", "9fd14a"][j])
			)
			n += 1
	grass.multimesh = batch
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	grass.material_override = mat
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
