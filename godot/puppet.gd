extends Skeleton3D
## Rigid skin segments. Model space +Z is forward. All forces are presentation only.
const Contour = preload("res://contour.gd")
const INK = "292035"
const MILK = "fff2cf"
# width, height, depth, palette, gait
const FORMS = {
	"C01": [1.12, 0.92, 1.32, "ffaf38", "trot"],
	"C02": [1.12, 1.49, 1.04, "ffbf3d", "march"],
	"C03": [1.22, 1.12, 0.98, "ed992f", "stilt"],
	"C04": [1.08, 1.18, 0.97, "f6b248", "march"],
	"C05": [0.87, 1.15, 0.85, "e9984a", "stilt"],
	"C06": [1.56, 1.52, 1.30, "ed8a2c", "heavy"],
	"S01": [1.17, 1.16, 1.10, "ff8094", "march"],
	"S02": [1.50, 1.36, 1.25, "f483a2", "heavy"],
	"S03": [1.24, 1.05, 1.41, "d62f5a", "trot"],
	"S04": [1.11, 1.14, 1.12, "fe9ec7", "float"],
	"S05": [1.14, 1.24, 1.04, "ec477f", "march"],
	"B01": [1.21, 1.15, 1.04, "90c955", "march"],
	"B02": [1.23, 0.96, 1.45, "98c865", "trot"],
	"B03": [1.47, 1.28, 1.23, "529c72", "heavy"],
	"B04": [1.10, 0.84, 1.61, "7bbb43", "trot"],
	"B05": [1.28, 1.01, 1.03, "8acd65", "march"],
	"I01": [0.88, 1.06, 0.94, "76ccf5", "march"],
	"I02": [0.94, 1.12, 0.82, "6eb9e8", "stilt"],
	"I03": [1.48, 1.27, 1.31, "99deff", "heavy"],
	"I04": [1.04, 0.95, 0.95, "6954ac", "float"],
	"I05": [1.02, 1.04, 0.91, "8dbdf3", "float"],
	"N01": [1.14, 1.06, 1.36, "d9a864", "trot"],
	"N02": [0.98, 0.91, 1.31, "ea8340", "trot"],
	"N03": [1.46, 1.27, 1.44, "ae8bd5", "trot"]
}
var phase := 0.0
var swing := 0.0
var frozen := false
var tired := false
var gait: String
var mass: float
var poisoned := false
var cheer := 0.0
var chill := 0.0
var lean := 0.0
var velocity := 0.0
var heading := 0.0
var blink := 0.0
var eyes: Array[Node3D] = []
var height: float
var key: String
var expedition := false


func joint(title: String, local: Vector3, parent: int = -1) -> BoneAttachment3D:
	var id := add_bone(title)
	if parent >= 0:
		set_bone_parent(id, parent)
	set_bone_rest(id, Transform3D(Basis.IDENTITY, local))
	set_bone_pose_position(id, local)
	var pivot := BoneAttachment3D.new()
	add_child(pivot)
	pivot.bone_idx = id
	return pivot


