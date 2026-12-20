# gdlint: disable=max-returns,max-line-length
extends SceneTree
## Phase J-L integration checks against the same Journey/JCK code used in-game.
const Journey = preload("res://journey.gd")
var failures := 0


func _initialize() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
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


func check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		failures += 1
		printerr("  FAIL ", label)
