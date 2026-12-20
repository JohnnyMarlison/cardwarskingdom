extends SceneTree
const Ronin = preload("res://production/corn_final_pair/ronin.gd")
const Giant = preload("res://production/corn_final_pair/giant.gd")


func _initialize() -> void:
	call_deferred("check")


func check() -> void:
	var r = Ronin.new()
	var g = Giant.new()
	root.add_child(r)
	root.add_child(g)
	r.set_process(false)
	g.set_process(false)
	if r.left_arm == r.right_arm or r.left_arm.get_parent() != r.torso:
		fail("independent arms")
		return
	r.pose("double", 0.25)
	var left: float = r.left_arm.trail
	var right: float = r.right_arm.trail
	if left <= 0.0 or right != 0.0:
		fail("double strike temporal offset")
		return
	r.pose("double", 0.48)
	if r.right_arm.trail <= 0.0:
		fail("second strike")
		return
	g.pose("idle", 0.04)
	if g.left_head == g.right_head or g.left_head.blink == g.right_head.blink:
		fail("separate head blinking")
		return
	g.pose("heavy", 0.75)
	if g.impact < 0.9 or g.weight <= 0.0:
		fail("impact animation")
		return
	print("FINAL_PAIR_CHECK_OK")
	quit(0)


func fail(reason: String) -> void:
	printerr("FINAL_PAIR_CHECK_FAIL ", reason)
	quit(1)
