extends SceneTree
## A separate process ensures this test cannot reseed a live game.


func _initialize() -> void:
	seed(84521)
	var expected := randi()
	seed(84521)
	var valid: bool = preload("res://world_visual_check.gd").run()
	var actual := randi()
	print("WORLD_VISUAL_DIAG valid=%s rng=%s expected=%s" % [valid, actual, expected])
	if not valid or actual != expected:
		push_error("World visuals changed the gameplay RNG or violated visibility invariants")
		quit(1)
		return
	print("WORLD_VISUAL_OK")
	quit()
