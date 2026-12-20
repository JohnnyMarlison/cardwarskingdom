# gdlint: disable=max-returns,max-line-length
extends RefCounted
## Programmatic end-to-end route using isolated in-memory profile and real battle.
var fail_tag := ""


func fail(tag: String) -> bool:
	fail_tag = tag
	return false


func capture(scene, name: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	await scene.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := "res://alpha_%s.png" % name
	if scene.get_viewport().get_texture().get_image().save_png(path) != OK:
		push_error("ALPHA_CAPTURE_FAIL " + name)


func run(scene) -> bool:
	# checking=true creates empty campaign path; hub.setup sets trip.file="".
	if scene.model.path != "" or scene.hub.trip.file != "":
		return fail("real save path")
	await capture(scene, "menu")
	scene.hub._expedition()
	await scene.get_tree().process_frame
	if scene.hub.screen.get_node_or_null("NewGameSetup") == null:
		return fail("setup")
	await capture(scene, "setup")
	scene.hub.realm = 0
	scene.hub.leader = 0
	scene.hub.gift = 0
	scene.hub.foe_f = 1
	scene.hub._found()
	var trip = scene.hub.trip
	if trip.state.is_empty() or trip.town() != 0:
		return fail("new map")
	await capture(scene, "map")
	scene.hub._town()
	await capture(scene, "town")
	var initial_army: Array = trip.state.army.duplicate()
	var initial_gold: int = trip.state.gold
	trip.build()
	if int(trip.state.levels[0]) != 1:
		return fail("build dwelling")
	scene.hub._recruit(2)
	await scene.get_tree().process_frame
	var recruit: Button = scene.hub.screen.get_node_or_null("RecruitConfirm")
	if recruit == null or recruit.disabled:
		return fail("recruit UI")
	await capture(scene, "recruit")
	recruit.pressed.emit()
	await scene.get_tree().process_frame
	if trip.state.army.size() != initial_army.size() + 1 or trip.state.gold >= initial_gold:
		return fail("recruit mutation")
	var recruited_army: Array = trip.state.army.duplicate()
	scene.hub._world()
	# Walk the generated path, using real movement, reveal and day rules.
	var gate: int = trip.GATE[0]
	for step in trip.route(int(trip.state.pos), gate):
		if trip.pending >= 0:
			break
		if int(trip.state.moves) < int(trip.step_cost(step, trip.state.pos)):
			trip.rest()
		if trip.pending < 0:
			trip.move(step)
	if trip.pending < 0 or trip.state.army != recruited_army:
		return fail("movement/encounter")
	var encounter_id: int = trip.pending
	scene.hub._world()
	await capture(scene, "encounter")
	var gold_before: int = int(trip.state.gold)
	var pos_before: int = int(trip.state.pos)
	var req: Dictionary = trip.battle_request(scene.board_content)
	if req.is_empty() or req.player_army != recruited_army:
		return fail("request")
	scene.hub.begin(-2, false)
	await scene.get_tree().process_frame
	if scene.hub.visible or scene.game == null or scene.route_request.player_army != req.player_army:
		return fail("battle scene")
	if scene.game.sides[0].roster != recruited_army or trip.pending != encounter_id:
		return fail("battle real army/session")
	var g = scene.game
	scene.start_match(-2, false)
	if scene.game != g or not scene.panel.visible:
		return fail("duplicate battle launch")
	await scene.get_tree().create_timer(1.5).timeout
	await capture(scene, "battle")
	scene.set_process(false)
	# Play a real creature via the same command path as the UI, then let enemy act.
	scene.select_card(0)
	scene.choose(Vector2i(0, 0), Vector2.ZERO)
	if g.units(0).is_empty():
		return fail("deploy actual army")
	var shield_index: int = g.sides[0].hand.find("SP06")
	if shield_index < 0:
		return fail("starting spell")
	scene.select_card(shield_index)
	scene.choose(Vector2i(0, 0), Vector2.ZERO)
	if not bool(g.sides[0].row[0].shield):
		return fail("play real shield card")
	await capture(scene, "spell")
	scene.command("end", 0, 0)
	for i in 20:
		if not g.units(1).is_empty() or g.winner != -1 or g.active == 0:
			break
		g.bot()
	scene.refresh()
	await scene.get_tree().create_timer(0.5).timeout
	await capture(scene, "deployment")
	# Finish the AI turn and attack through the same selection path as the player.
	for i in 100:
		if g.active == 0 or g.winner != -1:
			break
		g.bot()
	if g.winner != -1 or g.active != 0 or g.units(0).is_empty() or g.units(1).is_empty():
		return fail("player attack setup")
	scene.refresh()
	var attacker: Dictionary = g.units(0)[0]
	var targets: Array = g._valid_targets(attacker)
	if targets.is_empty():
		return fail("player attack target")
	var energy_before: int = g.sides[0].energy
	var cards_before: int = g.sides[0].hand.size()
	scene.choose(Vector2i(int(attacker.lane), 0), Vector2.ZERO)
	if scene.selection != "attack":
		return fail("select attacker")
	scene.choose(Vector2i(int(targets[0].lane), 1), Vector2.ZERO)
	if g.last_action != "attack" or int(g.sides[0].energy) >= energy_before:
		return fail("player attack")
	if g.sides[0].hand.size() <= cards_before:
		return fail("attack draw")
	await capture(scene, "attack")
	# Use the actual rules AI for both sides; do not assign winner or synthesize losses.
	var steps := 0
	var saw_attack := true
	while g.winner == -1 and steps < 10000:
		g.bot()
		steps += 1
		if not saw_attack and g.last_action == "attack" and g.winner == -1:
			saw_attack = true
			scene.refresh()
			await capture(scene, "attack")
	if not saw_attack:
		return fail("no attack observed")
	if g.winner == -1 or steps == 0:
		return fail("battle did not finish")
	var outcome: int = g.winner
	var casualties: Array = g.sides[0].discard.duplicate()
	var expected: Array = recruited_army.duplicate()
	for unit in casualties:
		expected.erase(unit)
	scene.refresh()
	await scene.get_tree().process_frame
	if trip.pending != -1 or not scene.hub.visible or trip.state.army != expected:
		return fail("result and map return")
	if outcome == 0 and (int(trip.state.gold) < gold_before or trip.state.pos != encounter_id):
		return fail("victory continuity")
	if outcome != 0 and int(trip.state.gold) != gold_before:
		return fail("defeat resources")
	if outcome != 0 and trip.state.pos != trip.BASE[trip.state.home]:
		return fail("retreat position")
	var continue_button: Button = scene.hub.screen.get_node_or_null("BattleResultContinue")
	if continue_button == null:
		return fail("missing result screen")
	await capture(scene, "result")
	continue_button.pressed.emit()
	await scene.get_tree().process_frame
	print("ALPHA_ROUTE winner=%d actions=%d from=%d encounter=%d casualties=%s" % [outcome, steps, pos_before, encounter_id, casualties])
	await capture(scene, "return")
	return true
