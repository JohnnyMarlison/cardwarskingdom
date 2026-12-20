# gdlint: disable=max-returns,max-file-lines
extends RefCounted
const Atlas = preload("res://atlas.gd")
const Rank = preload("res://rank.gd")
const Lot = preload("res://lot.gd")
const TownPanelCheck = preload("res://town_panel_check.gd")
const ConstructionCheck = preload("res://town_construction_check.gd")
const RecruitCheck = preload("res://town_recruit_check.gd")
const ServiceCheck = preload("res://town_service_check.gd")

var fail_tag := ""
var scene_ref: Variant
var gesture_serial := 0
var gesture_context := "unassigned"


func ui_rect(node: Control) -> Rect2:
	if not is_instance_valid(node):
		push_error("VISUAL_LAYOUT_ASSERT expected=valid_control actual=invalid")
		return Rect2()
	if not node.is_inside_tree():
		var parent := node.get_parent()
		var parent_path := str(parent.get_path()) if parent != null else "<none>"
		var format := (
			"VISUAL_LAYOUT_ASSERT expected=is_inside_tree:true actual:false path=%s class=%s "
			+ "parent=%s visible=%s position=%s size=%s"
		)
		var diagnostic := format % [
			node.get_path(), node.get_class(), parent_path, node.visible, node.position, node.size
		]
		push_error(diagnostic)
		return Rect2(node.position, node.size)
	return node.get_global_rect()


func fail(tag: String, actual: Variant = null, expected: Variant = null) -> bool:
	fail_tag = tag
	var viewport_size := Vector2.ZERO
	var hub_visible := false
	var panel_visible := false
	var chapter := -999
	var lesson := -999
	var hint_text := ""
	if is_instance_valid(scene_ref):
		viewport_size = scene_ref.get_viewport().get_visible_rect().size
		hub_visible = scene_ref.hub.visible
		panel_visible = scene_ref.panel.visible
		chapter = scene_ref.game.chapter if scene_ref.game != null else -999
		lesson = scene_ref.lesson
		hint_text = scene_ref.hint.text if scene_ref.hint != null else ""
	var context := {
		"tag": tag,
		"actual": actual,
		"expected": expected,
		"viewport": viewport_size,
		"hub_visible": hub_visible,
		"panel_visible": panel_visible,
		"chapter": chapter,
		"lesson": lesson,
		"hint": hint_text
	}
	var details := JSON.stringify(context)
	print("ALPHA_ASSERT_FAIL " + details)
	if is_instance_valid(scene_ref):
		var viewport: Viewport = scene_ref.get_viewport()
		var image: Image = viewport.get_texture().get_image()
		var screenshot_path := "res://visual_failure.png"
		var screenshot_error: int = image.save_png(screenshot_path)
		context["screenshot"] = screenshot_path
		context["screenshot_error"] = screenshot_error
		var report := FileAccess.open("res://visual_failure.json", FileAccess.WRITE)
		if report != null:
			report.store_string(JSON.stringify(context, "  "))
			report.close()
		print("ALPHA_FAILURE_SCREENSHOT path=%s error=%d" % [screenshot_path, screenshot_error])
	return false


## Feed normal viewport input, not direct state changes. Run in an isolated profile.
func gesture(
	scene, pos: Vector2, target: Vector2 = Vector2.ZERO, button := MOUSE_BUTTON_LEFT
) -> void:
	gesture_serial += 1
	var viewport: Viewport = scene.get_viewport()
	if "--capture" in OS.get_cmdline_user_args():
		var stack: Array = get_stack()
		var caller: Dictionary = stack[1] if stack.size() > 1 else {}
		var marker := (
			"VISUAL_GESTURE_BEGIN id=%d context=%s position=%s target=%s button=%d caller=%s:%s"
		)
		print(
			marker
			% [
				gesture_serial,
				gesture_context,
				pos,
				target,
				button,
				caller.get("function", "?"),
				caller.get("line", -1),
			]
		)
		if gesture_serial == 51:
			var frame_names: Array[String] = []
			for frame in stack:
				frame_names.append(
					"%s:%s:%s" % [frame.get("source", "?"), frame.get("function", "?"), frame.get("line", -1)]
				)
			print("VISUAL_GESTURE_CALL_STACK " + JSON.stringify(frame_names))
			print(
				"VISUAL_DIAG_STAGE state hub=%s panel=%s chapter=%s lesson=%s"
				% [scene.hub.visible, scene.panel.visible, scene.game.chapter, scene.lesson]
			)
			print("VISUAL_DIAG_STAGE control-enumeration-begin")
			var controls: Array = scene.get_tree().root.find_children("*", "Control", true, false)
			print("VISUAL_DIAG_STAGE control-enumeration-end count=%d" % controls.size())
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
		if gesture_serial == 51 and "--capture" in OS.get_cmdline_user_args():
			print("VISUAL_DIAG_STAGE input-push-begin pressed=%s" % pressed)
		viewport.push_input(ev, true)
		if gesture_serial == 51 and "--capture" in OS.get_cmdline_user_args():
			print("VISUAL_DIAG_STAGE input-push-end pressed=%s" % pressed)
		await scene.get_tree().process_frame
		if gesture_serial == 51 and "--capture" in OS.get_cmdline_user_args():
			print("VISUAL_DIAG_STAGE input-frame-end pressed=%s" % pressed)
	if gesture_serial == 51 and "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE settle-frame-begin")
	await scene.get_tree().process_frame
	if gesture_serial == 51 and "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE settle-frame-end")
	if "--capture" in OS.get_cmdline_user_args():
		if gesture_serial == 51:
			print("VISUAL_DIAG_STAGE gesture-end context=%s" % gesture_context)
		print("VISUAL_GESTURE_END id=%d" % gesture_serial)


