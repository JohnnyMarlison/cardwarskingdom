# gdlint: disable=max-returns,max-line-length
extends SceneTree
## Phase J-L integration checks against the same Journey/JCK code used in-game.
const Journey = preload("res://journey.gd")
const Rules = preload("res://jck_rules.gd")
var failures := 0


func _initialize() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
	audit_generated_maps()
	audit_hidden_information()
	audit_strategic_features(raw)
	seed(731)
	var trip = Journey.new()
	trip.file = ""
	trip.configure_content(raw)
	trip.start(0, 0, 0, 1, -1, 0)
	check(trip.state.army.size() == trip.state.bot_ai.army.size(), "J equal visible starting armies")
	check(int(trip.state.gold) == int(trip.state.bot_ai.gold), "J selected gift grants equal starting gold")
	check(trip.state.skills.size() == 2 and trip.state.bot_ai.skills.size() == 2,
		"J equal skill counts, no hidden AI skill advantage")
	for slot in 2:
		var player_unit: String = Journey.ARMY[int(trip.state.home)][slot]
		var bot_unit: String = Journey.ARMY[int(trip.state.bot_ai["faction"])][slot]
		check(int(trip.state.reserve.get(player_unit, 0)) == 1,
			"J player starting weekly reserve matches for " + player_unit)
		check(int(trip.state.bot_ai.reserve.get(bot_unit, 0)) == 1,
			"J AI starting weekly reserve matches for " + bot_unit)
	var bot_home: int = int(trip.state.bot_ai.home)
	var bot_start: int = int(trip.state.bot)
	var gold_start: int = int(trip.state.gold)
	var first_income: int = trip.income(0)
	trip.rest()
	check(int(trip.state.day) == 2, "J/K day advances once")
	check(int(trip.state.gold) == gold_start + first_income, "K daily player income once")
	check(
		int(trip.state.bot_ai.pos) != bot_start or int(trip.state.bot_ai.moves) < 800,
		"J AI explores/moves on its own turn"
	)
	check(not trip.state.bot_ai.seen.is_empty(), "J AI reveals map around its route")
	for day_index in 7:
		if trip.pending >= 0:
			trip.cancel()
		trip.rest()
	check(int(trip.state.day) == 9, "J/K bounded daily turn loop")
	check(int(trip.state.bot_ai.levels[bot_home]) >= 2, "J AI develops its city with normal costs")
	check(int(trip.state.bot_ai.army.size()) > 2, "J AI recruits from weekly reserve")
	check(int(trip.state.bot_ai.gold) <= 25000, "J AI uses its own daily economy")

	var wood_id := -1
	for site_id in trip.state.sites:
		if int(trip.state.sites[site_id]) == 1 and site_id not in trip.state.taken:
			wood_id = int(site_id)
			break
	if wood_id >= 0:
		trip.state.guards.erase(wood_id)
		var wood_before: int = int(trip.state.wood)
		trip.arrive(wood_id)
		var wood_after: int = int(trip.state.wood)
		trip.arrive(wood_id)
		check(wood_after == wood_before + 3, "K capture resource awarded exactly once")
		check(int(trip.state.wood) == wood_after, "K repeated arrival cannot duplicate resource")
	else:
		check(false, "K generated wood site exists")

	var combat_raw: Dictionary = raw.duplicate(true)
	var result: Dictionary = trip._simulate_rules_battle(
		Journey.ARMY[1].slice(0, 2), Journey.ARMY[2].slice(0, 2), 81, trip.state.bot_ai
	)
	check(int(result.steps) < 2400, "J AI neutral battle is bounded")
	check(typeof(result.won) == TYPE_BOOL, "J AI neutral battle returns a real outcome")

	# A live hero encounter carries symmetric modifiers into the same JCK rules.
	var runtime: Dictionary = combat_raw.duplicate(true)
	for key in runtime.cards:
		var card: Dictionary = runtime.cards[key]
		if int(card.get("hp", 0)) > 0:
			card.cost = ceili(float(card.cost) / 2.0)
			card.hp = 7 + 2 * int(card.hp)
			card.atk = maxi(2, int(card.atk))
	trip.state.bot_ai.atk = 7
	trip.state.bot_ai.def = 11
	trip.state.bot_ai.traits = [2, 1, 1, 1]
	trip.pending = int(trip.state.bot)
	var ticket: Dictionary = trip.begin_battle_request(runtime)
	var game = trip.encounter(runtime, ticket)
	check(game != null, "J/K actual hero encounter constructs")
	if game != null:
		check(game.enemy_hero_atk == 7 and game.enemy_hero_def == 11, "K AI hero attack/defense modifiers reach battle")
		check(game.enemy_traits == [2, 1, 1, 1], "K AI artifacts reach battle")
		game._spawn(1, String(ticket.enemy_army[0]), 0)
		check(int(game.sides[1].row[0].hp) == int(game.cards[ticket.enemy_army[0]].hp) + 2,
			"K AI HP artifact changes actual unit")
	trip.abandon_battle_request(ticket)

	# The end condition is driven by a real map battle result; terminal states lock day ticks.
	trip.pending = int(trip.state.bot)
	trip.state.pos = int(trip.state.bot)
	trip.resolve(true)
	check(trip.state.outcome == "victory", "L defeating rival hero ends the campaign")
	var terminal_day: int = int(trip.state.day)
	trip.rest()
	check(int(trip.state.day) == terminal_day, "L victory prevents further days")
	trip.start(0, 0, 0, 1)
	check(trip.state.outcome == "" and int(trip.state.day) == 1, "L new game clears terminal state")
	trip.state.army.clear()
	trip.rest()
	check(trip.state.outcome == "defeat", "L army loss ends the campaign")
	trip.start(0, 0, 0, 1)
	check(trip.state.outcome == "" and not trip.state.army.is_empty(), "L restart after defeat creates a new party")

	if failures == 0:
		print("JOURNEY_ALPHA_OK")
		quit(0)
	else:
		print("JOURNEY_ALPHA_FAIL %d" % failures)
		quit(1)


