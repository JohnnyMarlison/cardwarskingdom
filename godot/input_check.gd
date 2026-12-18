# gdlint: disable=max-returns
extends RefCounted
const Atlas = preload("res://atlas.gd")


## Feed normal viewport input, not direct state changes. Run in an isolated profile.
func gesture(
	scene, pos: Vector2, target: Vector2 = Vector2.ZERO, button := MOUSE_BUTTON_LEFT
) -> void:
	var viewport: Viewport = scene.get_viewport()
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		if not pressed and button == MOUSE_BUTTON_MIDDLE and target != Vector2.ZERO:
			var motion := InputEventMouseMotion.new()
			motion.position = target
			viewport.push_input(motion, true)
			await scene.get_tree().process_frame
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
	print("Canvas ", scene.get_viewport().get_visible_rect(), " HUD ", scene.panel.offset)
	await snapshot(scene, "menu")
	scene.hub.trip.start(2)
	scene.hub.trip.state.day = 21
	scene.hub._expedition()
	await scene.get_tree().process_frame
	await gesture(scene, scene.panel.offset + Vector2(310, 190))
	if scene.hub.realm != 1 or scene.hub.trip.state.day != 21:
		return false
	await gesture(scene, scene.panel.offset + Vector2(125, 190))
	await gesture(scene, scene.panel.offset + Vector2(508, 390))
	await snapshot(scene, "setup")
	await gesture(scene, scene.panel.offset + Vector2(1025, 580))
	if scene.hub.trip.state.hero != 1 or scene.hub.trip.state.gold != 1400:
		return false
	await scene.get_tree().process_frame
	await gesture(scene, scene.panel.offset + Vector2(278, 362), Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	var inspected := false
	for node in scene.hub.screen.get_children():
		if node.get_script() == Atlas:
			inspected = (
				node.inspect.visible
				and node.inspect.text.contains("Замок")
				and node.report(node.trip.GATE[0]).contains("4–5")
			)
	if not inspected:
		return false
	await snapshot(scene, "atlas")
	var trip = scene.hub.trip
	var gate: int = trip.GATE[0]
	trip.reveal(gate)
	scene.hub._world()
	await scene.get_tree().process_frame
	for node in scene.hub.screen.get_children():
		if node.get_script() == Atlas:
			node.center_on(gate)
			if not node.world.sentries.has(gate) or not node.report(gate).contains("Дозорный"):
				return false
	await snapshot(scene, "pass")
	await gesture(scene, scene.panel.offset + Vector2(1025, 392))
	await snapshot(scene, "orchard")
	await gesture(scene, scene.panel.offset + Vector2(1050, 220))
	await snapshot(scene, "council")
	await gesture(scene, scene.panel.offset + Vector2(214, 282))
	if scene.hub.trip.state.levels[0] != 1:
		return false
	await gesture(scene, scene.panel.offset + Vector2(980, 345))
	if scene.hub.trip.state.wood != 2 or scene.hub.trip.state.gold != 1100:
		return false
	await gesture(scene, scene.panel.offset + Vector2(1030, 267))
	await snapshot(scene, "barracks")
	await gesture(scene, scene.panel.offset + Vector2(635, 485))
	if trip.state.army.size() != 3:
		return false
	await gesture(scene, scene.panel.offset + Vector2(562, 606))
	if trip.state.army.size() != 2:
		return false
	if "--capture" in OS.get_cmdline_user_args():
		for realm in 4:
			trip.start(realm)
			trip.state.levels[realm] = 3
			trip.state.districts = {realm: 3}
			scene.hub._town(realm)
			await snapshot(scene, "town%d" % realm)
	for n in 20:
		scene.hub._catalog(n)
		await scene.get_tree().process_frame
		await snapshot(scene, "book%d" % n)
	scene.hub.home()
	await scene.get_tree().process_frame
	await gesture(scene, scene.panel.offset + Vector2(777, 580))
	await snapshot(scene, "gallery")
	for i in 5:
		await gesture(scene, scene.panel.offset + Vector2(1055, 461))
	await gesture(scene, scene.panel.offset + Vector2(1000, 530))
	if not scene.showcase or scene.game.units(0).size() != 4:
		return false
	await snapshot(scene, "showcase")
	for biome in [1, 2, 3]:
		scene.border.grow(scene, biome)
		await snapshot(scene, "realm%d" % biome)
	scene.border.grow(scene, 0)
	await gesture(scene, scene.panel.offset + Vector2(60, 100))
	if not scene.hub.visible:
		return false
	await snapshot(scene, "preview")
	await gesture(scene, scene.panel.offset + Vector2(650, 605))
	if scene.hub.visible:
		return false
	await gesture(scene, scene.panel.offset + Vector2(89, 542))
	if not scene.hub.visible:
		return false
	await snapshot(scene, "flop")
	await gesture(scene, scene.panel.offset + Vector2(630, 624))
	if scene.hub.visible:
		return false
	var from_px: Vector2 = scene.camera.unproject_position(scene.point(0, 0) + Vector3.UP * 0.3)
	var to_px: Vector2 = scene.camera.unproject_position(scene.point(0, 1) + Vector3.UP * 0.3)
	await gesture(scene, scene.panel.offset + Vector2(640, 601), to_px)
	if scene.game.sides[0].row[0].land != -1:
		return false
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = scene.panel.offset + Vector2(640, 601)
	press.pressed = true
	scene.get_viewport().push_input(press, true)
	var move := InputEventMouseMotion.new()
	move.position = from_px
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	scene.get_viewport().push_input(move, true)
	for tick in 3:
		await scene.get_tree().process_frame
	if not scene.guide.ghost or scene.guide.cost != 1:
		return false
	await snapshot(scene, "drag")
	press.position = from_px
	press.pressed = false
	scene.get_viewport().push_input(press, true)
	await scene.get_tree().process_frame
	if scene.game.sides[0].row[0].land != 0:
		return false
	var moved := from_px + Vector2(290, 0)
	await gesture(scene, from_px, moved, MOUSE_BUTTON_MIDDLE)
	if scene.hub.visible or absf(scene.angle) < 1:
		return false
	await snapshot(scene, "orbit")
	await gesture(scene, moved, from_px, MOUSE_BUTTON_MIDDLE)
	for lane in [2, 1, 3, 0]:
		var position: Vector2 = scene.camera.unproject_position(
			scene.point(lane, 0) + Vector3.UP * 0.3
		)
		await gesture(scene, position, Vector2.ZERO, MOUSE_BUTTON_MIDDLE)
		if not scene.hub.visible:
			return false
		if lane != 0:
			await snapshot(scene, "rig%d" % lane)
			await gesture(scene, scene.panel.offset + Vector2(712, 611))
	await snapshot(scene, "equipped")
	await gesture(scene, scene.panel.offset + Vector2(712, 611))
	if scene.hub.visible:
		return false
	await gesture(scene, from_px)
	await snapshot(scene, "target")
	await gesture(scene, scene.camera.unproject_position(scene.point(2, 1) + Vector3.UP * 0.3))
	if scene.game.impact != 2 or scene.game.sides[0].energy != 4:
		return false
	var next_px: Vector2 = scene.camera.unproject_position(scene.point(1, 0) + Vector3.UP * 0.3)
	await gesture(scene, next_px, to_px)
	if scene.game.impact != 0 or scene.game.sides[0].energy != 3:
		return false
	if scene.game.sides[0].row[0].tired:
		return false
	scene.leave()
	if not scene.model.p.is_empty():
		return false
	await scene.get_tree().process_frame
	await gesture(scene, scene.panel.offset + Vector2(196, 358))
	if scene.hub.visible or not scene.practice:
		return false
	var ally: Vector2 = scene.camera.unproject_position(scene.point(0, 0) + Vector3.UP * 0.3)
	await gesture(scene, scene.panel.offset + Vector2(60, 100), ally)
	ally = scene.camera.unproject_position(scene.point(0, 0) + Vector3.UP * 0.3)
	var enemy: Vector2 = scene.camera.unproject_position(scene.point(2, 1) + Vector3.UP * 0.3)
	var second: Vector2 = scene.camera.unproject_position(scene.point(1, 0) + Vector3.UP * 0.3)
	await snapshot(scene, "duel")
	await gesture(scene, scene.panel.offset + Vector2(1190, 640))
	await gesture(scene, ally, enemy)
	await gesture(scene, scene.panel.offset + Vector2(694, 607), ally)
	scene.select_mode("flip")
	await gesture(scene, ally)
	await gesture(scene, second)
	# в jck-уроке нет шага flip (GDD: существа не двигаются) — ждём размер LESSON
	if not scene.hub.visible or scene.lesson != scene.LESSON.size():
		return false
	await gesture(scene, scene.panel.offset + Vector2(191, 302))
	await gesture(scene, scene.panel.offset + Vector2(192, 461))
	await snapshot(scene, "campaign")
	await gesture(scene, scene.panel.offset + Vector2(1225, 315))
	await gesture(scene, scene.panel.offset + Vector2(48, 315))
	await gesture(scene, scene.panel.offset + Vector2(217, 476))
	await snapshot(scene, "versus")
	await gesture(scene, scene.panel.offset + Vector2(957, 610))
	if scene.hub.visible or scene.practice or scene.game.chapter != 0:
		return false
	# Exercise the real settlement route on an isolated in-memory profile.
	scene.game.winner = 0
	scene.game.turn = 7
	scene.refresh()
	scene.refresh()
	if scene.model.p.wins != 1 or scene.model.p.stage != 1:
		return false
	await snapshot(scene, "reward")
	await gesture(scene, scene.panel.offset + Vector2(230, 526))
	await gesture(scene, scene.panel.offset + Vector2(190, 599))
	await snapshot(scene, "collection")
	await gesture(scene, scene.panel.offset + Vector2(145, 621))
	await snapshot(scene, "team")
	await gesture(scene, scene.panel.offset + Vector2(134, 575))
	await gesture(scene, scene.panel.offset + Vector2(445, 184))
	await snapshot(scene, "inspect")
	return scene.hub.visible and scene.hub.draft == scene.model.p.deck and scene.model.p.xp == 50