func assemble(b, u: Dictionary) -> void:
	key = u.get("key", str(u.suit) + "01")
	var form: Array = FORMS[key]
	var w: float = form[0]
	var h: float = form[1]
	var z: float = form[2]
	var hue: String = form[3]
	gait = form[4]
	mass = w * h * z
	height = h / 2 + 0.34
	if gait == "float":
		height += 0.38
	if gait == "stilt":
		height += 0.21
	phase = float(u.uid) * 2.4
	blink = 1.1 + fmod(phase, 3.0)
	expedition = u.get("expedition", false) or key in preload("res://grimoire.gd").FRONTIER
	if expedition:
		preload("res://harvest.gd").mount(self, u.get("mini", false))
		return
	if not expedition and key in ["C02", "S03", "I04", "B05"]:
		featured(b)
		return
	var chest := joint("spine", Vector3.UP * height)
	var head := joint("neck", Vector3(0, 0.07, z * (0.55 if key == "B03" else 0.36)), 0)
	var tail := joint("tail", Vector3(0, 0, -z * 0.41), 0)
	var accent: String = {"C": "609f43", "S": "fff0d7", "B": "285951", "I": "bcf4ff", "N": "fbc574"}[
		u.suit
	]
	preload("res://costume.gd").dress(
		self, b, chest, head, tail, key, Vector3(w, h, z), hue, accent
	)
	b.orb(
		head,
		Vector3.ZERO,
		Vector3(w * 0.79, h * 0.61, 0.48),
		hue if gait == "trot" or key in ["S04", "I03"] else INK
	)
	for d in [-1, 1]:
		var eye: Node3D = b.orb(
			head,
			Vector3(d * 0.17, 0.04, 0.23),
			Vector3(0.09, 0.16, 0.07),
			INK if gait == "trot" or key in ["S04", "I03"] else MILK
		)
		eyes.append(eye)
	b.orb(head, Vector3(0, -0.08, 0.235), Vector3(0.12, 0.044, 0.04), MILK)
	for d in [-1, 1]:
		var arm := joint("arm" + str(d), Vector3(d * w * 0.39, 0.04, 0.13), 0)
		if key == "I04":
			for j in 3:
				var wing: Node3D = b.orb(
					arm,
					Vector3(d * (0.12 + 0.22 * j), 0.13 * j, 0),
					Vector3(0.44, 0.68 - 0.08 * j, 0.17),
					accent
				)
				wing.rotation.z = -d * 0.45
		elif gait != "trot":
			b.orb(arm, Vector3(d * 0.13, -0.20, 0.04), Vector3(0.31, 0.57, 0.34), accent)
			b.orb(arm, Vector3(d * 0.14, -0.4, 0.13), Vector3.ONE * 0.27, hue)
			if key == "C04" and d == -1:
				# Чат батча-10: у стрелка в руке ЛУК (не «мистер картошка»).
				_bow(b, arm, Vector3(d * 0.14, -0.4, 0.13))
	for i in 4 if gait == "trot" else 2:
		var leg := joint(
			"leg%d" % i,
			Vector3(
				(-1 if i % 2 else 1) * w * 0.24,
				height - h * 0.32,
				(0.36 if i < 2 else -0.36) if gait == "trot" else 0.0
			)
		)
		var length := height - h * 0.32
		if gait == "float":
			length = 0.27
		b.orb(leg, Vector3.DOWN * length * 0.5, Vector3(0.15, length, 0.15), INK)
		b.orb(leg, Vector3(0, 0.1 - length, 0.075), Vector3(0.29, 0.20, 0.40), accent)
	_details(b, chest, head, tail, w, h, z, accent)


func _bow(b, arm, at: Vector3) -> void:
	# Дуга лука в вертикальной плоскости (йц — вперёд) + тетива.
	for i in 9:
		var t := -PI * 0.5 + PI * i / 8.0
		b.orb(arm, at + Vector3(0, sin(t) * 0.3, -0.1 + cos(t) * 0.2), Vector3.ONE * 0.045, "8a5938")
	b.cube(arm, at + Vector3(0, 0, -0.1), Vector3(0.02, 0.6, 0.02), INK)


