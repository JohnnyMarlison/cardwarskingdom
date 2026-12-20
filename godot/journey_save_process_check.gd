# gdlint: disable=max-file-lines,max-returns
extends SceneTree
## Cross-process save/load check using an explicit scratch path, not the player profile.
const Journey = preload("res://journey.gd")
const SEED := 17041234
var failures := 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["write", "resume", "verify", "corrupt"]:
		_fail("Expected stage and scratch save path after --")
		_finish()
		return
	var stage: String = args[0]
	var save_path: String = args[1]
	var oracle_path: String = save_path + ".oracle"
	match stage:
		"write":
			_write_stage(save_path, oracle_path)
		"resume":
			_resume_stage(save_path, oracle_path)
		"verify":
			_verify_stage(save_path, oracle_path)
		"corrupt":
			_corrupt_stage(save_path)
	_finish()


func _write_stage(save_path: String, oracle_path: String) -> void:
	var trip = Journey.new()
	trip.file = save_path
	trip.start(0, 0, 0, 1, -1, 0, SEED)
	_check(trip.load_status == "SAVED", "start writes a validated campaign save")
	_check(FileAccess.file_exists(save_path), "campaign save exists before process exit")
	_check(int(trip.state.seed) == SEED, "reproducible campaign seed retained")
	_check(trip.state.get("bot_ai", {}).has("army"), "strategic AI army serialized")
	_check(trip.state.get("towns", []).size() == trip.state.get("factions", []).size(),
		"town ownership arrays have matching geometry")
	var expected_rng := RandomNumberGenerator.new()
	expected_rng.state = int(trip.rng.state)
	var oracle := ConfigFile.new()
	oracle.set_value("test", "state", trip.state.duplicate(true))
	oracle.set_value("test", "next_rng", expected_rng.randi())
	_check(oracle.save(oracle_path) == OK, "first-process expected-state oracle saved")


func _resume_stage(save_path: String, oracle_path: String) -> void:
	var trip = Journey.new()
	trip.file = save_path
	_check(trip.load_game(), "fresh process loads the prior process save")
	var oracle := ConfigFile.new()
	_check(oracle.load(oracle_path) == OK, "first-process oracle is readable")
	var expected: Variant = oracle.get_value("test", "state", {})
	_check(trip.state == expected, "all serialized campaign fields match after restart")
	_check(int(trip.rng.state) == int(expected.get("rng_state", -1)), "RNG state restored")
	var rng_probe := RandomNumberGenerator.new()
	rng_probe.state = int(trip.rng.state)
	_check(rng_probe.randi() == int(oracle.get_value("test", "next_rng", -1)),
		"next deterministic RNG value continues across processes")
	var saved_gold: int = int(trip.state.gold)
	trip.rest()
	_check(int(trip.state.day) == 2, "loaded campaign advances via the normal rest command")
	_check(int(trip.state.gold) >= saved_gold, "loaded campaign retains and updates resources")
	_check(trip.save(), "continued campaign is saved by the second process")
	oracle.set_value("test", "continued_state", trip.state.duplicate(true))
	_check(oracle.save(oracle_path) == OK, "continued-state oracle saved")


func _verify_stage(save_path: String, oracle_path: String) -> void:
	var trip = Journey.new()
	trip.file = save_path
	_check(trip.load_game(), "third process reloads the continued campaign")
	var oracle := ConfigFile.new()
	_check(oracle.load(oracle_path) == OK, "continued-state oracle is readable")
	var expected: Variant = oracle.get_value("test", "continued_state", {})
	_check(trip.state == expected, "post-restart continuation persisted without state loss")
	_check(int(trip.state.day) == 2, "continued day survives another process boundary")
	_check(String(trip.state.get("outcome", "")).is_empty(), "campaign remains playable after reload")


func _corrupt_stage(valid_save_path: String) -> void:
	var damaged_path: String = valid_save_path + ".damaged"
	var original_text := "[broken\nthis is not a valid ConfigFile"
	var damaged := FileAccess.open(damaged_path, FileAccess.WRITE)
	_check(damaged != null, "isolated damaged test file can be created")
	if damaged == null:
		return
	damaged.store_string(original_text)
	damaged.flush()
	damaged = null
	var rejected := Journey.new()
	rejected.file = damaged_path
	_check(not rejected.load_game(), "damaged save is rejected without a crash")
	_check(rejected.load_status == "CORRUPT", "damaged save reports a corruption status")
	_check(rejected.state.is_empty(), "damaged save does not expose partial campaign state")
	_check(FileAccess.get_file_as_string(damaged_path) == original_text,
		"damaged source remains byte-for-byte unchanged")
	var unaffected := Journey.new()
	unaffected.file = valid_save_path
	_check(unaffected.load_game(), "a separate valid profile save remains loadable")
	_check(int(unaffected.state.day) == 2, "damaged profile test does not alter the valid save")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_fail(label)


func _fail(label: String) -> void:
	failures += 1
	printerr("SAVE_PROCESS_FAIL: " + label)


func _finish() -> void:
	if failures == 0:
		print("JOURNEY_SAVE_PROCESS_OK")
		quit(0)
	else:
		printerr("JOURNEY_SAVE_PROCESS_FAILED %d" % failures)
		quit(1)
