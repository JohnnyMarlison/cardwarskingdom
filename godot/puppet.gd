extends Skeleton3D
## Two rigid articulated limbs; decorations are local to the figure.
var elapsed := 0.0
var speed := 2.0
var swing := 0.0


func assemble(board, body: Node3D, unit: Dictionary, hue: String) -> void:
	var index := int(str(unit.get("key", "N01")).right(1))
	speed = 1.4 + index * 0.32
	elapsed = float(unit.uid) * 0.5
	body.scale = Vector3(0.89 + index * 0.024, 0.84 + index * 0.045, 1)
	for i in 2:
		var d := i * 2 - 1
		var joint := add_bone("wing%d" % i)
		var origin := Vector3(d * 0.54, 0.85, 0.08)
		set_bone_rest(joint, Transform3D(Basis.IDENTITY, origin))
		set_bone_pose_position(joint, origin)
		var arm := BoneAttachment3D.new()
		add_child(arm)
		arm.bone_idx = joint
		board.orb(arm, Vector3(d * 0.12, -0.13, 0.04), Vector3(0.33, 0.45, 0.36), hue)
		match unit.suit:
			"C":
				var leaf: Node3D = board.orb(
					body, Vector3(d * 0.18, 1.49, 0), Vector3(0.2, 0.59, 0.22), "88ba57"
				)
				leaf.rotation.z = -0.71 * d
			"S":
				board.orb(body, Vector3(d * 0.45, 1.28, 0.23), Vector3.ONE * 0.39, "fff1cb")
				board.orb(body, Vector3(d * 0.45, 1.31, 0.39), Vector3.ONE * 0.16, "e84e81")
			"I":
				var ice := CylinderMesh.new()
				ice.radial_segments = 5
				ice.top_radius = 0.0
				board.shape(
					arm, ice, Vector3(d * 0.17, 0.22, 0), Vector3(0.38, 0.5, 0.35), "c7fbff"
				)
			"B":
				board.orb(body, Vector3(d * 0.3, 1.41, 0.16), Vector3.ONE * 0.44, "367655")
				board.orb(body, Vector3(d * 0.32, 1.5, 0.27), Vector3.ONE * 0.18, "bef461")
			"N":
				board.cube(arm, Vector3(d * 0.1, 0, 0.08), Vector3(0.44, 0.13, 0.44), "ffb74c")
	for j in index:
		var a := (float(j) - (index - 1) * 0.5) * 0.39
		var jewel: Node3D = board.cube(
			body, Vector3(sin(a) * 0.47, 1.29, cos(a) * 0.46), Vector3.ONE * 0.11, "fff3bf"
		)
		jewel.rotation.z = PI * 0.25


func _process(delta: float) -> void:
	elapsed += delta * speed
	swing = maxf(0, swing - delta * 3.4)
	for i in get_bone_count():
		var a := (2 * i - 1) * (0.32 * sin(elapsed) + swing * 1.8)
		set_bone_pose_rotation(i, Quaternion(Vector3.BACK, a))
