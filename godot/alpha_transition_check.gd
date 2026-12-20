# gdlint: disable=max-returns
extends SceneTree
const Journey = preload("res://journey.gd")


func _initialize() -> void:
	var db: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
	var trip := Journey.new()
	trip.file = ""
	trip.start(0, 0, 0, 1)
	var gate: int = trip.GATE[0]
	trip.pending = gate
	# A valid map army may contain duplicates (e.g. a creature bank).
	trip.state.army = ["C02", "C04", "C04"]
	trip.state.guards[gate] = ["S01", "S01", "S03"]
	var before: Dictionary = trip.state.duplicate(true)
	var request: Dictionary = trip.begin_battle_request(db)
	var game = trip.encounter(db, request)
	if game == null or trip.state != before:
		fail("request modified session")
		return
	if game.sides[0].roster != ["C02", "C04", "C04"] or game.sides[0].hand.count("C04") != 2:
		fail("player army lost or substituted")
		return
	if game.sides[1].roster != ["S01", "S01", "S03"] or game.sides[1].hand.count("S01") != 2:
		fail("enemy army lost or substituted")
		return
	var bad := {"won": true, "player_casualties": ["C02", "C02"], "enemy_casualties": []}
	if trip.apply_battle_result(request, bad) or trip.state != before:
		fail("invalid casualties must be atomic")
		return
	var result := {"won": true, "player_casualties": ["C04"], "enemy_casualties": ["S01"]}
	if not trip.apply_battle_result(request, result):
		fail("valid result")
		return
	if trip.state.army != ["C02", "C04"] or trip.state.guards.has(gate) or trip.pending != -1:
		fail("result mapping")
		return
	var after: Dictionary = trip.state.duplicate(true)
	if trip.apply_battle_result(request, result) or trip.state != after:
		fail("result replay")
		return
	trip.pending = trip.GATE[1]
	trip.state.army = ["C02"]
	var stale := trip.begin_battle_request(db)
	trip.state.army.append("C01")
	before = trip.state.duplicate(true)
	if trip.apply_battle_result(stale, {"won": false}) or trip.state != before:
		fail("stale army")
		return
	trip.pending = 999999
	before = trip.state.duplicate(true)
	if not trip.battle_request(db).is_empty() or trip.state != before:
		fail("invalid encounter")
		return
	print("ALPHA_TRANSITION_OK")
	quit(0)


func fail(reason: String) -> void:
	printerr("ALPHA_TRANSITION_FAIL ", reason)
	quit(1)
