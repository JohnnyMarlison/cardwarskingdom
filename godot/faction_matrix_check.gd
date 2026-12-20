# gdlint: disable=max-returns,max-line-length
extends SceneTree
## All pairs use Journey.encounter and its real Battle rules, no synthetic winner.
const Journey = preload("res://journey.gd")
const Rules = preload("res://jck_rules.gd")
const Book = preload("res://grimoire.gd")


func _initialize() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
	# Match the current runtime conversion in jck_duel._ready, not raw def values.
	for key in raw.cards:
		var card: Dictionary = raw.cards[key]
		if int(card.hp) > 0:
			card.cost = ceili(float(card.cost) / 2.0)
			card.hp = 7 + 2 * int(card.hp)
			card.atk = maxi(2, int(card.atk))
	if not check_all_book_effects(raw):
		return
	var totals := [0, 0, 0, 0]
	var limit_count := 0
	for left in 4:
		for right in 4:
			var wins := [0, 0]
			for sample in 3:
				var trip := Journey.new()
				trip.file = ""
				trip.start(left, 0, 0, right)
				var gate: int = trip.GATE[left]
				trip.pending = gate
				trip.state.day = sample + 1
				trip.state.army = trip.ARMY[left].duplicate()
				trip.state.guards[gate] = trip.ARMY[right].duplicate()
				var req: Dictionary = trip.begin_battle_request(raw)
				if req.is_empty():
					fail("request %d-%d" % [left, right])
					return
				var game = trip.encounter(raw, req)
				if game == null or game.sides[0].roster != req.player_army or game.sides[1].roster != req.enemy_army:
					fail("armies %d-%d" % [left, right])
					return
				for team in [req.player_army, req.enemy_army]:
					for creature in team:
						var pool: Array = game.cards[creature].get("book", Rules.POOLS.get(creature, []))
						if pool.size() != 5:
							fail("five cards " + creature)
							return
						for card in pool:
							if not game.cards.has(card) or (card not in Rules.BASE_SPELLS and card not in Rules.LAND_KEYS and card not in Rules.Book.SPELLS):
								fail("unknown card " + card)
								return
				var steps := 0
				while game.winner == -1 and steps < 5000:
					game.bot()
					steps += 1
				if game.winner not in [0, 1]:
					fail("stalled %d-%d day=%d turn=%d" % [left, right, sample + 1, game.turn])
					return
				if int(game.turn) >= int(game.round_limit):
					limit_count += 1
				wins[game.winner] += 1
				totals[left if game.winner == 0 else right] += 1
			print("FACTION_PAIR %d %d wins=%s" % [left, right, wins])
	print("FACTION_MATRIX_OK games=48 wins=%s limit=%d" % [totals, limit_count])
	quit(0)


func check_all_book_effects(raw: Dictionary) -> bool:
	var content: Dictionary = raw.duplicate(true)
	Book.install(content)
	for creature in Book.BOOK:
		var slots: Array = content.cards[creature].get("book", [])
		if slots.size() != 5:
			fail("five cards " + creature)
			return false
		for spell in slots:
			var game = Rules.new(content, 211)
			game.turn = 2
			game.active = 0
			game.started = true
			game.sides[0].energy = 10
			game.sides[0].deployed_this_turn = true
			game.sides[0].hand = [spell]
			game._spawn(0, creature, 0)
			game._spawn(0, "C04", 1)
			game._spawn(1, "S01", 0)
			var ally: Dictionary = game.sides[0].row[0]
			ally.hp = 2
			ally.tired = true
			ally.shield = false
			var foe: Dictionary = game.sides[1].row[0]
			foe.shield = true
			foe.armor = 1
			foe.aim = 1
			foe.counter = 1
			var energy_before: int = int(game.sides[0].energy)
			var before_effect: String = str([
				game.sides[0].row, game.sides[1].row, game.sides[0].lands,
				game.sides[0].extra
			])
			var lane := int(foe.lane) if spell in Rules.BOOK_HOSTILE else int(ally.lane)
			if not game.act("play", 0, lane):
				fail("card could not be played " + creature + ":" + spell)
				return false
			var after_effect: String = str([
				game.sides[0].row, game.sides[1].row, game.sides[0].lands,
				game.sides[0].extra
			])
			if spell == "Wizard Rawk":
				if int(game.sides[0].energy) <= energy_before - int(game.cards[spell].cost):
					fail("card has no effect " + spell)
					return false
			elif before_effect == after_effect:
				fail("card has no effect " + creature + ":" + spell)
				return false
	print("BOOK_EFFECTS_OK creatures=%d slots=%d" % [Book.BOOK.size(), Book.BOOK.size() * 5])
	return true


func fail(reason: String) -> void:
	printerr("FACTION_MATRIX_FAIL " + reason)
	quit(1)