func audit_generated_maps() -> void:
	var bad_seeds: Array[String] = []
	var first_seed_sites := 0
	for sample in 100:
		var seed_value: int = 731000 + sample
		seed(seed_value)
		var trip = Journey.new()
		trip.file = ""
		var home: int = sample % 4
		var foe: int = (home + 1 + sample % 3) % 4
		trip.start(home, 0, 0, foe)
		var issues: Array[String] = []
		for q in 4:
			if trip.state.sites.get(Journey.BASE[q], -1) != 0 or Journey.BASE[q] not in trip.state.towns:
				issues.append("missing-city-%d" % q)
			if trip.zone(Journey.BASE[q]) != q:
				issues.append("wrong-start-zone-%d" % q)
			if not _has_route(trip, Journey.BASE[q], Journey.GATE[q]):
				issues.append("base-gate-%d" % q)
			if not _has_route(trip, Journey.GATE[q], Journey.MID):
				issues.append("gate-center-%d" % q)
		for town_id in trip.state.towns:
			var q: int = trip.zone(int(town_id))
			if q not in range(5):
				issues.append("town-zone-%d" % int(town_id))
			else:
				var destination: int = Journey.MID if q == 4 else Journey.BASE[q]
				if not _has_route(trip, int(town_id), destination):
					issues.append("town-route-%d" % int(town_id))
		var has_start_resource := false
		for site_id in trip.state.sites:
			var kind: int = int(trip.state.sites[site_id])
			if trip.zone(int(site_id)) == home and kind in [1, 2, 3, 6, 7, 8, 9, 10, 11]:
				if _has_route(trip, Journey.BASE[home], int(site_id)):
					has_start_resource = true
					break
		if not has_start_resource:
			issues.append("no-reachable-start-resource")
		if issues.is_empty():
			first_seed_sites += trip.state.sites.size()
		else:
			bad_seeds.append("%d:%s" % [seed_value, ",".join(issues)])
			printerr("CHECKPOINT3_MAP_FAIL seed=%d details=%s" % [seed_value, ",".join(issues)])
	print("CHECKPOINT3_MAP_SEEDS generated=100 sites=%d failures=%d reproducible_failures=%s" % [first_seed_sites, bad_seeds.size(), JSON.stringify(bad_seeds)])
	check(bad_seeds.is_empty(), "C3 100 seeded maps: four cities, start resources, all mandatory routes and center reachable")


