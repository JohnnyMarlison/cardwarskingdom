# gdlint: disable=max-returns
extends SceneTree
## Песочница ИИ-против-ИИ (чат 19.12): полные матчи на реальном движке
## jck_rules с трейсом всех игровых процессов (события turn/play/strike/
## damage/heal/death/summon/flup/win).
## Запуск: godot --headless --path godot --script res://sandbox_check.gd -- \
##   [--matches N] [--seed S] [--trace] [--out DIR]
## Печатает SANDBOX_OK при успехе, SANDBOX_FAIL <причина> при провале.
## --trace: каждое событие строкой SANDBOX_EVT; --out DIR: JSON каждого матча.

const Rules = preload("res://jck_rules.gd")

var fails := 0
var matches := 10
var base_seed := 0
var trace := false
var out_dir := ""


func _init() -> void:
	_parse_args()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("cards"):
		print("SANDBOX_FAIL data")
		quit(1)
		return
	var content: Dictionary = parsed
	var results: Array = []
	for i in matches:
		var res := _match(content, base_seed + i)
		results.append(res)
		_report(res)
		if int(res.winner) not in [0, 1]:
			fails += 1
		if int(res.steps) >= 800:
			fails += 1
		var evs: Array = res["events"]
		if evs.is_empty():
			fails += 1
	_determinism(content)
	_write_out(results)
	if fails == 0:
		print("SANDBOX_OK matches=%d seeds=%d..%d" % [matches, base_seed, base_seed + matches - 1])
		quit(0)
	else:
		print("SANDBOX_FAIL ", fails)
		quit(1)


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--matches" and i + 1 < args.size():
			matches = maxi(1, int(args[i + 1]))
		elif args[i] == "--seed" and i + 1 < args.size():
			base_seed = int(args[i + 1])
		elif args[i] == "--trace":
			trace = true
		elif args[i] == "--out" and i + 1 < args.size():
			out_dir = args[i + 1]
	if (
		out_dir != ""
		and not out_dir.begins_with("/")
		and not out_dir.begins_with("res://")
		and not out_dir.begins_with("user://")
	):
		var pwd := OS.get_environment("PWD")
		if pwd != "":
			out_dir = pwd.path_join(out_dir)


## Один полный матч ИИ против ИИ: bot() до победы, события собираются в лог.
func _match(content: Dictionary, seed_v: int) -> Dictionary:
	var g = Rules.new(content, seed_v)
	g.tracing = true
	var steps := 0
	var log: Array = []
	while g.winner == -1 and steps < 800:
		g.bot()
		for ev in g.events:
			log.append(ev)
		g.events.clear()
		steps += 1
	return {
		"seed": seed_v,
		"winner": g.winner,
		"turn": g.turn,
		"steps": steps,
		"events": log,
	}


func _report(res: Dictionary) -> void:
	var evs: Array = res["events"]
	print(
		(
			"SANDBOX_MATCH seed=%d winner=%s turn=%d steps=%d events=%d"
			% [int(res.seed), str(res.winner), int(res.turn), int(res.steps), evs.size()]
		)
	)
	if trace:
		for ev in res.events:
			print("SANDBOX_EVT seed=%d %s" % [int(res.seed), JSON.stringify(ev)])


## Тот же seed → покадрово одинаковые события (паритет GM04 для песочницы).
func _determinism(content: Dictionary) -> void:
	var a := _match(content, base_seed)
	var b := _match(content, base_seed)
	if a.winner != b.winner or JSON.stringify(a.events) != JSON.stringify(b.events):
		fails += 1
		print("SANDBOX_FAIL determinism seed=", base_seed)


func _write_out(results: Array) -> void:
	if out_dir == "":
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var summary := FileAccess.open(out_dir.path_join("summary.json"), FileAccess.WRITE)
	if summary == null:
		fails += 1
		print("SANDBOX_FAIL out ", out_dir)
		return
	var brief: Array = []
	for res in results:
		var copy: Dictionary = res.duplicate()
		copy.erase("events")
		brief.append(copy)
		var f := FileAccess.open(
			out_dir.path_join("match-%d.json" % int(res.seed)), FileAccess.WRITE
		)
		if f:
			f.store_string(JSON.stringify(res, "  "))
	summary.store_string(JSON.stringify(brief, "  "))
	summary.close()