func _details(b, chest, head, tail, w: float, h: float, z: float, accent: String) -> void:
	var top := Vector3.UP * h * 0.47
	if key in ["C05", "B05", "I05"]:
		var hat := CylinderMesh.new()
		hat.top_radius = 0.0
		var cloth: String = {"C05": "855138", "B05": "944475", "I05": "494791"}[key]
		b.orb(chest, top, Vector3(1.76, 0.13, 1.42), cloth)
		b.shape(chest, hat, top + Vector3.UP * 0.19, Vector3(0.98, 0.29, 0.98), cloth)
	elif key == "S03":
		for x in [-0.21, 0.21]:
			b.orb(chest, Vector3(x, 0.02, 0), Vector3(0.22, 1.04, 1.39), MILK)
			b.orb(head, Vector3(x, 0.34, 0), Vector3(0.04, 0.43, 0.04), INK)
			b.orb(head, Vector3(x, 0.56, 0), Vector3.ONE * 0.11, INK)
	elif key.begins_with("C") and key != "C01":
		for d in [-1, 1]:
			var leaf: Node3D = b.orb(
				tail, Vector3(d * 0.28, -0.08, 0), Vector3(0.48, h, 0.31), accent
			)
			leaf.rotation.z = -d * 0.62
		for i in 3:
			b.orb(chest, top + Vector3((i - 1) * 0.21, 0, 0), Vector3(0.24, 0.27, 0.3), "ffcf48")
	elif key.begins_with("S"):
		b.orb(chest, top, Vector3(w * 0.87, 0.29, z * 0.85), MILK)
		b.orb(chest, top + Vector3.UP * 0.18, Vector3.ONE * 0.29, "c12555")
	elif key in ["B01", "B03", "B04"]:
		for i in 3:
			b.orb(chest, top + Vector3(0, -0.045 * i, -0.26 * i), Vector3(0.2, 0.39, 0.32), accent)
		b.orb(tail, Vector3(0, 0, -0.34), Vector3(0.28, 0.27, 0.87), accent)
	else:
		for d in [-1, 1]:
			var ear: Node3D = b.orb(
				chest, Vector3(d * w * 0.35, h * 0.4, 0), Vector3(0.31, 0.56, 0.25), accent
			)
			ear.rotation.z = -d * 0.52
		b.orb(
			tail,
			Vector3(0, 0.12, -0.25),
			Vector3(0.46, 0.45, 0.82 if key == "N02" else 0.48),
			accent
		)
	if key in ["N01", "N03", "B02", "C01", "N02"]:
		var elephant := key in ["N01", "N03"]
		b.orb(
			head,
			Vector3(0, -0.14, 0.31),
			Vector3(0.31, 0.58 if elephant else 0.2, 0.28),
			"ffab92" if key == "B02" else accent
		)
		if elephant:
			for d in [-1, 1]:
				b.orb(head, Vector3(0.58 * d, 0, 0), Vector3(0.59, 0.78, 0.17), accent)
	if key == "I04":
		b.orb(chest, Vector3.DOWN * 0.24, Vector3(1.08, 0.18, 1.02), "ff8041")
		b.orb(tail, Vector3(0, -0.21, -0.22), Vector3(0.27, 0.13, 0.74), "ff8041")
	if key == "C01":
		# Чат батча-10: Цербер — три головы (боковые на шее, как в .art),
		# иначе модель при найме не читалась как цербер.
		for d in [-1, 1]:
			var side: Node3D = b.orb(
				head, Vector3(d * 0.36, 0.06, -0.04), Vector3(0.3, 0.3, 0.34), "ffaf38"
			)
			b.orb(side, Vector3(d * 0.1, 0.26, -0.04), Vector3(0.1, 0.18, 0.07), accent).rotation.z = (
				-d * 0.35
			)
			b.orb(side, Vector3(d * 0.24, 0.24, -0.06), Vector3(0.09, 0.16, 0.06), accent).rotation.z = (
				-d * 0.5
			)
			b.orb(side, Vector3(d * 0.16, -0.06, 0.24), Vector3(0.2, 0.16, 0.24), "fff2cf")
			for e in [0.09, 0.24]:
				eyes.append(
					b.orb(side, Vector3(d * e, 0.08, 0.26), Vector3.ONE * 0.055, INK)
				)
			b.orb(side, Vector3(d * 0.17, -0.04, 0.44), Vector3.ONE * 0.05, INK)