func _has_route(trip, from: int, to: int) -> bool:
	return from == to or not trip.route(from, to).is_empty()


func audit_hidden_information() -> void:
	seed(81923)
	var trip = Journey.new()
	trip.file = ""
	trip.start(0, 0, 0, 1)
	var enemy: Dictionary = trip.state.bot_ai
	trip._bot_reveal(enemy, int(enemy.pos))
	var player_position: int = int(trip.state.pos)
	var hidden_a := -1
	var hidden_b := -1
	for q in 4:
		var candidate: int = Journey.BASE[q]
		if candidate not in enemy.seen and candidate != player_position:
			if hidden_a < 0:
				hidden_a = candidate
			elif hidden_b < 0:
				hidden_b = candidate
		if hidden_b >= 0:
			break
	var has_vision: bool = player_position in enemy.seen
	var first: Dictionary = trip._bot_choose_task(enemy)
	trip.state.pos = hidden_a
	var alternate: Dictionary = trip._bot_choose_task(enemy)
	trip.state.pos = hidden_b
	var second: Dictionary = trip._bot_choose_task(enemy)
	var no_hidden_target: bool = (
		hidden_a >= 0 and hidden_b >= 0 and not has_vision
		and first == alternate and alternate == second
		and int(first.get("target", -1)) not in [hidden_a, hidden_b]
	)
	var plans_through_unknown_wall := false
	for wall_id in trip.state.walls:
		if wall_id in enemy.seen or trip.zone(int(wall_id)) == 5:
			continue
		var planned: Array = trip._bot_route(enemy, int(enemy.pos), int(wall_id))
		if not planned.is_empty() and int(planned.back()) == int(wall_id):
			plans_through_unknown_wall = true
			break
	check(no_hidden_target and plans_through_unknown_wall,
		"C3 AI searches without reading hidden hero coordinates or hidden wall locations")
	if no_hidden_target:
		print("CHECKPOINT3_AI_VISION visible=%s task=%s target=%d alternatives_unchanged=true unknown_wall_planned=%s" % [str(has_vision).to_lower(), first.get("type", "none"), int(first.get("target", -1)), str(plans_through_unknown_wall).to_lower()])
	var category_trip = Journey.new()
	category_trip.file = ""
	category_trip.start(0, 0, 0, 1)
	var category_enemy: Dictionary = category_trip.state.bot_ai
	var adjacent := -1
	var origin: Vector2i = category_trip.cell(int(category_enemy.pos))
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var point: Vector2i = origin + offset
		var candidate: int = point.x + point.y * Journey.W
		if (
			point.x >= 0 and point.y >= 0 and point.x < Journey.W and point.y < Journey.W
			and not category_trip.grid.is_point_solid(point)
			and candidate not in category_trip.state.sites
		):
			adjacent = candidate
			break
	if adjacent >= 0:
		category_trip.state.sites[adjacent] = 1
		category_trip._bot_reveal(category_enemy, int(category_enemy.pos))
		category_enemy.known_sites = {adjacent: {"kind": 1}}
		var resource_task: Dictionary = category_trip._bot_choose_task(category_enemy)
		category_enemy.known_sites = {adjacent: {"kind": 0}}
		var development_task: Dictionary = category_trip._bot_choose_task(category_enemy)
		category_trip.state.pos = adjacent
		var hunt_task: Dictionary = category_trip._bot_choose_task(category_enemy)
		check(resource_task.get("type") == "collect_resource"
			and development_task.get("type") == "develop"
			and hunt_task.get("type") == "hunt_opponent",
			"C3 AI chooses resource, development and visible-opponent tasks from known information")
	else:
		check(false, "C3 AI task-category test has a reachable adjacent tile")


