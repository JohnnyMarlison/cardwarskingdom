# gdlint: disable=max-returns
extends SceneTree
## Isolated rig invariants, no game state and no player save.
const Scene = preload("res://production/archer_dan/viewer.tscn")


func _initialize() -> void:
	call_deferred("_check")


func _check() -> void:
	var viewer = Scene.instantiate()
	root.add_child(viewer)
	await process_frame
	var rig = viewer.puppet
	rig.running = false
	if rig.bones.size() != 12 or rig.string_line == null:
		_fail("parts")
		return
	for part in rig.PARTS:
		if rig.bones[part].get_child(0).texture == null:
			_fail("texture " + part)
			return
	rig.set_pose("attack", 0.0)
	var start_nock: Vector2 = rig.string_line.points[1]
	rig.set_pose("attack", 0.6)
	var drawn: Vector2 = rig.string_line.points[1]
	if drawn.x >= start_nock.x - 100:
		_fail("draw")
		return
	var held_arrow: float = rig.bones.arrow.position.x
	rig.set_pose("attack", 0.68)
	if rig.string_line.points[1].x < 570 or rig.bones.arrow.position.x <= held_arrow:
		_fail("release")
		return
	var launched: float = rig.bones.arrow.position.x
	rig.set_pose("attack", 0.9)
	if rig.bones.arrow.position.x <= launched:
		_fail("arrow flight")
		return
	rig.set_pose("attack", 0.8)
	if rig.bones.arrow.position.x <= rig.bones.hand.position.x:
		_fail("arrow still at hand")
		return
	var releases := [0]
	rig.projectile_released.connect(func(_position, _direction): releases[0] += 1)
	rig.play_animation("attack")
	rig._process(0.7)
	rig._process(0.05)
	if releases[0] != 1:
		_fail("release signal")
		return
	rig.set_pose("hurt", 0.5)
	if absf(rig.rig_root.rotation) < 0.1:
		_fail("hurt")
		return
	rig.set_pose("walk", 0.25)
	if absf(rig.bones.leg_front.rotation) < 0.1:
		_fail("walk")
		return
	viewer.queue_free()
	print("DAN_RIG_OK")
	quit(0)


func _fail(message: String) -> void:
	push_error("DAN_RIG_FAIL: " + message)
	quit(1)
