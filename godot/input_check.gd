extends RefCounted


## Feed normal viewport input, not direct state changes. Run in an isolated profile.
func gesture(scene, pos: Vector2, target: Vector2 = Vector2.ZERO) -> void:
	var viewport: Viewport = scene.get_viewport()
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos if pressed or target == Vector2.ZERO else target
		ev.global_position = ev.position
		viewport.push_input(ev, true)
		await scene.get_tree().process_frame
	await scene.get_tree().process_frame


func snapshot(scene, title: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	for i in 6:
		await scene.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = scene.get_viewport().get_texture().get_image()
	if img.save_png("res://" + title + ".png") != OK:
		push_error("Could not capture " + title)


func run(scene) -> bool:
	await scene.get_tree().process_frame
	await snapshot(scene, "menu")
	await gesture(scene, Vector2(196, 358))
	if scene.hub.visible or not scene.practice:
		return false
	var ally: Vector2 = scene.camera.unproject_position(scene.point(0, 0) + Vector3.UP * 0.3)
	var enemy: Vector2 = scene.camera.unproject_position(scene.point(0, 1) + Vector3.UP * 0.3)
	var second: Vector2 = scene.camera.unproject_position(scene.point(1, 0) + Vector3.UP * 0.3)
	await gesture(scene, Vector2(164, 631), ally)
	await snapshot(scene, "duel")
	await gesture(scene, ally, enemy)
	await gesture(scene, Vector2(906, 631), ally)
	await gesture(scene, Vector2(1172, 300))
	await gesture(scene, Vector2(91, 247))
	await gesture(scene, ally)
	await gesture(scene, second)
	if not scene.hub.visible or scene.lesson != 5:
		return false
	await gesture(scene, Vector2(191, 302))
	await gesture(scene, Vector2(192, 461))
	await snapshot(scene, "campaign")
	await gesture(scene, Vector2(147, 525))
	return not scene.hub.visible and not scene.practice and scene.game.chapter == 0