func snapshot(scene, title: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	for i in 6:
		await scene.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = scene.get_viewport().get_texture().get_image()
	if img.save_png("res://" + title + ".png") != OK:
		push_error("Could not capture " + title)


## Чат 19.12: настоящий перетаскивание мышью (press → motion → release) —
## Godot начинает drag&drop Control по motion при зажатой кнопке.
func drag(scene, frm: Vector2, to: Vector2) -> void:
	var viewport: Viewport = scene.get_viewport()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = frm
	press.global_position = frm
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-press-push-begin")
	viewport.push_input(press, true)
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-press-push-end")
	await scene.get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-press-frame-end")
	var prev33: Vector2 = frm
	for i in 5:
		var motion := InputEventMouseMotion.new()
		motion.position = frm.lerp(to, float(i + 1) / 5.0)
		motion.global_position = motion.position
		motion.relative = motion.position - prev33
		prev33 = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		if "--capture" in OS.get_cmdline_user_args():
			print("VISUAL_DIAG_STAGE T33 drag-motion-%d-push-begin" % i)
		viewport.push_input(motion, true)
		if "--capture" in OS.get_cmdline_user_args():
			print("VISUAL_DIAG_STAGE T33 drag-motion-%d-push-end" % i)
		await scene.get_tree().process_frame
		if "--capture" in OS.get_cmdline_user_args():
			print("VISUAL_DIAG_STAGE T33 drag-motion-%d-frame-end" % i)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = to
	release.global_position = to
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-release-push-begin")
	viewport.push_input(release, true)
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-release-push-end")
	await scene.get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-release-frame-end")
	await scene.get_tree().process_frame


## Кнопка экрана хаба по точному тексту (или префиксу, prefix = true).
func find_button(scene, text: String, prefix := false) -> Button:
	for node in scene.hub.screen.get_children():
		if node is Button and node.visible and String(node.text) == text:
			return node
		if prefix and node is Button and node.visible and String(node.text).begins_with(text):
			return node
	return null


## Заголовок/подпись экрана — заголовки окон это Label, а не Button.
func find_label(scene, text: String) -> Label:
	for node in scene.hub.screen.get_children():
		if node is Label and node.visible and String(node.text) == text:
			return node
	return null


func centroid(poly: PackedVector2Array) -> Vector2:
	var acc := Vector2.ZERO
	for p in poly:
		acc += p
	return acc / float(poly.size())


func run(scene) -> bool:
	gesture_context = "T01-T25 setup/tutorial"
	scene_ref = scene
	await scene.get_tree().process_frame
	if not preload("res://world_visual_check.gd").run():
		return fail("world-visual-invariants")
	print("Canvas ", scene.get_viewport().get_visible_rect(), " HUD ", scene.panel.offset)
	await snapshot(scene, "menu")
	scene.hub.trip.start(2)
	scene.hub.trip.state.skills = []  # checks: без стартовых навыков
	scene.hub.trip.state.day = 21
	scene.hub._expedition()
	await scene.get_tree().process_frame
	# The setup uses containers, so address controls rather than fixed coordinates.
	for repetition in 20:
		scene.hub._expedition()
		await scene.get_tree().process_frame
	var setup = scene.hub.screen.get_node("NewGameSetup")
	# All options wrap without changing the existing journey or losing state.
	for row in setup.rows:
		for selector in row.selectors:
			var before: int = selector.value
			for index in selector.entries.size():
				selector._step(1)
			if selector.value != before or scene.hub.trip.state.day != 21:
				return fail("T01-selector-cycle")
	setup.rows[1].selectors[0]._pick(scene.hub.realm)
	if not setup.start_button.disabled:
		return fail("T01-invalid-faction")
	setup.rows[1].selectors[0]._pick(-1)
	var city = setup.rows[0].selectors[0]
	await gesture(scene, scene.panel.offset + ui_rect(city.next).get_center())
	if scene.hub.realm != 1 or scene.hub.trip.state.day != 21:
		return fail("T01")
	await gesture(scene, scene.panel.offset + ui_rect(city.previous).get_center())
	var hero = setup.rows[0].selectors[1]
	await gesture(scene, scene.panel.offset + ui_rect(hero.next).get_center())
	setup._show_page(true)
	if scene.hub.leader != 1 or scene.hub.trip.state.day != 21:
		return fail("T01-map-state")
	setup._show_page(false)
	await snapshot(scene, "setup")
	await gesture(scene, scene.panel.offset + ui_rect(setup.start_button).get_center())
	if not is_instance_valid(setup.modal) or scene.hub.trip.state.day != 21:
		return fail("T01-confirm")
	setup._cancel()
	if scene.hub.trip.state.day != 21 or scene.hub.leader != 1:
		return fail("T01-cancel")
	setup._request_start()
	setup._launch()
	if scene.hub.trip.state.hero != 1 or scene.hub.trip.state.gold != 10500:
		return fail("T02")
	await scene.get_tree().process_frame
	var map03 = scene.hub.screen.get_node("AdventureMap")
	for hidden_id in range(scene.hub.trip.W * scene.hub.trip.W):
		if hidden_id not in scene.hub.trip.state.seen:
			if map03.report(hidden_id) != "Не разведано":
				return fail("fog-inspection-leak")
			break
	var hero_cell := Vector2(scene.hub.trip.cell(scene.hub.trip.state.pos)) + Vector2.ONE * 0.5
	var inspect_pos: Vector2 = (
		scene.panel.offset
		+ ui_rect(map03).position
		+ map03.size * 0.5
		+ (hero_cell - map03.focus) * map03.scale_px
	)
	var inspect_down := InputEventMouseButton.new()
	inspect_down.button_index = MOUSE_BUTTON_RIGHT
	inspect_down.pressed = true
	inspect_down.position = inspect_pos
	inspect_down.global_position = inspect_pos
	scene.get_viewport().push_input(inspect_down, true)
	await scene.get_tree().process_frame
	if not map03.inspect.visible or not map03.inspect.text.contains("Замок"):
		return fail("T03-inspect")
	if not map03.tooltip_text.is_empty():
		return fail("duplicate-map-tooltip")
	await snapshot(scene, "map_inspect")
	var inspect_up := InputEventMouseButton.new()
	inspect_up.button_index = MOUSE_BUTTON_RIGHT
	inspect_up.position = inspect_pos
	inspect_up.global_position = inspect_pos
	scene.get_viewport().push_input(inspect_up, true)
	await scene.get_tree().process_frame
	if map03.inspect.visible or not map03.tooltip_text.is_empty():
		return fail("T03-dismiss")
	# Minimap clicks and drags move only the camera, not the active hero.
	var hud03 = scene.hub.screen.get_node("AdventureHUD")
	var mini03: Control = hud03.minimap
	var hero_pos03: int = scene.hub.trip.state.pos
	var before_focus03: Vector2 = map03.focus
	var mini_origin03: Vector2 = scene.panel.offset + ui_rect(mini03).position
	await gesture(scene, mini_origin03 + mini03.size * Vector2(0.8, 0.8))
	if map03.focus == before_focus03 or scene.hub.trip.state.pos != hero_pos03:
		return fail("T03-minimap")
	map03.center_on(hero_pos03)
	await snapshot(scene, "atlas")
	if "--town-only" in OS.get_cmdline_user_args():
		return await TownPanelCheck.new().run(scene, snapshot)
	if "--town-build-only" in OS.get_cmdline_user_args():
		return await ConstructionCheck.new().run(scene, snapshot)
	if "--town-service-only" in OS.get_cmdline_user_args():
		return await ServiceCheck.new().run(scene, snapshot)
	if "--town-recruit-only" in OS.get_cmdline_user_args():
		return await RecruitCheck.new().run(scene, snapshot)
	# Zoom keeps the world coordinate under the pointer when not clamped at a world edge.
	map03.focus = Vector2.ONE * 27.5
	map03.pan(Vector2.ZERO)
	var zoom_point: Vector2 = map03.size * Vector2(0.65, 0.45)
	var world_before: Vector2 = map03.focus + (zoom_point - map03.size * 0.5) / map03.scale_px
	var zoom := InputEventMouseButton.new()
	zoom.position = zoom_point
	zoom.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom.pressed = true
	map03._gui_input(zoom)
	var world_after: Vector2 = map03.focus + (zoom_point - map03.size * 0.5) / map03.scale_px
	if world_before.distance_to(world_after) > 0.001:
		return fail("camera-zoom-anchor")
	map03.hovered = hero_pos03
	map03._mouse_left()
	if map03.hovered != -1 or not map03.path.is_empty():
		return fail("map-exit-hover")
	map03.center_on(hero_pos03)
	hud03._menu()
	await scene.get_tree().process_frame
	if not hud03.menu.visible or map03.inspect.visible:
		return fail("menu-inspect")
	await snapshot(scene, "adventure_menu")
	hud03.menu.hide()
	await scene.get_tree().process_frame
	var trip = scene.hub.trip
	var gate: int = trip.GATE[0]
	trip.reveal(gate)
	scene.hub._world()
	await scene.get_tree().process_frame
	for node in scene.hub.screen.get_children():
		if node.get_script() == Atlas:
			node.center_on(gate)
			if not node.world.sentries.has(gate) or not node.report(gate).contains("Дозорный"):
				return fail("T04")
	await snapshot(scene, "pass")
	var town_button: Button = scene.hub.screen.get_node("AdventureHUD").find_child(
		"OpenTown", true, false
	)
	await gesture(scene, scene.panel.offset + ui_rect(town_button).get_center())
	await snapshot(scene, "orchard")
	await gesture(scene, scene.panel.offset + Vector2(1050, 220))
	await snapshot(scene, "council")
	# Раскладка совета 19.12: ряд0 = 5 жилищ (шаг 240), стартовые два уже
	# «Построено» → «Нанять», «Построить» у i=2: x=47+480+15..744, y=262..306.
	# Старый адрес (214, 282) попадает в «Нанять» стартового дома и открывает
	# вербовку — уровни не меняются, ассерт T05 падает.
	var dwelling05 = scene.hub.screen.find_child("Dwelling2", true, false)
	if dwelling05 == null:
		return fail("T05-tile")
	dwelling05.pressed.emit()
	await scene.get_tree().process_frame
	var confirm05 = scene.hub.get_node_or_null("BuildingConfirmationDialog")
	if confirm05 == null or confirm05.get_ok_button().disabled:
		return fail("T05-dialog")
	confirm05.confirmed.emit()
	await scene.get_tree().process_frame
	if scene.hub.trip.state.levels[0] != 1:
		return fail("T05")
	scene.hub._town(0)
	await scene.get_tree().process_frame
	# Рынок теперь отдельный экран: построить, купить и вернуться в город.
	for name06 in ["TownMarket", "MarketBuild", "MarketBuy0"]:
		var button06: Button = scene.hub.screen.get_node_or_null(name06)
		if button06 == null or button06.disabled:
			return fail("T06-" + name06)
		await gesture(scene, scene.panel.offset + ui_rect(button06).get_center())
	if not scene.hub.trip.market_built() or scene.hub.trip.state.gold != 9700:
		return fail("T06-market")
	if scene.hub.trip.state.wood != 1:
		return fail("T06-wood")
	var back06 := find_button(scene, "‹ Назад")
	await gesture(scene, scene.panel.offset + ui_rect(back06).get_center())
	await gesture(scene, scene.panel.offset + Vector2(1030, 267))
	await snapshot(scene, "barracks")
	# Чат батча: жилище открывает окно СВОЕГО существа — существо I уже в
	# отряде (старт), кнопка «В отряде» выключена. Найм через жилище III
	# (постройка T05): «Зал строительства» из палаты → «Нанять» i=2 в совете
	# → окно жилища III → «Нанять» (635,485).
	await gesture(scene, scene.panel.offset + Vector2(1042, 602))
	await gesture(scene, scene.panel.offset + Vector2(643, 284))
	var hire07 = scene.hub.screen.get_node_or_null("RecruitConfirm")
	if hire07 == null:
		return fail("T07-hire-button")
	await gesture(scene, scene.panel.offset + ui_rect(hire07).get_center())
	if trip.state.army.size() != 3:
		return fail("T07")
	await gesture(scene, scene.panel.offset + Vector2(562, 606))
	if trip.state.army.size() != 2:
		return fail("T08")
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
	# Чат батча-10: «Полевой альбом» и «Пробный бой» вырезаны из меню —
	# бестиарий и окно героя снимаем напрямую, showcase открываем вызовом.
	scene.hub._bestiary(0)
	await scene.get_tree().process_frame
	await snapshot(scene, "bestiary")
	scene.hub._hero()
	await scene.get_tree().process_frame
	await snapshot(scene, "hero")
	scene.hub.home()
	await scene.get_tree().process_frame
	scene.hub.begin(-1, false)
	await scene.get_tree().process_frame
	if not scene.showcase or scene.game.units(0).size() != 4:
		return fail("T09")
	await snapshot(scene, "showcase")
	for biome in [1, 2, 3]:
		scene.border.grow(scene, biome)
		await snapshot(scene, "realm%d" % biome)
	scene.border.grow(scene, 0)
	await gesture(scene, scene.panel.offset + Vector2(60, 100))
	if not scene.hub.visible:
		return fail("T10")
	await snapshot(scene, "preview")
	await gesture(scene, scene.panel.offset + Vector2(650, 605))
	if scene.hub.visible:
		return fail("T11")
	await gesture(scene, scene.panel.offset + Vector2(89, 542))
	if not scene.hub.visible:
		return fail("T12")
	await snapshot(scene, "flop")
	await gesture(scene, scene.panel.offset + Vector2(630, 624))
	if scene.hub.visible:
		return fail("T13")
	var from_px: Vector2 = scene.camera.unproject_position(scene.point(0, 0) + Vector3.UP * 0.3)
	var to_px: Vector2 = scene.camera.unproject_position(scene.point(0, 1) + Vector3.UP * 0.3)
	await gesture(scene, scene.panel.offset + Vector2(640, 601), to_px)
	if scene.game.sides[0].row[0].land != -1:
		return fail("T14")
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
		return fail("T15")
	await snapshot(scene, "drag")
	press.position = from_px
	press.pressed = false
	scene.get_viewport().push_input(press, true)
	await scene.get_tree().process_frame
	if scene.game.sides[0].row[0].land != 0:
		return fail("T16")
	var moved := from_px + Vector2(290, 0)
	await gesture(scene, from_px, moved, MOUSE_BUTTON_MIDDLE)
	if scene.hub.visible or absf(scene.angle) < 1:
		return fail("T17")
	await snapshot(scene, "orbit")
	await gesture(scene, moved, from_px, MOUSE_BUTTON_MIDDLE)
	for lane in [2, 1, 3, 0]:
		var position: Vector2 = scene.camera.unproject_position(
			scene.point(lane, 0) + Vector3.UP * 0.3
		)
		await gesture(scene, position, Vector2.ZERO, MOUSE_BUTTON_MIDDLE)
		if not scene.hub.visible:
			return fail("T18")
		if lane != 0:
			await snapshot(scene, "rig%d" % lane)
			await gesture(scene, scene.panel.offset + Vector2(712, 611))
	await snapshot(scene, "equipped")
	await gesture(scene, scene.panel.offset + Vector2(712, 611))
	if scene.hub.visible:
		return fail("T19")
	await gesture(scene, from_px)
	await snapshot(scene, "target")
	await gesture(scene, scene.camera.unproject_position(scene.point(2, 1) + Vector3.UP * 0.3))
	if scene.game.impact != 2 or scene.game.sides[0].energy != 4:
		return fail("T20")
	var next_px: Vector2 = scene.camera.unproject_position(scene.point(1, 0) + Vector3.UP * 0.3)
	await gesture(scene, next_px, to_px)
	if scene.game.impact != 0 or scene.game.sides[0].energy != 3:
		return fail("T21")
	if not scene.game.sides[0].row[0].tired:
		return fail("T22")
	scene.leave()
	if not scene.model.p.is_empty():
		return fail("T23")
	await scene.get_tree().process_frame
	await gesture(scene, scene.panel.offset + Vector2(196, 358))
	if scene.hub.visible or not scene.practice:
		return fail("T24")
	var ally: Vector2 = scene.camera.unproject_position(scene.point(0, 0) + Vector3.UP * 0.3)
	await gesture(scene, scene.panel.offset + Vector2(60, 100), ally)
	ally = scene.camera.unproject_position(scene.point(0, 0) + Vector3.UP * 0.3)
	var enemy: Vector2 = scene.camera.unproject_position(scene.point(2, 1) + Vector3.UP * 0.3)
	var second: Vector2 = scene.camera.unproject_position(scene.point(1, 0) + Vector3.UP * 0.3)
	await snapshot(scene, "duel")
	await gesture(scene, scene.panel.offset + Vector2(1190, 640))
	await gesture(scene, ally, enemy)
	await gesture(scene, scene.panel.offset + Vector2(694, 607), ally)
	# в jck-уроке нет шага flip (GDD: существа не двигаются): когда урок уже
	# завершён, leave() показал меню — flip-жесты по нему не посылаем
	if scene.lesson < scene.LESSON.size():
		scene.select_mode("flip")
		await gesture(scene, ally)
		await gesture(scene, second)
	if not scene.hub.visible or scene.lesson != scene.LESSON.size():
		return fail("T25")
	gesture_context = "T26-T28 campaign/profile rewards"
	# Чат батча-10: «Путь к чемпиону» вырезан из меню — профиль и его экраны
	# (кампания/награда/коллекция) гоняем прямым вызовом, свежий матч —
	# begin(0, false), как раньше давала цепочка «Новая игра → Начать заново».
	scene.hub.model.start(0)
	scene.hub.campaign()
	await scene.get_tree().process_frame
	await snapshot(scene, "campaign")
	scene.hub.begin(0, false)
	await scene.get_tree().process_frame
	if scene.hub.visible or scene.practice or scene.game.chapter != 0:
		print(
			(
				"DIAG T26: hub=%s practice=%s chapter=%s lesson=%s msg=%s"
				% [
					scene.hub.visible,
					scene.practice,
					scene.game.chapter,
					scene.lesson,
					scene.hub.message.text,
				]
			)
		)
		return fail("T26")
	# Exercise the real settlement route on an isolated in-memory profile.
	scene.game.winner = 0
	scene.game.turn = 7
	scene.refresh()
	scene.refresh()
	if scene.model.p.wins != 1 or scene.model.p.stage != 1:
		return fail("T27")
	await snapshot(scene, "reward")
	await gesture(scene, scene.panel.offset + Vector2(230, 526))
	await gesture(scene, scene.panel.offset + Vector2(190, 599))
	await snapshot(scene, "collection")
	await gesture(scene, scene.panel.offset + Vector2(145, 621))
	await snapshot(scene, "team")
	await gesture(scene, scene.panel.offset + Vector2(134, 575))
	await gesture(scene, scene.panel.offset + Vector2(445, 184))
	await snapshot(scene, "inspect")
	var ok_final: bool = (
		scene.hub.visible and scene.hub.draft == scene.model.p.deck and scene.model.p.xp == 50
	)
	if not ok_final:
		return fail("T28-final")
	gesture_context = "T29 live encounter"
	# T29 (шаг маршрут): встреча на карте бьётся на общем ядре jck_rules —
	# encounter(), лимит раундов, призыв, победа → trip.resolve().
	# (имена m_*: trip/gate уже объявлены выше в этой же функции — T03/T04)
	var m_trip = scene.hub.trip
	var m_gate: int = m_trip.GATE[0]
	var m_xp0: int = int(m_trip.state.get("xp", 0))
	if m_trip.state.guards.is_empty() or not m_trip.state.guards.has(m_gate):
		print("DIAG T29 setup guards=%s" % [m_trip.state.guards.keys()])
		return fail("T29-setup")
	m_trip.pending = m_gate
	scene.hub.begin(-2, false)
	await scene.get_tree().process_frame
	var g = scene.game
	var script_path: String = String(g.get_script().resource_path)
	if (
		script_path != "res://jck_rules.gd"
		or int(g.round_limit) != 100
		or String(g.data.opponent) != "Охрана"
	):
		print("DIAG T29 script=%s limit=%s opp=%s" % [script_path, g.round_limit, g.data.opponent])
		return fail("T29-engine")
	# ход игрока: призвать первое существо из руки
	g.sides[0].energy = 10
	var played: bool = false
	for i in g.sides[0].hand.size():
		var k: String = String(g.sides[0].hand[i])
		if int(g.cards.get(k, {}).get("hp", 0)) > 0 and g.act("play", i, 0):
			played = true
			break
	if not played or g.units(0).is_empty():
		print("DIAG T29 play=%s hand=%s" % [played, g.sides[0].hand])
		return fail("T29-play")
	# победа игрока → jck_duel: trip.resolve + _world
	g.winner = 0
	scene.refresh()
	scene.refresh()
	await scene.get_tree().process_frame
	if (
		m_trip.pending != -1
		or m_trip.state.guards.has(m_gate)
		or not scene.hub.visible
		or int(m_trip.state.get("xp", 0)) != m_xp0 + 50
	):
		print(
			(
				"DIAG T29 post pending=%s guards_has=%s hub=%s xp=%s"
				% [
					m_trip.pending,
					m_trip.state.guards.has(m_gate),
					scene.hub.visible,
					int(m_trip.state.get("xp", 0)),
				]
			)
		)
		return fail("T29-resolve")
	var result_button: Button = scene.hub.screen.get_node_or_null("BattleResultContinue")
	if result_button == null:
		return fail("T29-result-screen")
	result_button.pressed.emit()
	await scene.get_tree().process_frame
	gesture_context = "T30 abandon/cancel encounter"
	# T30 (§9 «может отменить», чат 18.12): плашка на мире → «Отменить» /
	# «В бой!»; бой стартует только по кнопке.
	var g2: int = m_trip.GATE[1]
	if m_trip.state.guards.is_empty() or not m_trip.state.guards.has(g2):
		print("DIAG T30 setup guards=%s" % [m_trip.state.guards.keys()])
		return fail("T30-setup")
	m_trip.pending = g2
	scene.hub._world()
	await scene.get_tree().process_frame
	var cancel_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and String(node.text) == "Отменить":
			cancel_btn = node
	if cancel_btn == null:
		return fail("T30-panel")
	# hub — CanvasLayer с offset: get_global_rect() в координатах слоя,
	# к вьюпорту добавляем panel.offset (== hub.offset), как все жесты теста.
	await gesture(scene, scene.panel.offset + ui_rect(cancel_btn).get_center())
	if m_trip.pending != -1 or not scene.hub.visible:
		print("DIAG T30 cancel pending=%s hub=%s" % [m_trip.pending, scene.hub.visible])
		return fail("T30-cancel")
	m_trip.pending = g2
	scene.hub._world()
	await scene.get_tree().process_frame
	var start_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and String(node.text) == "В бой!":
			start_btn = node
	if start_btn == null:
		return fail("T30-panel2")
	await gesture(scene, scene.panel.offset + ui_rect(start_btn).get_center())
	await scene.get_tree().process_frame
	if (
		scene.hub.visible
		or int(scene.game.round_limit) != 100
		or String(scene.game.data.opponent) != "Охрана"
	):
		print(
			(
				"DIAG T30 start hub=%s limit=%s opp=%s"
				% [scene.hub.visible, scene.game.round_limit, scene.game.data.opponent]
			)
		)
		return fail("T30-start")
	scene.game.winner = 0
	scene.refresh()
	scene.refresh()
	await scene.get_tree().process_frame
	if m_trip.pending != -1:
		return fail("T30-resolve")
	var result_button_2: Button = scene.hub.screen.get_node_or_null("BattleResultContinue")
	if result_button_2 == null:
		return fail("T30-result-screen")
	result_button_2.pressed.emit()
	await scene.get_tree().process_frame
	gesture_context = "T31 strategic map sites"
	# T31 (шаг стратегия, §14.22 + P01, чат 18.12): объекты карты —
	# башня/лагерь авто, арена и академия — плашки с выбором на мире,
	# библиотека по уровню; статы и опыт живут в матче.
	var t31 = scene.hub.trip
	var s31: Dictionary = t31.state
	var atk0: int = int(s31.get("atk", 0))
	var def0: int = int(s31.get("def", 0))
	var oid31: int = 100
	s31.sites[oid31] = 13
	s31.taken.erase(oid31)
	t31.arrive(oid31)
	scene.hub._world()
	if int(s31.get("def", 0)) != def0 + 1:
		return fail("T31-tower")
	s31.sites[oid31] = 12
	s31.taken.erase(oid31)
	s31["arena_pending"] = -1
	t31.arrive(oid31)
	scene.hub._world()
	await scene.get_tree().process_frame
	var arena_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and String(node.text) == "+2 Атака" and node.visible:
			arena_btn = node
	if arena_btn == null:
		return fail("T31-panel")
	await gesture(scene, scene.panel.offset + ui_rect(arena_btn).get_center())
	if int(s31.get("atk", 0)) != atk0 + 2 or int(s31.get("arena_pending", -1)) != -1:
		return fail("T31-arena")
	s31.xp = 0
	var atk_l: int = int(s31.get("atk", 0))
	s31.sites[oid31] = 14
	s31.taken.erase(oid31)
	t31.arrive(oid31)
	if oid31 in s31.taken or int(s31.get("atk", 0)) != atk_l:
		return fail("T31-library-gate")
	s31.xp = 1100
	t31.arrive(oid31)
	if int(s31.get("atk", 0)) != atk_l + 2 or int(s31.get("def", 0)) != def0 + 3:
		return fail("T31-library")
	s31.gold = 2000
	s31.sites[oid31] = 15
	s31.taken.erase(oid31)
	t31.arrive(oid31)
	scene.hub._world()
	await scene.get_tree().process_frame
	var ac_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and String(node.text) == "+1 Атака −1 Защита" and node.visible:
			ac_btn = node
	if ac_btn == null:
		return fail("T31-academy-panel")
	await gesture(scene, scene.panel.offset + ui_rect(ac_btn).get_center())
	if int(s31.gold) != 1000 or int(s31.get("atk", 0)) != atk_l + 3:
		return fail("T31-academy")
	s31.sites[oid31] = 16
	s31.taken.erase(oid31)
	t31.arrive(oid31)
	if int(s31.get("atk", 0)) != atk_l + 4:
		return fail("T31-camp")
	gesture_context = "T32 hero meeting and transfer"
	# T32 (H12, кодекс-H12): встреча героев — обмен войсками и артефактами
	# через экран; очки движения не передаются.
	var t32 = scene.hub.trip
	var s32: Dictionary = t32.state
	# активный герой может быть любым (E2E стартует с.realm) — встречного
	# создаём вручную, как это делает select(), без привязки к номеру.
	var active32: int = int(s32.get("hero", 0))
	var other32: int = (active32 + 1) % 3
	if other32 not in s32.party:
		s32.party[other32] = {
			"pos": int(s32.get("pos", -1)), "moves": 800, "army": [], "traits": [0, 0, 0, 0]
		}
	s32.party[other32]["pos"] = 101
	s32.army = ["C01", "C02"]
	s32.party[other32]["army"] = ["S01"]
	s32.traits = [1, 0, 0, 0]
	s32.party[other32]["traits"] = [0, 0, 0, 0]
	var moves32: int = int(s32.moves)
	s32.seen[101] = true
	t32.arrive(101)
	scene.hub._world()
	await scene.get_tree().process_frame
	if int(s32.get("meet", -1)) != other32 or not scene.hub.visible:
		print("DIAG T32 meet=%s hero=%s" % [s32.get("meet", -1), s32.get("hero", -1)])
		return fail("T32-meet")
	var swap_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and node.visible and String(node.text).begins_with("→ C01"):
			swap_btn = node
	if swap_btn == null:
		return fail("T32-swap-panel")
	await gesture(scene, scene.panel.offset + ui_rect(swap_btn).get_center())
	if s32.army != ["C02"] or s32.party[other32]["army"] != ["S01", "C01"]:
		return fail("T32-swap")
	if int(s32.moves) != moves32:
		return fail("T32-moves")
	var relic_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and node.visible and String(node.text).begins_with("→ Перстень силы"):
			relic_btn = node
	if relic_btn == null:
		return fail("T32-relic-panel")
	await gesture(scene, scene.panel.offset + ui_rect(relic_btn).get_center())
	if int(s32.traits[0]) != 0 or int(s32.party[other32]["traits"][0]) != 1:
		return fail("T32-relic")
	var done_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and node.visible and String(node.text) == "Готово":
			done_btn = node
	if done_btn == null:
		return fail("T32-done-panel")
	await gesture(scene, scene.panel.offset + ui_rect(done_btn).get_center())
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T32 done gesture returned meet=%s" % s32.get("meet", -1))
	if int(s32.get("meet", -1)) != -1 or not scene.hub.visible:
		return fail("T32-done")
	gesture_context = "T33 garrison drag-and-drop"
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 test-entry")
	# T33 (чат 19.12, «перетаскивание с гарнизона в отряд»): цепочка
	# гарнизон ↔ отряд как у игрока — настоящий drag мышью и обратно клик
	# по слоту; боец обязан переехать в обе стороны.
	var t33 = scene.hub.trip
	var s33: Dictionary = t33.state
	var home33: int = int(s33.get("home", 0))
	if s33.has("towns") and home33 in range(s33.towns.size()):
		s33.pos = s33.towns[home33]  # герой дома — экран локальный
	if not s33.has("garrison") or s33.garrison is not Dictionary:
		s33.garrison = {}
	if not s33.garrison.has(home33):
		s33.garrison[home33] = []
	var gar33: Array = s33.garrison[home33]
	if "C01" in s33.army:
		s33.army.erase("C01")
	if "C01" not in gar33:
		gar33.append("C01")
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 town-rebuild-begin home=%d" % home33)
	scene.hub._town(home33)
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 town-rebuild-end")
	await scene.get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 town-frame-end")
	var off: Vector2 = scene.panel.offset
	# Слоты rank.gd — TextureButton (НЕ Button): ловим только по скрипту.
	var g_slot: BaseButton = null
	var s_slot: BaseButton = null
	for node in scene.hub.screen.get_children():
		if node.get_script() == Rank:
			if node.row == 0 and node.key == "C01":
				g_slot = node
			if node.row == 1 and node.key.is_empty() and s_slot == null:
				s_slot = node
	if g_slot == null or s_slot == null:
		var n_child: int = scene.hub.screen.get_children().size()
		var n_rank: int = 0
		var texts: Array = []
		for node in scene.hub.screen.get_children():
			if node.get_script() == Rank:
				n_rank += 1
			if node is Button:
				texts.append(String(node.text))
		print(
			(
				"DIAG T33 slots g=%s s=%s army=%s garrison=%s town=%s castle=%s"
				% [
					g_slot != null,
					s_slot != null,
					s33.army,
					s33.garrison,
					t33.town(),
					scene.hub.castle,
				]
			)
		)
		print(
			(
				"DIAG T33 screen owns=%s vis=%s children=%s rank=%s home=%s towns=%s taken=%s texts=%s"
				% [
					t33.owns(home33),
					scene.hub.visible,
					n_child,
					n_rank,
					s33.get("home", -1),
					s33.get("towns", []),
					s33.get("taken", []),
					texts,
				]
			)
		)
		return fail("T33-slots")
	if g_slot.disabled:
		print("DIAG T33 disabled (remote) town=%s castle=%s" % [t33.town(), scene.hub.castle])
		return fail("T33-disabled")
	if "--capture" in OS.get_cmdline_user_args():
		print(
			"VISUAL_DIAG_STAGE T33 slots-found g=%s s=%s"
			% [g_slot.is_inside_tree(), s_slot.is_inside_tree()]
		)
		print("VISUAL_DIAG_STAGE T33 ui-rects-begin")
	var frm33: Vector2 = off + ui_rect(g_slot).get_center()
	var to33: Vector2 = off + ui_rect(s_slot).get_center()
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 ui-rects-end")
		print("VISUAL_DIAG_STAGE T33 drag-begin")
	await drag(scene, frm33, to33)
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-end")
	await scene.get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE T33 drag-frame-end")
	if "C01" not in s33.army or "C01" in s33.garrison.get(home33, []):
		print("DIAG T33 drag army=%s garrison=%s" % [s33.army, s33.garrison])
		print(
			(
				"DIAG T33 rects g=%s s=%s frm=%s to=%s vis=%s"
				% [
					ui_rect(g_slot),
					ui_rect(s_slot),
					frm33,
					to33,
					scene.hub.visible,
				]
			)
		)
		return fail("T33-drag")
	# обратно — кликом по слоту отряда (строка 1 → в гарнизон)
	var s_back: BaseButton = null
	var g_back: BaseButton = null
	for node in scene.hub.screen.get_children():
		if node.get_script() == Rank:
			if node.row == 1 and node.key == "C01":
				s_back = node
			if node.row == 0 and node.key.is_empty() and g_back == null:
				g_back = node
	if s_back == null or g_back == null:
		print("DIAG T33 back slots s=%s g=%s" % [s_back != null, g_back != null])
		return fail("T33-back-slots")
	await gesture(scene, off + ui_rect(s_back).get_center())
	await scene.get_tree().process_frame
	if "C01" in s33.army or "C01" not in s33.garrison.get(home33, []):
		print("DIAG T33 click army=%s garrison=%s" % [s33.army, s33.garrison])
		return fail("T33-click")
	if not await TownPanelCheck.new().run(scene, snapshot):
		return fail("town-panel-ef")
	if not await ConstructionCheck.new().run(scene, snapshot):
		return fail("town-construction-gh")
	if not await RecruitCheck.new().run(scene, snapshot):
		return fail("town-recruit-ij")
	gesture_context = "T34 creature icons and models"
	# T34 (чат 19.12, «иконки и модели существ»): юнит-иконки всех
	# недостающих существ, регрессия геометрии LOD1 (квады → 2 треуг.)
	# и обход всех пяти страниц бестиария с осмотром существа.
	for ck in ["C05", "N01", "N02", "N03", "S02", "I01", "B01"]:
		if preload("res://paintings.gd").find("unit_" + ck) == null:
			print("DIAG T34 icon unit_%s missing" % ck)
			return fail("T34-icon")
	var src34: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://fighterS021.art")
	)
	var expect34 := 0
	for joint34 in src34:
		for face34 in src34[joint34][1]:
			expect34 += 2 if face34.size() > 3 else 1
	var meshes34: Dictionary = preload("res://harvest.gd").load_parts("S02", 1)
	var tris34 := 0
	for joint34 in meshes34:
		var arr34: Array = meshes34[joint34].surface_get_arrays(0)
		tris34 += int(arr34[Mesh.ARRAY_INDEX].size() / 3)
	if tris34 != expect34:
		print("DIAG T34 tris=%s expect=%s (квады LOD1 рвались в полтри)" % [tris34, expect34])
		return fail("T34-mesh")
	var page_names: Array = scene.hub.BESTIARY
	for page34 in page_names.size():
		var pname: String = String(page_names[page34][0])
		for first_last in 2:
			scene.hub._bestiary(page34)
			await scene.get_tree().process_frame
			var picks: Array = []
			for node in scene.hub.screen.get_children():
				if node is Button and node.visible and node.size == Vector2(190, 240):
					picks.append(node)
			if picks.is_empty():
				print("DIAG T34 page=%s picks=0" % pname)
				return fail("T34-picks")
			var pick: Button = picks[0] if first_last == 0 else picks[picks.size() - 1]
			await gesture(scene, off + ui_rect(pick).get_center())
			await scene.get_tree().process_frame
			if find_button(scene, pname) != null:
				print("DIAG T34 page=%s после клика осталась страница (осмотр не открылся)" % pname)
				return fail("T34-examine")
			var back34 := find_button(scene, "‹ Назад")
			if back34 == null:
				return fail("T34-back-missing")
			await gesture(scene, off + ui_rect(back34).get_center())
			await scene.get_tree().process_frame
			if find_button(scene, pname) == null:
				return fail("T34-back")
	gesture_context = "T35 town services and panels"
	# T35 (чат 19.12): город — кнопки правой колонки, хуллы панорамы,
	# рынок и таверна: каждый триггер должен сработать и вернуть назад.
	var t35 = scene.hub.trip
	var s35: Dictionary = t35.state
	var home35: int = int(s35.get("home", 0))
	if s35.has("towns") and home35 in range(s35.towns.size()):
		s35.pos = s35.towns[home35]
	scene.hub._town(home35)
	await scene.get_tree().process_frame
	# кнопка → уникальный заголовок окна → «‹ Назад» → снова город
	for pair35 in [
		["Зал строительства", "Жилища"],
		["Форт • сводка", "Жилища замка • отстройка и найм"],
		["Найм • жилище I", "Найм в отряд"],
	]:
		var b35 := find_button(scene, String(pair35[0]))
		if b35 == null:
			print("DIAG T35 кнопка %s не найдена" % pair35[0])
			return fail("T35-btn")
		await gesture(scene, off + ui_rect(b35).get_center())
		await scene.get_tree().process_frame
		var opened35: bool = find_label(scene, String(pair35[1])) != null
		if not opened35 and pair35[1] == "Найм в отряд":
			# окно найма подпись меняется: «Найм в отряд» / «Найм в гарнизон»
			opened35 = find_label(scene, "Найм в гарнизон") != null
		if not opened35:
			print("DIAG T35 после «%s» нет заголовка «%s»" % [pair35[0], pair35[1]])
			return fail("T35-open")
		var back35 := find_button(scene, "‹ Назад")
		if back35 == null:
			return fail("T35-back-missing")
		await gesture(scene, off + ui_rect(back35).get_center())
		await scene.get_tree().process_frame
		if find_button(scene, "Таверна") == null:
			return fail("T35-back")
	# хуллы панорамы: хит-зоны замка и жилища (клик по проекции здания)
	var view35: SubViewportContainer = null
	for node in scene.hub.screen.get_children():
		if node is SubViewportContainer:
			view35 = node
	if view35 == null or view35.get_child_count() == 0:
		return fail("T35-view")
	var town35 = view35.get_child(0)
	if town35.hulls.size() < 6:
		print("DIAG T35 hulls=%s" % town35.hulls.size())
		return fail("T35-hulls")
	await gesture(scene, off + view35.position + centroid(town35.hulls[0]))
	await scene.get_tree().process_frame
	if find_label(scene, "Жилища замка • отстройка и найм") == null:
		return fail("T35-keep-lot")
	var back35b := find_button(scene, "‹ Назад")
	await gesture(scene, off + ui_rect(back35b).get_center())
	await scene.get_tree().process_frame
	# после возврата экран пересобран — старые view/town queue_free,
	# перезахватываем (иначе доступ к HOMES на freed-объекте — SCRIPT ERROR)
	view35 = null
	for node in scene.hub.screen.get_children():
		if node is SubViewportContainer:
			view35 = node
	if view35 == null or view35.get_child_count() == 0:
		return fail("T35-view2")
	town35 = view35.get_child(0)
	var lot35: Control = null
	for node in scene.hub.screen.get_children():
		if node is Control and node.get_script() == Lot:
			if String(node.tooltip_text).begins_with(String(town35.HOMES[town35.realm][0])):
				lot35 = node
	if lot35 == null:
		print("DIAG T35 lot жилища не найден (tooltip0)")
		return fail("T35-home-lot-missing")
	await gesture(scene, off + view35.position + centroid(lot35.hull))
	await scene.get_tree().process_frame
	if find_label(scene, "Найм в отряд") == null and find_label(scene, "Найм в гарнизон") == null:
		return fail("T35-home-lot")
	var back35c := find_button(scene, "‹ Назад")
	await gesture(scene, off + ui_rect(back35c).get_center())
	await scene.get_tree().process_frame
	if find_button(scene, "Таверна") == null:
		return fail("T35-home-lot-back")
	# Службы открываются отдельно и возвращают в тот же город.
	for service35 in ["Рынок", "Таверна"]:
		var entry35 := find_button(scene, service35)
		if entry35 == null:
			return fail("T35-service-entry")
		await gesture(scene, off + ui_rect(entry35).get_center())
		await scene.get_tree().process_frame
		if find_label(scene, service35) == null:
			return fail("T35-service-open")
		var service_back := find_button(scene, "‹ Назад")
		await gesture(scene, off + ui_rect(service_back).get_center())
		await scene.get_tree().process_frame
		if find_button(scene, "Таверна") == null:
			return fail("T35-service-back")
	# «На карту» → экран мира «Четыре дороги»
	var map35 := find_button(scene, "На карту")
	if map35 == null:
		return fail("T35-map")
	await gesture(scene, off + ui_rect(map35).get_center())
	await scene.get_tree().process_frame
	if scene.hub.screen.get_node_or_null("AdventureHUD") == null:
		return fail("T35-map-world")
	gesture_context = "T36 main menu navigation"
	# T36 (чат 19.12): главное меню — ИИ обходит безопасные пункты; Тренировка,
	# Новая игра и Выход проверяются визуальным смоуком (разрушительные).
	scene.hub.home()
	await scene.get_tree().process_frame
	var b36 := find_button(scene, "Продолжить")
	if b36 == null:
		return fail("T36-resume-missing")
	await gesture(scene, off + ui_rect(b36).get_center())
	await scene.get_tree().process_frame
	if scene.hub.screen.get_node_or_null("AdventureHUD") == null:
		return fail("T36-resume")
	scene.hub.home()
	await scene.get_tree().process_frame
	b36 = find_button(scene, "Бестиарий")
	if b36 == null:
		return fail("T36-bestiary-missing")
	await gesture(scene, off + ui_rect(b36).get_center())
	await scene.get_tree().process_frame
	if find_button(scene, String(scene.hub.BESTIARY[0][0])) == null:
		return fail("T36-bestiary")
	var back36 := find_button(scene, "‹ Назад")
	await gesture(scene, off + ui_rect(back36).get_center())
	await scene.get_tree().process_frame
	if find_button(scene, "Бестиарий") == null:
		return fail("T36-menu-back")
	# настройки: открыть, щёлкнуть тумблер звука и вернуть как было
	b36 = find_button(scene, "Настройки и правила")
	if b36 == null:
		return fail("T36-options-missing")
	await gesture(scene, off + ui_rect(b36).get_center())
	await scene.get_tree().process_frame
	var snd := find_button(scene, "Звук:", true)
	if snd == null:
		return fail("T36-sound-missing")
	var snd0 := String(snd.text)
	await gesture(scene, off + ui_rect(snd).get_center())
	await scene.get_tree().process_frame
	var snd2 := find_button(scene, "Звук:", true)
	if snd2 == null or String(snd2.text) == snd0:
		print("DIAG T36 sound %s → %s" % [snd0, snd2.text if snd2 else "null"])
		return fail("T36-sound")
	await gesture(scene, off + ui_rect(snd2).get_center())
	await scene.get_tree().process_frame
	var snd3 := find_button(scene, "Звук:", true)
	if snd3 == null or String(snd3.text) != snd0:
		return fail("T36-sound-restore")
	back36 = find_button(scene, "‹ Назад")
	if back36 == null:
		return fail("T36-options-back-missing")
	await gesture(scene, off + ui_rect(back36).get_center())
	await scene.get_tree().process_frame
	if find_button(scene, "Бестиарий") == null:
		return fail("T36-options-back")
	scene.hub.home()
	await scene.get_tree().process_frame
	return true
