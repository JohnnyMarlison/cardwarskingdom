extends SceneTree
## A separate process ensures this test cannot reseed a live game.


func _initialize() -> void:
	seed(84521)
	var expected := randi()
	seed(84521)
	if not preload("res://world_visual_check.gd").run() or randi() != expected:
		push_error("World visuals changed the gameplay RNG or violated visibility invariants")
		quit(1)
		return
	print("WORLD_VISUAL_OK")
	quit()
