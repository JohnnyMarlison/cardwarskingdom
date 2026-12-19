# gdlint: disable=max-returns
extends RefCounted
const Atlas = preload("res://atlas.gd")

var fail_tag := ""


func fail(tag: String) -> bool:
	fail_tag = tag
	return false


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
	scene.hub.trip.state.skills = []  # checks: без стартовых навыков
	scene.hub.trip.state.day = 21
	scene.hub._expedition()
	await scene.get_tree().process_frame
	# Чат батча-10: экран старта в стиле HoMM3 — плитки города (150×112
	# от x56), плитки героя (190×74 от x56, y280), кнопка НАЧАТЬ (724,578).
	await gesture(scene, scene.panel.offset + Vector2(276, 186))
	if scene.hub.realm != 1 or scene.hub.trip.state.day != 21:
		return fail("T01")
	await gesture(scene, scene.panel.offset + Vector2(126, 186))
	await gesture(scene, scene.panel.offset + Vector2(351, 317))
	await snapshot(scene, "setup")
	await gesture(scene, scene.panel.offset + Vector2(844, 600))
	if scene.hub.trip.state.hero != 1 or scene.hub.trip.state.gold != 10500:
		return fail("T02")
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
		return fail("T03")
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
				return fail("T04")
	await snapshot(scene, "pass")
	await gesture(scene, scene.panel.offset + Vector2(1025, 392))
	await snapshot(scene, "orchard")
	await gesture(scene, scene.panel.offset + Vector2(1050, 220))
	await snapshot(scene, "council")
	# Раскладка совета 19.12: ряд0 = 5 жилищ (шаг 240), стартовые два уже
	# «Построено» → «Нанять», «Построить» у i=2: x=47+480+15..744, y=262..306.
	# Старый адрес (214, 282) попадает в «Нанять» стартового дома и открывает
	# вербовку — уровни не меняются, ассерт T05 падает.
	await gesture(scene, scene.panel.offset + Vector2(643, 284))
	if scene.hub.trip.state.levels[0] != 1:
		return fail("T05")
	# Чат батча: Рынок — отдельная постройка. Клик (980,345) сначала строит
	# рынок (500з/3д/3р), повторный клик — обмен «Дерево» (100 зол → +1).
	await gesture(scene, scene.panel.offset + Vector2(980, 345))
	if not scene.hub.trip.market_built() or scene.hub.trip.state.gold != 9800:
		return fail("T06")
	await gesture(scene, scene.panel.offset + Vector2(980, 345))
	if scene.hub.trip.state.wood != 1 or scene.hub.trip.state.gold != 9700:
		return fail("T06")
	await gesture(scene, scene.panel.offset + Vector2(1030, 267))
	await snapshot(scene, "barracks")
	# Чат батча: жилище открывает окно СВОЕГО существа — существо I уже в
	# отряде (старт), кнопка «В отряде» выключена. Найм через жилище III
	# (постройка T05): «Зал строительства» из палаты → «Нанять» i=2 в совете
	# → окно жилища III → «Нанять» (635,485).
	await gesture(scene, scene.panel.offset + Vector2(1042, 602))
	await gesture(scene, scene.panel.offset + Vector2(643, 284))
	await gesture(scene, scene.panel.offset + Vector2(635, 485))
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
	if scene.game.sides[0].row[0].tired:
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
	print("DIAG NAV0 msg=" + scene.hub.message.text)
	await gesture(scene, scene.panel.offset + Vector2(191, 302))
	print("DIAG NAV1 msg=" + scene.hub.message.text)
	await gesture(scene, scene.panel.offset + Vector2(192, 461))
	print("DIAG NAV2 msg=" + scene.hub.message.text)
	await snapshot(scene, "campaign")
	await gesture(scene, scene.panel.offset + Vector2(1225, 315))
	print("DIAG NAV3 msg=" + scene.hub.message.text)
	await gesture(scene, scene.panel.offset + Vector2(48, 315))
	print("DIAG NAV4 msg=" + scene.hub.message.text)
	await gesture(scene, scene.panel.offset + Vector2(217, 476))
	print("DIAG NAV5 msg=" + scene.hub.message.text)
	await snapshot(scene, "versus")
	for b in scene.hub.screen.get_children():
		if b is Button and String(b.text).begins_with("Начать"):
			print(
				(
					"DIAG BTN rect=%s disabled=%s visible=%s huboff=%s paneloff=%s pt=%s"
					% [
						b.get_global_rect(),
						b.disabled,
						b.visible,
						scene.hub.offset,
						scene.panel.offset,
						scene.panel.offset + Vector2(957, 610),
					]
				)
			)
	await gesture(scene, scene.panel.offset + Vector2(957, 610))
	print("DIAG NAV6 msg=" + scene.hub.message.text)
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
		scene.hub.visible
		and scene.hub.draft == scene.model.p.deck
		and scene.model.p.xp == 50
	)
	if not ok_final:
		return fail("T28-final")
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
	await gesture(scene, scene.panel.offset + cancel_btn.get_global_rect().get_center())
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
	await gesture(scene, scene.panel.offset + start_btn.get_global_rect().get_center())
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
	await gesture(scene, scene.panel.offset + arena_btn.get_global_rect().get_center())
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
	await gesture(scene, scene.panel.offset + ac_btn.get_global_rect().get_center())
	if int(s31.gold) != 1000 or int(s31.get("atk", 0)) != atk_l + 3:
		return fail("T31-academy")
	s31.sites[oid31] = 16
	s31.taken.erase(oid31)
	t31.arrive(oid31)
	if int(s31.get("atk", 0)) != atk_l + 4:
		return fail("T31-camp")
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
			"pos": int(s32.get("pos", -1)),
			"moves": 800,
			"army": [],
			"traits": [0, 0, 0, 0]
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
	await gesture(scene, scene.panel.offset + swap_btn.get_global_rect().get_center())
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
	await gesture(scene, scene.panel.offset + relic_btn.get_global_rect().get_center())
	if int(s32.traits[0]) != 0 or int(s32.party[other32]["traits"][0]) != 1:
		return fail("T32-relic")
	var done_btn: Button = null
	for node in scene.hub.screen.get_children():
		if node is Button and node.visible and String(node.text) == "Готово":
			done_btn = node
	if done_btn == null:
		return fail("T32-done-panel")
	await gesture(scene, scene.panel.offset + done_btn.get_global_rect().get_center())
	if int(s32.get("meet", -1)) != -1 or not scene.hub.visible:
		return fail("T32-done")
	return true
