extends Skeleton3D
## Rigid skin segments. Model space +Z is forward. All forces are presentation only.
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
var lean := 0.0
var velocity := 0.0
var heading := 0.0
var blink := 0.0
var eyes: Array[Node3D] = []
var height: float
var key: String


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
	var chest := joint("spine", Vector3.UP * height)
	var head := joint("neck", Vector3(0, 0.07, z * 0.36), 0)
	var tail := joint("tail", Vector3(0, 0, -z * 0.41), 0)
	var accent: String = {"C": "609f43", "S": "fff0d7", "B": "285951", "I": "bcf4ff", "N": "fbc574"}[
		u.suit
	]
	if gait == "heavy":
		b.cube(chest, Vector3.ZERO, Vector3(w, h, z) * 0.84, hue)
	b.orb(chest, Vector3.ZERO, Vector3(w, h, z), hue)
	b.orb(head, Vector3.ZERO, Vector3(w * 0.85, h * 0.64, 0.48), INK)
	for d in [-1, 1]:
		var eye: Node3D = b.orb(
			head, Vector3(d * 0.17, 0.04, 0.23), Vector3(0.09, 0.16, 0.07), MILK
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


func _details(b, chest, head, tail, w: float, h: float, z: float, accent: String) -> void:
	var top := Vector3.UP * h * 0.47
	if key in ["C04", "C05", "B05", "I05"]:
		var hat := CylinderMesh.new()
		hat.top_radius = 0.32 if key == "C04" else 0.0
		var cloth: String = {"C04": "c07839", "C05": "855138", "B05": "944475", "I05": "494791"}[key]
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


func _physics_process(dt: float) -> void:
	if frozen:
		return
	phase += dt * (2.8 if not tired else 1.7) / sqrt(mass)
	swing = maxf(0, swing - dt * 2.3)
	blink -= dt
	if blink < 0:
		blink = 2.8 + 0.8 * sin(phase)
	for eye in eyes:
		eye.scale.y = 0.025 if blink < 0.1 else 0.16
	# Damped angular spring: recoil and secondary motion, never moves the lane root.
	velocity += dt * ((swing * 0.36 - lean) * 128.0 / mass - velocity * 13.0 / sqrt(mass))
	lean += velocity * dt
	rotation.y = lerp_angle(rotation.y, heading, 1.0 - exp(-dt * 18))
	heading *= exp(-dt * 4.0)
	var lift := sin(phase) * (0.13 if gait == "float" else 0.03)
	set_bone_pose_position(0, Vector3.UP * (height + lift + 0.09 * swing))
	set_bone_pose_rotation(0, Quaternion(Vector3.RIGHT, lean + 0.034 * sin(phase)))
	set_bone_pose_rotation(1, Quaternion(Vector3.UP, sin(phase * 0.65) * 0.14))
	set_bone_pose_rotation(2, Quaternion(Vector3.UP, 0.24 * sin(phase * 1.6) - lean))
	for i in 2:
		var flap := sin(phase * 3.5) * 0.64 if key == "I04" else sin(phase) * 0.13 + swing * 0.9
		set_bone_pose_rotation(3 + i, Quaternion(Vector3.BACK, (1 - 2 * i) * flap))
	for i in range(5, get_bone_count()):
		var step := sin(swing * TAU * 2) * 0.92 if i in [5, 8] else -sin(swing * TAU * 2) * 0.92
		set_bone_pose_rotation(i, Quaternion(Vector3.RIGHT, step))