func audit_strategic_features(raw: Dictionary) -> void:
	seed(92371)
	var trip = Journey.new()
	trip.file = ""
	trip.start(0, 0, 0, 1)
	trip.state.skills = []
	trip.state.bot_ai = {}
	trip.state.bot = -1
	var home: int = 0 # build/district APIs address the town slot, not its map tile
	trip.state.gold = 100000
	trip.state.wood = 100
	trip.state.ore = 100
	trip.build(home)
	var first_level: int = int(trip.state.levels[0])
	trip.build(home)
	var once_per_day: bool = int(trip.state.levels[0]) == first_level
	for expected_level in [2, 3]:
		trip.state.day += 1
		trip.build(home)
	var buildings_ok: bool = int(trip.state.levels[0]) == 3 and once_per_day
	trip.state.day += 1
	trip.build(home, true)
	var income_before_week: int = trip.income(0)
	var city_growth_ok: bool = int(trip.state.districts.get(0, 0)) == 1 and income_before_week == 250
	check(buildings_ok and city_growth_ok, "C3 sequential construction, one build per day, city income tier")

	var new_unit: String = Journey.ARMY[0][2]
	trip.state.pos = Journey.BASE[1]
	trip.hire(2, 0)
	var garrison: Array = trip.state.get("garrison", {}).get(0, [])
	var hire_ok: bool = new_unit in garrison and new_unit not in trip.state.army
	trip.state.pos = Journey.BASE[0]
	trip.station(new_unit, 0)
	var stationed_ok: bool = new_unit in trip.state.army and new_unit not in trip.state.garrison[0]
	trip.station(new_unit, 1)
	check(hire_ok and stationed_ok and new_unit in trip.state.garrison[0], "C3 paid hire, garrison placement and both transfer directions")

	var gold_before: int = int(trip.state.gold)
	var daily_income: int = trip.income(0)
	trip.rest()
	var income_ok: bool = int(trip.state.gold) == gold_before + daily_income
	var weekly_unit: String = Journey.ARMY[0][0]
	var reserve_before: int = int(trip.state.reserve.get(weekly_unit, 0))
	while int(trip.state.day) < 8:
		trip.rest()
	var week_ok: bool = trip.week() == 2 and int(trip.state.reserve.get(weekly_unit, 0)) == reserve_before + 1
	check(income_ok and week_ok, "C3 daily income and weekly reserve growth exactly once")

	var captured_town: int = Journey.BASE[1]
	var town_index: int = trip.state.towns.find(captured_town)
	trip.state.bot_ai = {
		"towns": [captured_town], "taken": [captured_town],
		"levels": {captured_town: 1}, "districts": {captured_town: 1}
	}
	trip.state.guards.erase(captured_town)
	trip.arrive(captured_town)
	var capture_owner: int = int(trip.state.factions[town_index])
	var capture_day: int = int(trip.state.get("hire_from", {}).get(captured_town, -1))
	var capture_count: int = trip.state.taken.count(captured_town)
	trip.arrive(captured_town)
	check(capture_owner == 0 and capture_day == int(trip.state.day) + 1 and capture_count == 1
		and trip.state.taken.count(captured_town) == 1, "C3 city capture changes owner once and delays hiring")
	var captured_building_level: int = int(trip.state.levels[town_index])
	var captured_district: int = int(trip.state.districts.get(town_index, 0))
	var captured_income_before: int = int(trip.state.gold)
	var captured_income: int = trip.income(0) + trip.income(town_index)
	trip.rest()
	var captured_income_ok: bool = int(trip.state.gold) == captured_income_before + captured_income
	trip.build(town_index)
	var player_city_builds: bool = int(trip.state.levels[town_index]) == 2
	var bot_claim := {"faction": 1, "towns": [], "taken": [], "levels": {}, "districts": {}, "built": {}}
	trip._bot_capture_site(bot_claim, captured_town)
	check(captured_building_level == 1 and captured_district == 1 and captured_income_ok and player_city_builds
		and int(bot_claim.levels.get(captured_town, 0)) == 2
		and int(bot_claim.districts.get(captured_town, 0)) == 1
		and captured_town not in trip.state.taken and captured_town in bot_claim.taken,
		"C3 city upgrades transfer to new owner in both directions")

	var resource_id := -1
	for site_id in trip.state.sites:
		if int(trip.state.sites[site_id]) == 1 and site_id not in trip.state.taken:
			resource_id = int(site_id)
			break
	var resource_before: int = int(trip.state.wood)
	if resource_id >= 0:
		trip.arrive(resource_id)
		var resource_once: int = int(trip.state.wood)
		trip.arrive(resource_id)
		check(resource_once == resource_before + 3 and int(trip.state.wood) == resource_once,
			"C3 resource capture is idempotent")
		var ai_claim := {"taken": [], "wood": 0}
		trip._bot_capture_site(ai_claim, resource_id)
		check(resource_id not in trip.state.taken and resource_id in ai_claim.taken,
			"C3 AI recapture transfers exclusive mine ownership and income")
	else:
		check(false, "C3 generated resource capture target")

	var gate: int = Journey.GATE[0]
	trip.state.guards[gate] = ["S01"]
	trip.pending = gate
	trip.state.atk = 3
	trip.state.def = 2
	var ticket: Dictionary = trip.begin_battle_request(raw)
	var gold_before_result: int = int(trip.state.gold)
	var applied: bool = trip.apply_battle_result(ticket, {"won": true})
	var gold_after_result: int = int(trip.state.gold)
	var replay_applied: bool = trip.apply_battle_result(ticket, {"won": true})
	check(applied and not replay_applied and gold_after_result == gold_before_result + 350
		and int(trip.state.gold) == gold_after_result and trip.state.taken.count(gate) == 1,
		"C3 actual battle ticket applies rewards once and rejects replay")

	var baseline = Rules.new(raw, 941)
	baseline._spawn(1, "S01", 0)
	var target_default: Dictionary = baseline.sides[1].row[0]
	baseline._damage(target_default, 10, "direct")
	var attack_test = Rules.new(raw, 941)
	attack_test.hero_atk = 20
	attack_test._spawn(1, "S01", 0)
	var target_attack: Dictionary = attack_test.sides[1].row[0]
	attack_test._damage(target_attack, 10, "direct")
	var defense_test = Rules.new(raw, 941)
	defense_test.hero_def = 20
	defense_test._spawn(0, "C01", 0)
	var target_defense: Dictionary = defense_test.sides[0].row[0]
	defense_test._damage(target_defense, 10, "direct")
	check(int(target_default.hp) - int(target_attack.hp) == 2
		and int(defense_test.cards["C01"].hp) - int(target_defense.hp) == 8,
		"C3 hero attack and defense modifiers change actual resolved damage")
	var xp_trip = Journey.new()
	xp_trip.file = ""
	xp_trip.start(0, 0, 0, 1)
	xp_trip.grant_xp(100)
	var level_up_ok: bool = int(xp_trip.state.pending_stats) == 1 and xp_trip.pick_stat("atk")
	var skill_available: bool = not xp_trip.state.level_offer.is_empty()
	var skill_picked: bool = skill_available and xp_trip.pick_skill(String(xp_trip.state.level_offer[0]))
	check(level_up_ok and int(xp_trip.state.atk) == 1 and skill_picked,
		"C3 hero XP creates selectable stat and skill development")
	print("CHECKPOINT3_STRATEGY buildings=%s garrison=%s income=%s week=%s capture=%s result_once=%s" % [str(buildings_ok and city_growth_ok), str(hire_ok and stationed_ok), str(income_ok), str(week_ok), str(capture_owner == 0), str(applied and not replay_applied)])


func check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		failures += 1
		printerr("  FAIL ", label)
