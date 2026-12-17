extends Node3D
var wards: Node3D
var ice: Node3D
var spores: Node3D
var elapsed := 0.0


func build(board) -> void:
	wards = Node3D.new()
	ice = Node3D.new()
	spores = Node3D.new()
	for layer in [wards, ice, spores]:
		add_child(layer)
		layer.hide()
	for i in 6:
		var axis := Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6))
		var crystal := CylinderMesh.new()
		crystal.radial_segments = 5
		crystal.top_radius = 0
		var spike: Node3D = board.shape(
			ice, crystal, axis * 0.72 + Vector3.UP * 0.3, Vector3(0.14, 0.36, 0.14), "9aeafd"
		)
		spike.rotation.z = -axis.x * 0.33
		var gem: Node3D = board.cube(wards, axis * 0.86, Vector3(0.16, 0.16, 0.16), "62ceff")
		gem.rotation.z = PI / 4
		board.orb(spores, axis * 0.61, Vector3.ONE * 0.15, "aeeb51")


func sync(board, u: Dictionary) -> void:
	if not (u.ice or u.shield or u.poison):
		hide()
		return
	if not wards:
		build(board)
	show()
	wards.visible = u.shield
	ice.visible = u.ice
	spores.visible = u.poison > 0


func _process(delta: float) -> void:
	if not visible or not wards:
		return
	elapsed += delta
	wards.rotation.y = elapsed * 1.7
	wards.position.y = 0.8 + sin(elapsed * 4) * 0.25
	ice.scale.y = 1 + sin(elapsed * 9) * 0.07
	if spores.visible:
		for i in 6:
			var t := fmod(elapsed * 0.7 + i * 0.37, 1.0)
			var dot := spores.get_child(i) as Node3D
			dot.position.y = 0.25 + 1.6 * t
			dot.scale = Vector3.ONE * (0.01 + sin(t * PI) * 0.18)