func _physics_process(dt: float) -> void:
	chill += dt
	rotation.z = 0.014 * sin(chill * 24) if frozen else (0.06 * sin(chill * 4) if poisoned else 0.0)
	if frozen:
		return
	cheer = maxf(0, cheer - dt * 1.8)
	phase += dt * (2.8 if not tired else 1.7) / sqrt(mass)
	swing = maxf(0, swing - dt * 1.9)
	blink -= dt
	if blink < 0:
		blink = 2.8 + 0.8 * sin(phase)
	for eye in eyes:
		eye.scale.y = lerpf(.025, .16, smoothstep(0., .065, absf(blink - .065)))
	# Damped angular spring: recoil and secondary motion, never moves the lane root.
	velocity += dt * ((swing * 0.36 - lean) * 128.0 / mass - velocity * 13.0 / sqrt(mass))
	lean += velocity * dt
	rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-dt * 18))
	heading *= exp(-dt * 4.0)
	var lift := sin(phase) * (0.13 if gait == "float" else 0.03)
	set_bone_pose_position(
		0,
		(
			Vector3.UP
			* (height + lift + 0.09 * swing + 0.22 * sin(cheer * PI) - float(poisoned) * 0.09)
		)
	)
	set_bone_pose_rotation(0, Quaternion(Vector3.RIGHT, lean + 0.034 * sin(phase)))
	if not expedition and key in ["C02", "S03", "I04", "B05"]:
		perform()
		return
	set_bone_pose_rotation(1, Quaternion(Vector3.UP, sin(phase * 0.65) * 0.14))
	set_bone_pose_rotation(2, Quaternion(Vector3.UP, 0.24 * sin(phase * 1.6) - lean))
	for i in 2:
		var flap := (
			sin(phase * 2.7) * 0.64
			if key == "I04" and not expedition
			else sin(phase) * 0.13 + sin(PI * swing) * 0.9
		)
		set_bone_pose_rotation(3 + i, Quaternion(Vector3.BACK, (1 - 2 * i) * flap))
		if key in ["S03", "S04"]:
			flap = sin(phase * (3.3 if key == "S03" else 1.85)) * .54
			pose(3 + i, Vector3.UP, (1 - 2 * i) * flap)
	if expedition and key == "C06":
		pose(4, Vector3.RIGHT, -.08 + .045 * sin(phase - .4) + sin(PI * swing) * 1.24)
	if expedition and key == "C03":
		pose(2, Vector3.UP, .08 * sin(phase * 1.6))
	for i in range(5, get_bone_count()):
		var step := (
			sin(swing * TAU * 2) * sin(PI * swing) * 0.92
			if i in [5, 8]
			else -sin(swing * TAU * 2) * sin(PI * swing) * 0.92
		)
		set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, step))


func taper(b, parent, at: Vector3, size: Vector3, color: String, tip: float) -> Node3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 7
	mesh.top_radius = tip
	return b.shape(parent, mesh, at, size, color)


