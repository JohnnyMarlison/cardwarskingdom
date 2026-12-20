extends SceneTree
const Knight = preload("res://production/corn_quadrupeds/knight.gd")
const Centaur = preload("res://production/corn_quadrupeds/cornataur.gd")


func _initialize() -> void:
	call_deferred("check")


func check() -> void:
	var knight = Knight.new()
	var centaur = Centaur.new()
	root.add_child(knight)
	root.add_child(centaur)
	knight.set_process(false)
	centaur.set_process(false)
	if knight.rider_root.get_parent() != knight.saddle_anchor:
		fail("rider must be parented to saddle")
		return
	if centaur.has_node("RiderRoot") or not centaur.has_node("IntegratedTorsoRoot"):
		fail("centaur anatomy")
		return
	for creature in [knight, centaur]:
		creature.play("walk")
		creature.pose(0.10)
		var a: Vector2 = creature.feet[0]
		creature.pose(0.20)
		var b: Vector2 = creature.feet[0]
		var world_step: float = creature.STRIDE / (creature.PERIOD * 0.7) * 0.1
		if absf(a.y) > 0.001 or absf(b.y) > 0.001 or absf(a.x - (b.x + world_step)) > 0.01:
			fail("stance contact")
			return
		creature.pose(creature.PERIOD * 0.85)
		if creature.feet[0].y >= -1.0 or creature.feet.size() != 4:
			fail("swing or leg count")
			return
	var old: Vector2 = knight.saddle_anchor.position
	knight.pose(0.33)
	if knight.saddle_anchor.position != Vector2(-26, -188) + knight.body_offset:
		fail("saddle position")
		return
	if old == knight.saddle_anchor.position:
		fail("saddle follows motion")
		return
	print("QUADRUPED_CHECK_OK")
	quit(0)


func fail(reason: String) -> void:
	printerr("QUADRUPED_CHECK_FAIL ", reason)
	quit(1)