func featured(b) -> void:
	var torso := joint("spine", Vector3.UP * height)
	if key == "B05":
		shaman(b, torso)
	elif key == "C02":
		height = 1.04
		b.shape(
			torso,
			Contour.skin(
				"armor",
				[
					[-0.39, 0, 0, 0],
					[-0.31, 0.38, 0.29, 0],
					[-0.18, 0.34, 0.25, 0],
					[0.08, 0.46, 0.36, 0.05],
					[0.24, 0.48, 0.34, 0.02],
					[0.35, 0.31, 0.26, 0],
					[0.39, 0, 0, 0]
				]
			),
			Vector3.ZERO,
			Vector3.ONE,
			"ad5937"
		)
		taper(b, torso, Vector3.DOWN * 0.28, Vector3(0.97, 0.14, 0.74), "56333a", 0.35)
		var helm := joint("visor", Vector3.UP * 0.63, 0)
		b.shape(
			helm,
			Contour.skin(
				"helm",
				[
					[-0.33, 0, 0, 0],
					[-0.24, 0.39, 0.33, 0],
					[0.06, 0.37, 0.32, 0],
					[0.19, 0.35, 0.31, 0],
					[0.29, 0.21, 0.21, 0],
					[0.32, 0, 0, 0]
				]
			),
			Vector3.ZERO,
			Vector3.ONE,
			"ffcb47"
		)
		for n in 9:
			var a := n * TAU / 9
			b.orb(helm, Vector3(cos(a) * 0.37, 0.125, sin(a) * 0.32), Vector3.ONE * 0.064, "ffed9d")
		b.cube(helm, Vector3(0, 0, 0.33), Vector3(0.58, 0.2, 0.1), INK)
		var crest := joint("plume", Vector3.UP * 0.26, 1)
		taper(b, crest, Vector3.UP * 0.16, Vector3(0.29, 0.26, 0.35), "439952", 0.01).rotation.x = -0.53
		for d in [-1, 1]:
			eyes.append(b.cube(helm, Vector3(d * 0.13, 0, 0.39), Vector3(0.06, 0.14, 0.03), MILK))
			var arm := joint("pauldron%d" % d, Vector3(d * 0.45, 0.18, 0), 0)
			attach(
				b,
				arm,
				Contour.skin(
					"gauntlet",
					[
						[-0.55, 0, 0, 0.08],
						[-0.48, 0.16, 0.15, 0.06],
						[-0.21, 0.105, 0.11, 0],
						[0, 0.17, 0.15, 0],
						[0.12, 0, 0, 0]
					]
				),
				"663639",
				Vector3.DOWN
			)
			b.orb(arm, Vector3.ZERO, Vector3(0.42, 0.32, 0.49), "ffb730")
			if d < 0:
				for i in 3:
					var guard := taper(
						b,
						arm,
						Vector3(0, -0.26, 0.23 + i * 0.059),
						Vector3.ONE * [0.92, 0.78, 0.35][i],
						["ffca51", "793f34", "f99c30"][i],
						0.5
					)
					guard.scale.y = 0.04
					guard.rotation.x = PI / 2
			else:
				b.cube(arm, Vector3(0, 0, 0.23), Vector3(0.08, 1.35, 0.08), "613632")
				taper(b, arm, Vector3(0, 0.64, 0.23), Vector3(0.31, 0.32, 0.3), "f4d25b", 0.19)
		for d in [-1, 1]:
			var boot := joint("boot%d" % d, Vector3(d * 0.44, -0.2, 0), 0)
			b.cube(boot, Vector3.DOWN * 0.26, Vector3(0.19, 0.52, 0.18), "693a33")
			b.cube(boot, Vector3(0, -0.5, 0.08), Vector3(0.29, 0.22, 0.4), "482b34")
		# Чат батча-10: скакун-собака под рыцарем — «всадник», а не пехотинец.
		for sx in [-1, 1]:
			for sz in [1, -1]:
				b.orb(
					torso,
					Vector3(sx * 0.24, -0.87, sz * 0.32),
					Vector3(0.17, 0.32, 0.17),
					"ffbf3d"
				)
				b.orb(
					torso,
					Vector3(sx * 0.24, -1.02, sz * 0.34),
					Vector3(0.2, 0.09, 0.24),
					"56333a"
				)
		b.orb(torso, Vector3(0, -0.5, -0.42), Vector3(0.66, 0.5, 0.6), "ffbf3d")
		b.orb(torso, Vector3(0, -0.54, 0.36), Vector3(0.62, 0.52, 0.66), "ffbf3d")
		b.orb(torso, Vector3(0, -0.34, 0), Vector3(0.7, 0.16, 0.98), "609f43")
		var mhead: Node3D = b.orb(torso, Vector3(0, -0.3, 0.68), Vector3(0.46, 0.42, 0.46), "ffbf3d")
		for d in [-1, 1]:
			b.orb(
				mhead, Vector3(d * 0.16, 0.3, -0.06), Vector3(0.1, 0.18, 0.08), "ffbf3d"
			).rotation.z = -d * 0.35
			eyes.append(b.orb(mhead, Vector3(d * 0.12, 0.06, 0.2), Vector3.ONE * 0.06, INK))
		b.orb(mhead, Vector3(0, -0.1, 0.36), Vector3(0.22, 0.16, 0.24), "fff2cf")
		b.orb(mhead, Vector3(0, -0.06, 0.54), Vector3.ONE * 0.06, INK)
		b.orb(torso, Vector3(0, -0.44, -0.78), Vector3(0.16, 0.16, 0.4), "ffbf3d")
	elif key == "S03":
		height = 0.64
		var coat := Contour.skin(
			"coat",
			[
				[-0.65, 0, 0, 0],
				[-0.53, 0.31, 0.28, 0],
				[-0.35, 0.37, 0.32, 0],
				[-0.18, 0.32, 0.29, 0],
				[0.08, 0.27, 0.24, 0.02],
				[0.35, 0.36, 0.33, 0],
				[0.52, 0.31, 0.29, -0.06],
				[0.68, 0, 0, -0.22]
			]
		)
		b.shape(torso, coat, Vector3.ZERO, Vector3.ONE, "d93663").rotation.x = PI / 2
		for z in [-0.32, 0.32]:
			b.orb(torso, Vector3(0, 0, z), Vector3(0.74, 0.68, 0.14), MILK)
		var muzzle := joint("sniffer", Vector3(0, 0.24, 0.64), 0)
		var snout := Contour.skin(
			"snout",
			[
				[-0.26, 0, 0, 0],
				[-0.21, 0.28, 0.22, 0],
				[0, 0.35, 0.29, 0],
				[0.19, 0.31, 0.25, 0],
				[0.27, 0.21, 0.18, 0],
				[0.3, 0, 0, 0]
			]
		)
		b.shape(muzzle, snout, Vector3.ZERO, Vector3.ONE, "fc5578")
		b.orb(muzzle, Vector3(0, -0.09, 0.31), Vector3(0.47, 0.3, 0.46), MILK)
		b.orb(muzzle, Vector3(0, 0, 0.52), Vector3(0.17, 0.14, 0.1), INK)
		for d in [-1, 1]:
			for i in 3:
				b.orb(
					muzzle,
					Vector3(d * (0.085 + i * 0.038), -0.1 + i % 2 * 0.035, 0.51 - i * 0.016),
					Vector3.ONE * 0.027,
					"ae4252"
				)
		var brush := joint("candy_tail", Vector3(0, 0, -0.51), 0)
		var tuft := taper(
			b, brush, Vector3(0, 0.22, -0.31), Vector3(0.45, 0.5, 0.45), "f75376", 0.07
		)
		tuft.rotation.x = -0.85
		for d in [-1, 1]:
			eyes.append(
				b.orb(muzzle, Vector3(d * 0.18, 0.08, 0.25), Vector3(0.08, 0.15, 0.05), INK)
			)
			var ear := joint("ear%d" % d, Vector3(d * 0.21, 0.2, 0), 1)
			taper(b, ear, Vector3.UP * 0.14, Vector3(0.29, 0.23, 0.24), "bf2857", 0.0).rotation.z = (
				-d * 0.28
			)
		for i in 4:
			var paw := joint(
				"paw%d" % i, Vector3(0.27 if i % 2 else -0.27, -0.17, 0.39 if i < 2 else -0.39), 0
			)
			attach(
				b,
				paw,
				Contour.skin(
					"paw",
					[
						[-0.46, 0, 0, 0.1],
						[-0.42, 0.13, 0.16, 0.08],
						[-0.3, 0.085, 0.09, 0],
						[-0.13, 0.11, 0.12, -0.04],
						[0.1, 0.135, 0.16, 0],
						[0.16, 0, 0, 0]
					]
				),
				"9e2049",
				Vector3.DOWN
			)
	else:
		height = 1.29
		b.shape(
			torso,
			Contour.skin(
				"bat",
				[
					[-0.55, 0, 0, -0.21],
					[-0.25, 0.14, 0.16, -0.12],
					[0.02, 0.31, 0.24, 0],
					[0.22, 0.39, 0.29, 0],
					[0.4, 0.28, 0.24, 0],
					[0.49, 0, 0, 0]
				]
			),
			Vector3.ZERO,
			Vector3.ONE,
			"523a99"
		)
		b.orb(torso, Vector3(0, 0.16, 0.15), Vector3(0.67, 0.58, 0.43), MILK)
		b.orb(torso, Vector3(0, 0.17, 0.33), Vector3(0.32, 0.34, 0.08), "69cffa")
		b.orb(torso, Vector3(-0.04, 0.215, 0.399), Vector3.ONE * 0.059, MILK)
		eyes.append(b.orb(torso, Vector3(0, 0.17, 0.35), Vector3(0.17, 0.16, 0.09), "23459d"))
		for d in [-1, 1]:
			var horn := taper(
				b, torso, Vector3(d * 0.23, 0.55, 0), Vector3(0.25, 0.25, 0.2), "96f4ff", 0.01
			)
			horn.rotation.z = (-d * 0.4)
			var wing := joint("wing%d" % d, Vector3(d * 0.23, 0.24, 0), 0)
			var wrist := joint("wrist%d" % d, Vector3(d * 0.59, 0.08, 0), wing.bone_idx)
			attach(
				b,
				wing,
				Contour.skin(
					"fin%d" % d,
					[
						[-0.14, 0, 0, 0],
						[-0.08, 0.27, 0.24, 0],
						[0, 0.64, 0.25, 0],
						[0.12, 0.28, 0.12, 0],
						[0.15, 0, 0, 0]
					]
				),
				"4786dd",
				Vector3.RIGHT * d
			)
			for j in 3:
				var shard := taper(
					b,
					wrist,
					Vector3(d * 0.16, -0.11 * j, -0.15 * j),
					Vector3(0.29, 0.36, 0.25),
					"a5edff",
					0.0
				)
				shard.rotation.z = -d * (1.14 + j * 0.44)
			var foot := joint("talon%d" % d, Vector3(0.12 * d, -0.41, 0), 0)
			b.cube(foot, Vector3.ZERO, Vector3(0.11, 0.19, 0.19), "74cde7")


func pose(id: int, axis: Vector3, value: float) -> void:
	set_bone_pose_rotation(id, Quaternion(axis, value))


func perform() -> void:
	var beat := sin(phase)
	var recoil := lean - 0.36 * swing
	match key:
		"B05":
			pose(1, Vector3.UP, 0.29 * sin(phase * 0.52))
			pose(2, Vector3.RIGHT, 0.11 * sin(phase - 0.45) - recoil)
			pose(3, Vector3.RIGHT, 0.26 * beat - 0.7 * swing)
			pose(4, Vector3.RIGHT, 0.12 * sin(phase + 0.3) + sin(PI * swing) * 1.24)
		"C02":
			pose(1, Vector3.UP, 0.26 * sin(phase * 0.67))
			pose(2, Vector3.RIGHT, 0.2 * beat - lean * 2)
			pose(3, Vector3.RIGHT, 0.15 * beat - 0.48 - absf(recoil) * 2)
			pose(4, Vector3.RIGHT, 0.13 * beat + swing * 1.7)
			for j in 2:
				pose(5 + j, Vector3.RIGHT, (1 - j * 2) * sin(swing * TAU) * 0.65)
		"S03":
			pose(1, Vector3.RIGHT, 0.19 * sin(phase * 2) + lean * 2)
			pose(2, Vector3.UP, sin(phase * 3) * 0.62)
			for j in 2:
				pose(3 + j, Vector3.BACK, (1 - j * 2) * (0.18 * beat + absf(recoil) * 2))
			for j in 4:
				pose(5 + j, Vector3.RIGHT, (1 if j in [0, 3] else -1) * sin(swing * TAU * 2) * 0.87)
		"I04":
			for j in 2:
				var signum := j * 2 - 1
				pose(1 + j * 3, Vector3.BACK, signum * (0.75 * sin(phase * 3) + recoil))
				pose(2 + j * 3, Vector3.BACK, signum * (0.54 * sin(phase * 3 - 1) - swing))
				pose(3 + j * 3, Vector3.RIGHT, beat * 0.3 + swing)


# Keep local contours on their joint even if the renderer skips skinning.
func attach(b, pivot: BoneAttachment3D, mesh: ArrayMesh, color: String, axis: Vector3) -> void:
	var offset := Vector3.ZERO
	var size := Vector3.ONE
	if axis.x != 0:
		offset = axis * 0.29
		size.x = 0.61
	var part: MeshInstance3D = b.shape(pivot, mesh, offset, size, color)
	part.set_meta("joint_contour", true)


func shaman(b, body) -> void:
	var robe := Contour.skin(
		"mantle",
		[
			[-0.55, 0, 0, 0],
			[-0.5, 0.57, 0.46, 0],
			[-0.37, 0.54, 0.43, 0],
			[0.1, 0.34, 0.32, 0],
			[0.29, 0.47, 0.35, 0],
			[0.42, 0, 0, 0]
		]
	)
	b.shape(body, robe, Vector3.ZERO, Vector3.ONE, "314769")
	for i in 13:
		var a := i * TAU / 13
		b.orb(
			body,
			Vector3(cos(a) * 0.435, 0.2 - 0.16 * sin(a), sin(a) * 0.36),
			Vector3.ONE * 0.103,
			"ffcf58" if i % 2 else "52e9ca"
		)
	var face := joint("mask", Vector3.UP * 0.54, 0)
	b.orb(face, Vector3.ZERO, Vector3(0.97, 0.65, 0.75), "43967e")
	var crown := joint("lily", Vector3.UP * 0.29, 1)
	b.orb(crown, Vector3.ZERO, Vector3(1.15, 0.095, 0.91), "82b940")
	for n in 5:
		var petal: Node3D = b.orb(
			crown,
			Vector3(0.14 * cos(n * 1.257), 0.1, 0.14 * sin(n * 1.257)),
			Vector3(0.18, 0.32, 0.18),
			"ff8d99"
		)
		petal.rotation.z = cos(n * 1.257) * 0.68
	for d in [-1, 1]:
		b.orb(face, Vector3(d * 0.27, 0.14, 0.25), Vector3.ONE * 0.29, MILK)
		eyes.append(b.orb(face, Vector3(d * 0.27, 0.14, 0.38), Vector3(0.1, 0.16, 0.06), INK))
		var sleeve := joint("sleeve%d" % d, Vector3(d * 0.43, 0.2, 0), 0)
		attach(
			b,
			sleeve,
			Contour.skin(
				"sleeve",
				[
					[-0.6, 0, 0, 0.21],
					[-0.52, 0.18, 0.17, 0.18],
					[-0.23, 0.125, 0.13, 0],
					[0, 0.15, 0.14, 0],
					[0.12, 0, 0, 0]
				]
			),
			"619a70",
			Vector3.DOWN
		)
		if d == 1:
			b.cube(sleeve, Vector3(0, 0, 0.34), Vector3(0.07, 1.83, 0.07), "754634")
			b.orb(sleeve, Vector3(0, 0.85, 0.34), Vector3(0.31, 0.42, 0.31), "baf655")
	for d in [-1, 1]:
		var foot := joint("web%d" % d, Vector3(d * 0.22, -0.38, 0), 0)
		b.orb(foot, Vector3(0, -0.34, 0.08), Vector3(0.31, 0.51, 0.43), "40846d")
