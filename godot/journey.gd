# gdlint: disable=max-public-methods,max-returns,max-file-lines
extends RefCounted
## Four independent approach roads. Only the guarded passes lead into the common vault.
const BattleRules = preload("res://jck_rules.gd")
const RulesBook = preload("res://grimoire.gd")
const GIFTS = [
	"500 золота",
	"4 дерева",
	"4 руды",
	"2 ртути",
	"2 серы",
	"2 кристалла",
	"2 самоцвета",
	"Артефакт • +1"
]

const REALMS = ["Кукурузное государство", "Империя сласти", "Трясина", "Тёмная пустошь"]
const SITES = [
	"Замок",
	"Лесопилка",
	"Рудник",
	"Обсерватория",
	"Застава",
	"Реликвия",
	"Золото",
	"Ртуть",
	"Сера",
	"Кристаллы",
	"Самоцветы",
	"Золотая шахта",
	"Арена",
	"Башня Малрина",
	"Библиотека",
	"Военная академия",
	"Лагерь наёмников",
	"Банк существ",
	"Внешнее жилище"
]
const RELICS = ["Перстень силы", "Каменная печать", "Звезда чар", "Книга ветров"]
# P02/H38 (чат 18.12): дефолтный пул навыков (фл.36); финальный — контент-этап.
const SKILLS = {
	"path": ["Поиск пути", "шаг без дороги −25%"],
	"endur": ["Выносливость", "+100 очков движения в день"],
	"vision": ["Зоркость", "радиус разведки +1"],
	"trade": ["Торговля", "+50 золота в день"]
}
const RECRUIT_COST := 150
const ARMY = [
	["C02", "C01", "C04", "C03", "C06"],
	["S03", "S01", "S02", "S04", "S05"],
	["B04", "B02", "B01", "B05", "B03"],
	["I04", "I01", "I02", "I03", "I05"]
]
const W = 55
const MID = 1512
const BASE = [1490, 302, 1534, 2722]
const GATE = [1501, 907, 1523, 2117]
const OUTER = [[300, 3000, 14], [5000, 16000, 6], [12000, 22000, 1]]
const CENTER = [[10000, 25000, 10], [25000, 35000, 10], [35000, 55000, 3]]
const MINES = [1, 1, 1, 1, 2, 2, 2, 2, 7, 8, 9, 10, 11, 11]
const PASS_VALUE = 45000
const SAVE_FORMAT_VERSION = 1
var grid := AStarGrid2D.new()
var rng := RandomNumberGenerator.new()
var load_status := "UNINITIALIZED"
var state: Dictionary = {}
var pending := -1
var battle_serial := 0
var active_battle_token := ""
var file := "user://expedition4.cfg"
var note := ""
var battle_content: Dictionary = {}


func configure_content(db: Dictionary) -> void:
	battle_content = db


func cell(i: int) -> Vector2i:
	return Vector2i(i % W, floori(float(i) / W))


func zone(i: int) -> int:
	var p := cell(i) - cell(MID)
	if absi(p.x) <= 10 and absi(p.y) <= 10:
		return 4
	if absi(p.y) <= 10 and absi(p.x) >= 12:
		return 0 if p.x < 0 else 2
	if absi(p.x) <= 10 and absi(p.y) >= 12:
		return 1 if p.y < 0 else 3
	return 5


func roll_bot(f: int) -> int:
	# Чат батча: соперник выбирается случайно из пула фракций (не родная).
	var opts := [0, 1, 2, 3]
	opts.erase(f)
	return opts[rng.randi_range(0, opts.size() - 1)]


func start(
	f: int, chosen: int = -1, gift: int = -1, bot: int = -1, bot_hero: int = -1,
	bot_gift: int = -1, seed_value: int = -1
) -> void:
	var actual_seed: int = seed_value if seed_value >= 0 else int(randi())
	rng.seed = actual_seed
	var hero := chosen if chosen in range(3) else f % 3
	var foe: int = bot if bot in range(4) and bot != f else roll_bot(f)
	state = {
		"format_version": SAVE_FORMAT_VERSION,
		"campaign_id": "C4-%d-%d-%d" % [actual_seed, f, int(rng.randi())],
		"seed": actual_seed,
		"rng_state": rng.state,
		"home": f,
		"seen": {},
		"walls": {},
		"roads": {},
		"towns": BASE.duplicate(),
		"factions": [0, 1, 2, 3],
		"values": {},
		"rare": [4, 4, 4, 4],
		"pos": BASE[f],
		"bot": BASE[foe],
		# Чат батча-10: конкретный соперник экрана старта — фракция (боевой
		# отряд), герой (имя в встрече) и дар (+1 бойец в колоде соперника).
		"bot_f": foe,
		"bot_hero": bot_hero if bot_hero in range(3) else -1,
		"bot_gift": bot_gift if bot_gift in range(8) else -1,
		"bot_ai": {
			"faction": foe,
			"home": BASE[foe],
			"pos": BASE[foe],
			"army": ARMY[foe].slice(0, 2),
			"towns": [BASE[foe]],
			"levels": {},
			"districts": {},
			"built": {},
			"reserve": {},
			"taken": [BASE[foe]],
			"seen": {},
			"known_sites": {},
			"known_walls": {},
			"known_roads": {},
			"gold": 10000,
			"wood": 4,
			"ore": 4,
			"rare": [4, 4, 4, 4],
			"moves": 800,
			"xp": 0,
			"atk": 0,
			"def": 0,
			"traits": [0, 0, 0, 0],
			"skills": []
		},
		"outcome": "",
		"day": 1,
		"moves": 800,
		"gold": 10000,
		"wood": 4,
		"ore": 4,
		"army": ARMY[f].slice(0, 2),
		"levels": [0, 0, 0, 0],
		"traits": [0, 0, 0, 0],
		"taken": [BASE[f]],
		"built": {},
		"reserve": {},
		"sites": {},
		"guards": {},
		"loot": {},
		"hero": hero,
		"party": {hero: {}},
		"pending": -1,
		"xp": 0,
		"atk": 0,
		"def": 0,
		"meet": -1
	}
	state.bot_ai.levels[BASE[foe]] = 0
	for slot in 2:
		var initial_unit: String = ARMY[foe][slot]
		state.bot_ai.reserve[initial_unit] = int(state.bot_ai.reserve.get(initial_unit, 0)) + 1
	match bot_gift:
		0:
			state.bot_ai.gold += 500
		1:
			state.bot_ai.wood += 4
		2:
			state.bot_ai.ore += 4
		3, 4, 5, 6:
			state.bot_ai.rare[bot_gift - 3] += 2
	if gift == 0:
		state.gold += 500
	elif gift == 1:
		state.wood += 4
	elif gift == 2:
		state.ore += 4
	elif gift in range(3, 7):
		state.rare[gift - 3] += 2
	elif gift == 7:
		var relic := rng.randi_range(0, 3)
		state.traits[relic] += 1
		state.start_relic = relic
		state.start_owner = hero
	for i in 4:
		state.sites[BASE[i]] = 0
		state.sites[GATE[i]] = 4
		state.values[GATE[i]] = PASS_VALUE
		_guard(GATE[i], 5)
		if i != f:
			state.guards[BASE[i]] = ARMY[i].slice(0, rng.randi_range(2, 4))
	for q in 5:
		var pool := []
		for i in W * W:
			if zone(i) == q and i not in state.sites:
				var p := cell(i) - cell(MID)
				if p.x == 0 or p.y == 0:
					state.roads[i] = true
				elif p.x % 3 == 0 and p.y % 3 == 0 and rng.randf() < 0.72:
					state.walls[i] = true
				else:
					pool.append(i)
		_shuffle(pool)
		_populate(q, pool)
	# H20 (чат 17.12): охрана внешних жилищ — 2–4 бойца; но если замков
	# фракции героя на карте больше двух — сразу без охраны.
	var fc18 := 0
	for t in state.towns.size():
		if faction(t) == f:
			fc18 += 1
	if fc18 <= 2:
		for id18 in state.sites:
			if state.sites[id18] == 18:
				_guard(id18, rng.randi_range(3, 4))
	_prepare_grid()
	grow()
	reveal(state.pos)
	# Навыки катим ПОСЛЕ стартового раскрытия: стартовое окно всегда
	# радиус 3 (регрессия checks/туман), эффекты действуют дальше.
	state.skills = _roll_skills(2)
	state.bot_ai.skills = _roll_skills(2)
	if bot_gift == 7:
		var bot_relic: int = rng.randi_range(0, 3)
		state.bot_ai.traits[bot_relic] += 1
	# Выносливость (пул P02): первый день тоже с бонусом (фл.39).
	state.moves = 900 if knows("endur") else 800
	pending = -1
	active_battle_token = ""
	note = "Выберите клетку. Победите вражеского героя."
	save()


func _populate(q: int, pool: Array) -> void:
	var center := q == 4
	var objects: Array = [11, 11, 11, 11] if center else MINES.duplicate()
	objects.append_array([0, 0, 3])
	if not center:
		# Объекты первой версии (§2/MQ01, §14.22): по одному в каждой зоне.
		objects.append_array([12, 13, 14, 15, 16])
		# MQ06/H21 (чат 18.12): два банка существ в каждой зоне.
		objects.append_array([17, 17])
		# H20 (чат 17.12): одно внешнее жилище в каждой внешней зоне.
		objects.append(18)
	for kind in objects:
		var id: int = pool.pop_back()
		state.sites[id] = kind
		if kind == 0:
			state.towns.append(id)
			state.factions.append(rng.randi_range(0, 3))
			state.levels.append(0)
		if kind == 17:
			# MQ06: банк — охрана 4–5 бойцов (как в центре/на заставе).
			_guard(id, 5)
		elif kind == 18:
			# H20: охрану внешнего жилища решаем после генерации —
			# правило «больше двух замков фракции — без охраны».
			pass
		elif center or kind == 0 or rng.randf() < 0.2:
			_guard(id, 5 if center else 2)
	# Density is a relative weight, not a fixed count per map.
	var bands: Array = CENTER if center else OUTER
	for j in 12 if center else 9:
		var id: int = pool.pop_back()
		var roll := rng.randi_range(1, 23 if center else 21)
		for band in bands:
			roll -= band[2]
			if roll <= 0:
				state.values[id] = rng.randi_range(band[0], band[1])
				break
		state.sites[id] = 5 if rng.randf() < 0.35 else 6
		state.loot[id] = rng.randi_range(0, 3)
		if center or state.values[id] >= 5000 or state.sites[id] == 5:
			_guard(id, clampi(1 + ceili(state.values[id] / 12000.0), 4 if center else 2, 5))


func _shuffle(values: Array) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap = values[i]
		values[i] = values[j]
		values[j] = swap


func _guard(id: int, count: int) -> void:
	var team: Array = ARMY[rng.randi_range(0, ARMY.size() - 1)].duplicate()
	_shuffle(team)
	var size := (
		rng.randi_range(4, 5)
		if count == 5
		else (rng.randi_range(1, 2) if count == 2 else rng.randi_range(2, 4))
	)
	state.guards[id] = team.slice(0, size)


func town() -> int:
	return state.get("towns", BASE).find(state.pos)


func faction(q: int) -> int:
	return state.get("factions", [0, 1, 2, 3])[q]


func save() -> bool:
	if file.is_empty():
		load_status = "DISABLED"
		return true
	if state.is_empty():
		note = "Нет партии для сохранения."
		return false
	state.format_version = SAVE_FORMAT_VERSION
	state.pending = pending
	state.rng_state = rng.state
	if not _valid_save_state(state, SAVE_FORMAT_VERSION):
		note = "Состояние партии не прошло проверку; файл сохранения не изменён."
		load_status = "INVALID_STATE"
		return false
	if (
		load_status in ["CORRUPT", "UNSUPPORTED_VERSION", "MIGRATION_ERROR"]
		and FileAccess.file_exists(file)
	):
		var rejected_backup := file + ".rejected.%d.bak" % Time.get_unix_time_from_system()
		var backup_error: int = DirAccess.copy_absolute(
			ProjectSettings.globalize_path(file), ProjectSettings.globalize_path(rejected_backup)
		)
		if backup_error != OK:
			note = "Старое сохранение не перезаписано: не удалось создать защитную копию."
			load_status = "WRITE_ERROR"
			return false
	var target_path: String = ProjectSettings.globalize_path(file)
	var target_dir: String = target_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(target_dir):
		var mkdir_error: int = DirAccess.make_dir_recursive_absolute(target_dir)
		if mkdir_error != OK and not DirAccess.dir_exists_absolute(target_dir):
			note = "Не удалось создать каталог сохранения."
			load_status = "WRITE_ERROR"
			return false
	var temporary_path: String = file + ".tmp"
	var config := ConfigFile.new()
	config.set_value("world", "format_version", SAVE_FORMAT_VERSION)
	config.set_value("world", "cross", state)
	var write_error: int = config.save(temporary_path)
	if write_error != OK:
		note = "Не удалось записать временное сохранение (%d)." % write_error
		load_status = "WRITE_ERROR"
		return false
	var verification := ConfigFile.new()
	if verification.load(temporary_path) != OK:
		note = "Временное сохранение не читается; предыдущее сохранение сохранено."
		load_status = "WRITE_ERROR"
		return false
	var verified_state: Variant = verification.get_value("world", "cross", {})
	if not _valid_save_state(verified_state, SAVE_FORMAT_VERSION):
		note = "Временное сохранение не прошло проверку целостности."
		load_status = "WRITE_ERROR"
		return false
	var backup_path: String = file + ".previous"
	var backup_temp: String = file + ".previous.tmp"
	if FileAccess.file_exists(file):
		var backup_copy_error: int = DirAccess.copy_absolute(
			ProjectSettings.globalize_path(file), ProjectSettings.globalize_path(backup_temp)
		)
		if backup_copy_error != OK:
			note = "Не удалось создать резервную копию; прежнее сохранение не изменено."
			load_status = "WRITE_ERROR"
			return false
		if FileAccess.file_exists(backup_path):
			var remove_backup_error: int = DirAccess.remove_absolute(
				ProjectSettings.globalize_path(backup_path)
			)
			if remove_backup_error != OK:
				note = "Не удалось заменить резервную копию; прежнее сохранение не изменено."
				load_status = "WRITE_ERROR"
				return false
		var backup_rename_error: int = DirAccess.rename_absolute(
			ProjectSettings.globalize_path(backup_temp), ProjectSettings.globalize_path(backup_path)
		)
		if backup_rename_error != OK:
			note = "Не удалось закрепить резервную копию; прежнее сохранение не изменено."
			load_status = "WRITE_ERROR"
			return false
	var temporary_absolute: String = ProjectSettings.globalize_path(temporary_path)
	var rename_error: int = DirAccess.rename_absolute(temporary_absolute, target_path)
	if rename_error != OK and FileAccess.file_exists(file):
		var hold_path: String = file + ".replace-hold.%d" % Time.get_unix_time_from_system()
		var hold_absolute: String = ProjectSettings.globalize_path(hold_path)
		var hold_error: int = DirAccess.rename_absolute(target_path, hold_absolute)
		if hold_error == OK:
			rename_error = DirAccess.rename_absolute(temporary_absolute, target_path)
			if rename_error != OK:
				DirAccess.rename_absolute(hold_absolute, target_path)
			else:
				DirAccess.remove_absolute(hold_absolute)
	if rename_error != OK:
		note = (
			"Не удалось заменить сохранение (%d); предыдущий файл оставлен без изменений."
			% rename_error
		)
		load_status = "WRITE_ERROR"
		return false
	load_status = "SAVED"
	return true


func load_game() -> bool:
	active_battle_token = ""
	state = {}
	pending = -1
	if file.is_empty() or not FileAccess.file_exists(file):
		load_status = "NO_SAVE"
		note = ""
		return false
	var config := ConfigFile.new()
	var read_error: int = config.load(file)
	if read_error != OK:
		load_status = "CORRUPT"
		note = "Сохранение повреждено (%d). Исходный файл оставлен без изменений." % read_error
		return false
	var version_value: Variant = config.get_value("world", "format_version", 0)
	if typeof(version_value) != TYPE_INT:
		load_status = "CORRUPT"
		note = "Версия формата сохранения повреждена; исходный файл не изменён."
		return false
	var version: int = int(version_value)
	if version < 0 or version > SAVE_FORMAT_VERSION:
		load_status = "UNSUPPORTED_VERSION"
		note = "Версия сохранения %d не поддерживается; исходный файл не изменён." % version
		return false
	var candidate: Variant = config.get_value("world", "cross", {})
	if not _valid_save_state(candidate, version):
		load_status = "CORRUPT"
		note = "Структура сохранения повреждена; исходный файл не изменён."
		return false
	var migrated: bool = version < SAVE_FORMAT_VERSION
	var loaded: Dictionary = (candidate as Dictionary).duplicate(true)
	var saved_seed: int = int(loaded.get("seed", absi(hash(JSON.stringify(loaded)))))
	rng.seed = maxi(0, saved_seed)
	if loaded.has("rng_state") and typeof(loaded.rng_state) == TYPE_INT:
		rng.state = int(loaded.rng_state)
	if migrated:
		var backup_path := file + ".legacy-v%d.%d.bak" % [version, Time.get_unix_time_from_system()]
		var backup_error: int = DirAccess.copy_absolute(
			ProjectSettings.globalize_path(file), ProjectSettings.globalize_path(backup_path)
		)
		if backup_error != OK:
			load_status = "MIGRATION_BACKUP_ERROR"
			note = (
				"Не удалось создать резервную копию старого сохранения (%d). Исходник не изменён."
				% backup_error
			)
			return false
		loaded = _migrate_legacy_state(loaded, version, saved_seed)
		if not _valid_save_state(loaded, SAVE_FORMAT_VERSION):
			load_status = "MIGRATION_ERROR"
			note = "Старое сохранение не удалось безопасно преобразовать; исходник и копия сохранены."
			return false
	state = loaded
	pending = int(state.get("pending", -1))
	_prepare_grid()
	if migrated:
		if save():
			load_status = "MIGRATED"
			note = "Сохранение обновлено; оригинал сохранён в резервной копии."
		else:
			load_status = "MIGRATED_UNSAVED"
	else:
		load_status = "LOADED"
		note = ""
	return true


func _migrate_legacy_state(old: Dictionary, old_version: int, saved_seed: int) -> Dictionary:
	var migrated: Dictionary = old.duplicate(true)
	migrated.format_version = SAVE_FORMAT_VERSION
	migrated.seed = saved_seed
	migrated.campaign_id = String(migrated.get(
		"campaign_id", "legacy-v%d-%d-%d" % [old_version, int(migrated.home), int(migrated.day)]
	))
	migrated.rng_state = rng.state
	migrated.towns = migrated.get("towns", migrated.get("cities", BASE.duplicate()))
	if not migrated.has("factions") or not migrated.factions is Array:
		var factions: Array = []
		for city in migrated.towns:
			var base_owner: int = BASE.find(int(city))
			factions.append(base_owner if base_owner >= 0 else int(migrated.home))
		migrated.factions = factions
	elif migrated.factions.size() != migrated.towns.size():
		return {}
	if not migrated.has("levels") or not migrated.levels is Array:
		var old_levels: Variant = migrated.get("city_levels", {})
		var levels: Array = []
		for city in migrated.towns:
			var level: int = int(old_levels.get(city, 0)) if old_levels is Dictionary else 0
			levels.append(clampi(level, 0, 3))
		migrated.levels = levels
	elif migrated.levels.size() != migrated.towns.size():
		return {}
	if not migrated.has("army"):
		migrated.army = migrated.get("units", migrated.get("troops", []))
	if not migrated.has("taken"):
		migrated.taken = [BASE[int(migrated.home)]]
	migrated.pending = int(migrated.get("pending", -1))
	migrated.seen = _as_dict(migrated.get("seen", {}))
	migrated.walls = _as_dict(migrated.get("walls", {}))
	migrated.roads = _as_dict(migrated.get("roads", {}))
	migrated.values = _as_dict(migrated.get("values", {}))
	migrated.guards = _as_dict(migrated.get("guards", {}))
	migrated.loot = _as_dict(migrated.get("loot", {}))
	migrated.sites = _as_dict(migrated.get("sites", {}))
	migrated.rare = migrated.get("rare", [0, 0, 0, 0])
	migrated.moves = int(migrated.get("moves", 800))
	migrated.gold = int(migrated.get("gold", 10000))
	migrated.wood = int(migrated.get("wood", 4))
	migrated.ore = int(migrated.get("ore", 4))
	migrated.traits = migrated.get("traits", [0, 0, 0, 0])
	migrated.built = _as_dict(migrated.get("built", {}))
	migrated.districts = _as_dict(migrated.get("districts", {}))
	migrated.garrison = _as_dict(migrated.get("garrison", {}))
	migrated.ext_reserve = _as_dict(migrated.get("ext_reserve", {}))
	migrated.reserve = _as_dict(migrated.get("reserve", {}))
	migrated.xp = int(migrated.get("xp", 0))
	migrated.atk = int(migrated.get("atk", 0))
	migrated.def = int(migrated.get("def", 0))
	migrated.bot_f = int(migrated.get(
		"bot_f", BASE.find(int(migrated.get("bot", -1)))
	))
	migrated.bot_hero = int(migrated.get("bot_hero", -1))
	migrated.bot_gift = int(migrated.get("bot_gift", -1))
	migrated.skills = migrated.get("skills", _roll_skills(2))
	migrated.reserve = migrated.get("reserve", {})
	migrated.outcome = String(migrated.get("outcome", ""))
	migrated.districts = migrated.get("districts", {})
	migrated.garrison = migrated.get("garrison", {})
	migrated.ext_reserve = migrated.get("ext_reserve", {})
	migrated.meet = int(migrated.get("meet", -1))
	migrated.hero = int(migrated.get("hero", int(migrated.home) % 3))
	migrated.party = migrated.get("party", {int(migrated.hero): {}})
	if migrated.has("bot_ai"):
		if not migrated.bot_ai is Dictionary:
			return {}
		migrated.bot_ai = migrated.bot_ai.duplicate(true)
	else:
		migrated.bot_ai = _legacy_bot_state(migrated)
		if migrated.bot_ai.is_empty():
			return {}
	var ai: Dictionary = migrated.bot_ai
	var foe: int = int(migrated.get("bot_f", -1))
	if not ai.is_empty():
		ai["faction"] = int(ai.get("faction", foe))
		ai["home"] = int(ai.get("home", BASE[foe] if foe in range(4) else int(migrated.bot)))
		ai["pos"] = int(ai.get("pos", migrated.bot))
		ai["army"] = ai.get("army", ARMY[foe].slice(0, 2) if foe in range(4) else [])
		ai["towns"] = ai.get("towns", [int(ai.home)])
		ai["levels"] = ai.get("levels", {int(ai.home): 0})
		ai["districts"] = ai.get("districts", {})
		ai["built"] = ai.get("built", {})
		ai["reserve"] = ai.get("reserve", {})
		ai["taken"] = ai.get("taken", [int(ai.home)])
		ai["seen"] = ai.get("seen", {})
		ai["known_sites"] = ai.get("known_sites", {})
		ai["known_walls"] = ai.get("known_walls", {})
		ai["known_roads"] = ai.get("known_roads", {})
		ai["gold"] = int(ai.get("gold", 10000))
		ai["wood"] = int(ai.get("wood", 4))
		ai["ore"] = int(ai.get("ore", 4))
		ai["rare"] = ai.get("rare", [4, 4, 4, 4])
		ai["moves"] = int(ai.get("moves", 800))
		ai["xp"] = int(ai.get("xp", 0))
		ai["atk"] = int(ai.get("atk", 0))
		ai["def"] = int(ai.get("def", 0))
		ai["traits"] = ai.get("traits", [0, 0, 0, 0])
		ai["skills"] = ai.get("skills", [])
		migrated.bot_ai = ai
	return migrated


func _legacy_bot_state(saved: Dictionary) -> Dictionary:
	var foe: int = int(saved.get("bot_f", -1))
	if foe not in range(4):
		return {}
	var bot_state := {
		"faction": foe, "home": BASE[foe], "pos": int(saved.get("bot", BASE[foe])),
		"army": ARMY[foe].slice(0, 2), "towns": [BASE[foe]],
		"levels": {BASE[foe]: 0}, "districts": {}, "built": {}, "reserve": {},
		"taken": [BASE[foe]], "seen": {}, "known_sites": {}, "known_walls": {},
		"known_roads": {}, "gold": 10000, "wood": 4, "ore": 4,
		"rare": [4, 4, 4, 4], "moves": 800, "xp": 0, "atk": 0,
		"def": 0, "traits": [0, 0, 0, 0], "skills": []
	}
	for slot in 2:
		var unit: String = ARMY[foe][slot]
		bot_state.reserve[unit] = 1
	return bot_state


func _valid_save_state(value: Variant, version: int) -> bool:
	if not value is Dictionary or value.is_empty():
		return false
	var candidate: Dictionary = value
	for key in ["home", "day", "pos", "bot", "sites", "guards", "walls", "roads", "seen"]:
		if not candidate.has(key):
			return false
	if version >= SAVE_FORMAT_VERSION:
		for key in [
			"army", "towns", "factions", "levels", "taken", "gold", "wood", "ore",
			"moves", "hero", "meet", "rare", "traits", "skills", "party", "values", "loot",
			"pending", "outcome"
		]:
			if not candidate.has(key):
				return false
	if typeof(candidate.get("home")) != TYPE_INT or int(candidate.home) not in range(4):
		return false
	if typeof(candidate.get("day")) != TYPE_INT or int(candidate.day) < 1:
		return false
	if typeof(candidate.get("pos")) != TYPE_INT or int(candidate.pos) not in range(W * W):
		return false
	if (
		typeof(candidate.get("bot")) != TYPE_INT
		or int(candidate.bot) < -1
		or int(candidate.bot) >= W * W
	):
		return false
	var towns_value: Variant = candidate.get("towns", candidate.get("cities", BASE))
	if not towns_value is Array or towns_value.is_empty() or towns_value.size() > 128:
		return false
	var factions_value: Variant = candidate.get("factions", [])
	var levels_value: Variant = candidate.get("levels", candidate.get("city_levels", []))
	if version >= SAVE_FORMAT_VERSION:
		if not factions_value is Array or not levels_value is Array:
			return false
		if factions_value.size() != towns_value.size() or levels_value.size() != towns_value.size():
			return false
	for i in towns_value.size():
		if typeof(towns_value[i]) != TYPE_INT or int(towns_value[i]) not in range(W * W):
			return false
		if version >= SAVE_FORMAT_VERSION:
			if typeof(factions_value[i]) != TYPE_INT or int(factions_value[i]) not in range(4):
				return false
			if typeof(levels_value[i]) != TYPE_INT or int(levels_value[i]) not in range(4):
				return false
	var army_value: Variant = candidate.get(
		"army", candidate.get("units", candidate.get("troops", []))
	)
	if not _valid_creature_array(army_value, 7):
		return false
	var taken_value: Variant = candidate.get("taken", [])
	if not _valid_int_array(taken_value, 3025, 0, W * W - 1):
		return false
	for key in ["sites", "guards", "walls", "roads", "seen"]:
		if not candidate[key] is Dictionary:
			return false
	for id in candidate.sites:
		if typeof(id) != TYPE_INT or int(id) not in range(W * W):
			return false
		if typeof(candidate.sites[id]) != TYPE_INT or int(candidate.sites[id]) not in range(19):
			return false
	for id in candidate.guards:
		if typeof(id) != TYPE_INT or int(id) not in range(W * W):
			return false
		if not _valid_creature_array(candidate.guards[id], 7):
			return false
	for key in ["walls", "roads", "seen"]:
		for id in candidate[key]:
			if typeof(id) != TYPE_INT or int(id) not in range(W * W):
				return false
			if typeof(candidate[key][id]) != TYPE_BOOL:
				return false
	if typeof(candidate.get("pending", -1)) != TYPE_INT:
		return false
	var pending_id: int = int(candidate.get("pending", -1))
	if pending_id < -1 or pending_id >= W * W:
		return false
	var outcome_value: Variant = candidate.get("outcome", "")
	if typeof(outcome_value) != TYPE_STRING or String(outcome_value) not in ["", "victory", "defeat"]:
		return false
	for key in ["values", "loot", "built", "districts", "garrison", "reserve", "ext_reserve"]:
		if candidate.has(key) and not candidate[key] is Dictionary:
			return false
	for key in ["rare", "traits"]:
		if candidate.has(key) and not _valid_int_array(candidate[key], 4, 0, 1000000):
			return false
	for key in ["gold", "wood", "ore", "moves", "xp", "atk", "def", "hero", "meet"]:
		if candidate.has(key) and typeof(candidate[key]) != TYPE_INT:
			return false
	for key in ["gold", "wood", "ore", "moves", "xp", "atk", "def"]:
		if int(candidate.get(key, 0)) < 0:
			return false
	if int(candidate.get("hero", 0)) not in range(3):
		return false
	var skills_value: Variant = candidate.get("skills", [])
	if not skills_value is Array or skills_value.size() > SKILLS.size():
		return false
	for skill in skills_value:
		if typeof(skill) != TYPE_STRING or not SKILLS.has(String(skill)):
			return false
	var party_value: Variant = candidate.get("party", {})
	if not party_value is Dictionary or party_value.size() > 3:
		return false
	for hero_id in party_value:
		if typeof(hero_id) != TYPE_INT or int(hero_id) not in range(3):
			return false
		var hero_state: Variant = party_value[hero_id]
		if not hero_state is Dictionary:
			return false
		for key in ["pos", "moves", "xp", "atk", "def"]:
			if hero_state.has(key) and typeof(hero_state[key]) != TYPE_INT:
				return false
		if hero_state.has("pos") and int(hero_state.pos) not in range(W * W):
			return false
		for key in ["moves", "xp", "atk", "def"]:
			if int(hero_state.get(key, 0)) < 0:
				return false
		if hero_state.has("army") and not _valid_creature_array(hero_state.army, 7):
			return false
		if hero_state.has("traits") and not _valid_int_array(hero_state.traits, 4, 0, 1000000):
			return false
		if hero_state.has("skills"):
			if not hero_state.skills is Array or hero_state.skills.size() > SKILLS.size():
				return false
			for skill in hero_state.skills:
				if typeof(skill) != TYPE_STRING or not SKILLS.has(String(skill)):
					return false
	if version >= SAVE_FORMAT_VERSION and int(candidate.hero) not in party_value:
		return false
	for id in candidate.get("values", {}):
		if typeof(id) != TYPE_INT or int(id) not in range(W * W):
			return false
		if typeof(candidate["values"][id]) != TYPE_INT or int(candidate["values"][id]) < 0:
			return false
	for id in candidate.get("loot", {}):
		if typeof(id) != TYPE_INT or int(id) not in range(W * W):
			return false
		if typeof(candidate.loot[id]) != TYPE_INT or int(candidate.loot[id]) not in range(4):
			return false
	for id in candidate.get("garrison", {}):
		if typeof(id) != TYPE_INT or int(id) not in range(towns_value.size()):
			return false
		if not _valid_creature_array(candidate.garrison[id], 7):
			return false
	for id in candidate.get("ext_reserve", {}):
		if typeof(id) != TYPE_INT or int(id) not in range(W * W):
			return false
		if not _valid_creature_counts(candidate.ext_reserve[id]):
			return false
	for key in ["built", "districts"]:
		for id in candidate.get(key, {}):
			if typeof(id) != TYPE_INT or int(id) < 0 or int(id) >= max(towns_value.size(), W * W):
				return false
			if typeof(candidate[key][id]) != TYPE_INT or int(candidate[key][id]) < 0:
				return false
	for unit in candidate.get("reserve", {}):
		if typeof(unit) != TYPE_STRING or not _valid_creature_array([unit], 1):
			return false
		if typeof(candidate.reserve[unit]) != TYPE_INT or int(candidate.reserve[unit]) < 0:
			return false
	if version >= SAVE_FORMAT_VERSION:
		if typeof(candidate.get("format_version", -1)) != TYPE_INT:
			return false
		if int(candidate.format_version) != SAVE_FORMAT_VERSION:
			return false
		if typeof(candidate.get("campaign_id", null)) != TYPE_STRING:
			return false
		if String(candidate.campaign_id).is_empty():
			return false
		if typeof(candidate.get("seed", null)) != TYPE_INT:
			return false
		if typeof(candidate.get("rng_state", null)) != TYPE_INT:
			return false
		if typeof(candidate.get("bot_ai", null)) != TYPE_DICTIONARY:
			return false
		var ai: Dictionary = candidate.bot_ai
		if not ai.is_empty() and not _valid_ai_save_state(ai):
			return false
	return true


func _valid_ai_save_state(ai: Dictionary) -> bool:
	for key in ["faction", "home", "pos", "gold", "wood", "ore", "moves", "xp", "atk", "def"]:
		if typeof(ai.get(key, null)) != TYPE_INT:
			return false
	for key in ["faction"]:
		if int(ai[key]) not in range(4):
			return false
	for key in ["home", "pos"]:
		if int(ai[key]) not in range(W * W):
			return false
	for key in ["gold", "wood", "ore", "moves", "xp", "atk", "def"]:
		if int(ai[key]) < 0:
			return false
	for key in ["army", "towns", "taken", "rare", "traits", "skills"]:
		if not ai.has(key):
			return false
	if not _valid_creature_array(ai.army, 7):
		return false
	if not _valid_int_array(ai.towns, 128, 0, W * W - 1):
		return false
	if not _valid_int_array(ai.taken, 3025, 0, W * W - 1):
		return false
	if not _valid_int_array(ai.rare, 4, 0, 1000000):
		return false
	if not _valid_int_array(ai.traits, 4, 0, 1000000):
		return false
	if not ai.skills is Array or ai.skills.size() > SKILLS.size():
		return false
	for skill in ai.skills:
		if typeof(skill) != TYPE_STRING or not SKILLS.has(String(skill)):
			return false
	for key in [
		"levels", "districts", "built", "reserve", "seen", "known_sites", "known_walls", "known_roads"
	]:
		if not ai.get(key, {}) is Dictionary:
			return false
	if not _valid_creature_counts(ai.get("reserve", {})):
		return false
	for key in ["levels", "districts", "built"]:
		for id in ai[key]:
			if typeof(id) != TYPE_INT or int(id) not in range(W * W):
				return false
			if typeof(ai[key][id]) != TYPE_INT or int(ai[key][id]) < 0:
				return false
	for key in ["seen", "known_walls", "known_roads"]:
		for id in ai[key]:
			if typeof(id) != TYPE_INT or int(id) not in range(W * W):
				return false
			if typeof(ai[key][id]) != TYPE_BOOL:
				return false
	for id in ai.known_sites:
		if typeof(id) != TYPE_INT or int(id) not in range(W * W):
			return false
		var site_state: Variant = ai.known_sites[id]
		if not site_state is Dictionary:
			return false
		if typeof(site_state.get("kind", null)) != TYPE_INT or int(site_state.kind) not in range(19):
			return false
	return true


func _valid_creature_counts(value: Variant) -> bool:
	if not value is Dictionary or value.size() > 64:
		return false
	for unit in value:
		if typeof(unit) != TYPE_STRING or not _valid_creature_array([unit], 1):
			return false
		if typeof(value[unit]) != TYPE_INT or int(value[unit]) < 0:
			return false
	return true


func _as_dict(value: Variant) -> Dictionary:
	return value.duplicate(true) if value is Dictionary else {}


func _valid_int_array(value: Variant, cap: int, minimum: int, maximum: int) -> bool:
	if not value is Array or value.size() > cap:
		return false
	for item in value:
		if typeof(item) != TYPE_INT or int(item) < minimum or int(item) > maximum:
			return false
	return true


func _valid_creature_array(value: Variant, cap: int) -> bool:
	if not value is Array or value.size() > cap:
		return false
	for unit in value:
		if not unit is String or unit.length() != 3 or not String(unit)[0] in "CSBIN":
			return false
		if not String(unit).substr(1).is_valid_int():
			return false
	return true


func _prepare_grid() -> void:
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, W, W)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for i in W * W:
		if (zone(i) == 5 and i not in GATE) or i in state.walls:
			grid.set_point_solid(cell(i))
	for town_id in state.towns:
		var q := zone(town_id)
		var dest: int = MID if q == 4 else BASE[q]
		for step in route(town_id, dest):
			state.roads[step] = true


func route(a: int, b: int) -> Array:
	if b < 0 or b >= W * W or grid.is_point_solid(cell(b)):
		return []
	var result := []
	for p in grid.get_id_path(cell(a), cell(b)).slice(1):
		result.append(p.x + p.y * W)
	return result


func rest() -> void:
	if pending >= 0 or state.is_empty() or not String(state.get("outcome", "")).is_empty():
		return
	if state.army.is_empty():
		state.outcome = "defeat"
		note = "Поражение: герой остался без армии."
		save()
		return
	var before: int = week()
	state.day += 1
	# Выносливость (пул P02): +100 движения в день — активному герою (фл.39).
	state.moves = 900 if knows("endur") else 800
	for h in state.party:
		if h != state.hero:
			state.party[h].moves = 800
	for id in state.taken:
		match state.sites[id]:
			0:
				state.gold += income(state.towns.find(id))
			1:
				state.wood += 1
			2:
				state.ore += 1
			7, 8, 9, 10:
				state.rare[state.sites[id] - 7] += 1
			11:
				state.gold += 100
	if week() > before:
		grow()
		note = "Новая неделя. Запасы пополнены."
	else:
		note = "Новый день. Доход получен."
	_bot_day()
	if pending < 0 and state.army.is_empty():
		state.outcome = "defeat"
		note = "Поражение: армия уничтожена."
	save()


func _bot_day() -> void:
	var enemy: Dictionary = state.get("bot_ai", {})
	if enemy.is_empty() or int(state.get("bot", -1)) < 0 or not battle_content.has("cards"):
		return
	_bot_economy(enemy)
	_bot_develop_and_recruit(enemy)
	_bot_move(enemy)
	state.bot_ai = enemy


func _bot_economy(enemy: Dictionary) -> void:
	for town_id in enemy.towns:
		var tier: int = int(enemy.districts.get(town_id, 0))
		enemy.gold = int(enemy.gold) + [150, 250, 400, 650][tier]
		if "trade" in enemy.skills:
			enemy.gold = int(enemy.gold) + 50
	for site_id in enemy.taken:
		match int(state.sites.get(site_id, -1)):
			1:
				enemy.wood = int(enemy.wood) + 1
			2:
				enemy.ore = int(enemy.ore) + 1
			7, 8, 9, 10:
				var rare: Array = enemy.rare
				rare[int(state.sites[site_id]) - 7] = int(rare[int(state.sites[site_id]) - 7]) + 1
			11:
				enemy.gold = int(enemy.gold) + 100
	if bool(enemy.get("academy_pending", false)) and int(enemy.gold) >= 1000:
		enemy.gold = int(enemy.gold) - 1000
		enemy.atk = int(enemy.atk) + 1
		enemy.def = maxi(0, int(enemy.def) - 1)
		enemy.erase("academy_pending")
	if week() > 1 and posmod(int(state.day) - 1, 7) == 0:
		for town_id in enemy.towns:
			var slots: int = 2 + int(enemy.levels.get(town_id, 0))
			for slot in slots:
				var unit: String = ARMY[int(enemy.faction)][slot]
				enemy.reserve[unit] = int(enemy.reserve.get(unit, 0)) + 1


func _bot_price(enemy: Dictionary, town_id: int, economy: bool, tier: int) -> Array:
	if economy:
		var price_e: Array = price_at(town_id, true, tier)
		return [price_e[0], price_e[1], price_e[2], true]
	var faction_id: int = int(enemy.faction)
	var rare_discount := tier == 2 and int(enemy.rare[faction_id]) > 0
	return [100 if rare_discount else 200, 1, 1, rare_discount]


func _bot_develop_and_recruit(enemy: Dictionary) -> void:
	var home: int = int(enemy.home)
	var cities: Array = [home]
	for town_id in enemy.towns:
		if int(town_id) != home:
			cities.append(int(town_id))
	var did_build := false
	for town_id in cities:
		var level: int = int(enemy.levels.get(town_id, 0))
		if level < 3:
			var cost := _bot_price(enemy, town_id, false, level)
			if int(enemy.gold) < cost[0] or int(enemy.wood) < cost[1] or int(enemy.ore) < cost[2]:
				continue
			enemy.gold = int(enemy.gold) - cost[0]
			enemy.wood = int(enemy.wood) - cost[1]
			enemy.ore = int(enemy.ore) - cost[2]
			if bool(cost[3]):
				enemy.rare[int(enemy.faction)] = int(enemy.rare[int(enemy.faction)]) - 1
			enemy.levels[town_id] = level + 1
			var new_unit: String = ARMY[int(enemy.faction)][2 + level]
			enemy.reserve[new_unit] = int(enemy.reserve.get(new_unit, 0)) + 1
			did_build = true
			break
		var district_level: int = int(enemy.districts.get(town_id, 0))
		if district_level >= 3 or district_level > level:
			continue
		var cost_e: Array = price_at(town_id, true, district_level)
		if int(enemy.gold) < cost_e[0] or int(enemy.wood) < cost_e[1] or int(enemy.ore) < cost_e[2]:
			continue
		enemy.gold = int(enemy.gold) - cost_e[0]
		enemy.wood = int(enemy.wood) - cost_e[1]
		enemy.ore = int(enemy.ore) - cost_e[2]
		enemy.districts[town_id] = district_level + 1
		did_build = true
		break
	# Identical unit price, reserve, and seven-creature cap as player recruitment.
	if not did_build and enemy.army.size() < 7 and int(enemy.gold) >= RECRUIT_COST:
		for town_id in cities:
			var max_slot: int = 2 + int(enemy.levels.get(town_id, 0))
			for slot in max_slot:
				var key: String = ARMY[int(enemy.faction)][slot]
				if int(enemy.reserve.get(key, 0)) <= 0 or key in enemy.army:
					continue
				enemy.reserve[key] = int(enemy.reserve[key]) - 1
				enemy.gold = int(enemy.gold) - RECRUIT_COST
				enemy.army.append(key)
				break
			if enemy.army.size() >= 7 or int(enemy.gold) < RECRUIT_COST:
				break


func _bot_move(enemy: Dictionary) -> void:
	if enemy.army.is_empty():
		return
	_bot_reveal(enemy, int(enemy.pos))
	var task: Dictionary = _bot_choose_task(enemy)
	if task.is_empty():
		return
	var target: int = int(task.target)
	if int(enemy.pos) == target:
		state.bot = target
		pending = target
		state["pending_cost"] = 0
		state["bot_encounter"] = true
		return
	var path: Array = _bot_route(enemy, int(enemy.pos), target)
	if path.is_empty():
		return
	var remaining := 900 if "endur" in enemy.skills else 800
	var steps := 0
	while (
		not path.is_empty() and steps < 200 and remaining > 0
		and String(state.get("outcome", "")).is_empty()
	):
		var next: int = int(path.pop_front())
		if grid.is_point_solid(cell(next)):
			if not enemy.has("known_walls"):
				enemy.known_walls = {}
			enemy.known_walls[next] = true
			enemy.seen[next] = true
			break
		var cost := _bot_step_cost(enemy, next, int(enemy.pos))
		if cost > remaining:
			break
		remaining -= cost
		enemy.moves = remaining
		if next == int(state.pos):
			enemy.pos = next
			state.bot = next
			pending = next
			state["pending_cost"] = 0
			state["bot_encounter"] = true
			return
		if state.guards.has(next):
			var result := _simulate_rules_battle(
				enemy.army, state.guards[next], int(state.day) * 97 + next, enemy
			)
			var enemy_dead: Array = result.get("attacker_dead", [])
			var guard_dead: Array = result.get("defender_dead", [])
			for fallen in enemy_dead:
				enemy.army.erase(fallen)
			if not bool(result.get("won", false)):
				for fallen in guard_dead:
					state.guards[next].erase(fallen)
				enemy.pos = int(enemy.home)
				state.bot = int(enemy.pos)
				return
			state.guards.erase(next)
			_bot_gain_experience(enemy, 50)
		var defended_town: int = state.towns.find(next)
		if (
			defended_town >= 0 and next in state.taken
			and state.get("garrison", {}).get(defended_town, []).size() > 0
		):
			var garrison: Array = state.garrison[defended_town]
			var siege := _simulate_rules_battle(
				enemy.army, garrison, int(state.day) * 193 + next, enemy
			)
			for fallen in siege.get("attacker_dead", []):
				enemy.army.erase(fallen)
			if not bool(siege.won):
				for fallen in siege.get("defender_dead", []):
					garrison.erase(fallen)
				state.garrison[defended_town] = garrison
				enemy.pos = int(enemy.home)
				state.bot = int(enemy.pos)
				return
			state.garrison[defended_town] = []
			_bot_gain_experience(enemy, 50)
		if next in state.sites and next not in enemy.taken:
			_bot_capture_site(enemy, next)
		_bot_reveal(enemy, next)
		enemy.pos = next
		state.bot = next
		steps += 1
		path = _bot_route(enemy, int(enemy.pos), target)


func _bot_route(enemy: Dictionary, from: int, to: int) -> Array:
	# Unknown cells are assumed passable; only walls the AI has seen can block
	# a plan. Physical collision reveals an unseen wall when the bot reaches it.
	if from == to:
		return []
	if from < 0 or to < 0 or from >= W * W or to >= W * W:
		return []
	var walls: Dictionary = enemy.get("known_walls", {})
	if to in walls:
		return []
	var queue: Array[int] = [from]
	var parent: Dictionary = {from: -1}
	var head := 0
	while head < queue.size():
		var current: int = queue[head]
		head += 1
		var origin := cell(current)
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var point: Vector2i = origin + offset
			if point.x < 0 or point.y < 0 or point.x >= W or point.y >= W:
				continue
			var candidate: int = point.x + point.y * W
			if candidate in parent or candidate in walls:
				continue
			if zone(candidate) == 5 and candidate not in GATE:
				continue
			parent[candidate] = current
			if candidate == to:
				var result: Array[int] = []
				var step := to
				while step != from:
					result.append(step)
					step = int(parent[step])
				result.reverse()
				return result
			queue.append(candidate)
	return []


func _bot_choose_task(enemy: Dictionary) -> Dictionary:
	# The active hero is targetable only while its tile is in the AI's own sight.
	# Remembered sites are a snapshot made by _bot_reveal, not live map queries.
	if int(state.pos) in enemy.get("seen", {}):
		return {"type": "hunt_opponent", "target": int(state.pos)}
	var from: int = int(enemy.pos)
	var center_distance: int = absi(cell(from).x - cell(MID).x) + absi(cell(from).y - cell(MID).y)
	var best: Dictionary = {}
	var best_score := 2147483647
	var known_sites: Dictionary = enemy.get("known_sites", {})
	var ids: Array = known_sites.keys()
	ids.sort()
	for value in ids:
		var id := int(value)
		if id in enemy.get("taken", []) or id == from:
			continue
		var path: Array = _bot_route(enemy, from, id)
		if path.is_empty():
			continue
		var kind: int = int(known_sites[value].get("kind", -1))
		var task_type := "collect_resource"
		var priority := 12
		if kind in [0, 3, 5, 12, 13, 14, 15, 16, 17, 18]:
			task_type = "develop"
			priority = 24 if kind == 0 else 15
		var score: int = path.size() * 10 - priority
		if score < best_score:
			best_score = score
			best = {"type": task_type, "target": id}
	# Explore the edge of known territory. Centerward frontiers are also the
	# no-cheat opponent-search plan; no player coordinates are consulted.
	var frontier: Dictionary = {}
	var seen: Dictionary = enemy.get("seen", {})
	for visible_value in seen:
		var visible_id := int(visible_value)
		var origin := cell(visible_id)
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var point: Vector2i = origin + offset
			if point.x < 0 or point.y < 0 or point.x >= W or point.y >= W:
				continue
			var candidate: int = point.x + point.y * W
			if candidate in seen or (zone(candidate) == 5 and candidate not in GATE):
				continue
			frontier[candidate] = true
	var frontier_ids: Array = frontier.keys()
	frontier_ids.sort()
	for value in frontier_ids:
		var id := int(value)
		var path: Array = _bot_route(enemy, from, id)
		if path.is_empty():
			continue
		var distance_to_center: int = absi(cell(id).x - cell(MID).x) + absi(cell(id).y - cell(MID).y)
		var backtrack: int = maxi(0, distance_to_center - center_distance)
		var task_type := "search_opponent" if distance_to_center < center_distance else "scout"
		var score: int = path.size() * 10 + backtrack * 2 - (8 if task_type == "search_opponent" else 0)
		if score < best_score:
			best_score = score
			best = {"type": task_type, "target": id}
	return best


func _bot_reveal(enemy: Dictionary, position: int) -> void:
	if not enemy.has("seen"):
		enemy.seen = {}
	if not enemy.has("known_sites"):
		enemy.known_sites = {}
	if not enemy.has("known_walls"):
		enemy.known_walls = {}
	if not enemy.has("known_roads"):
		enemy.known_roads = {}
	var radius := 4 if "vision" in enemy.skills else 3
	var center := cell(position)
	for x in range(maxi(0, center.x - radius), mini(W, center.x + radius + 1)):
		for y in range(maxi(0, center.y - radius), mini(W, center.y + radius + 1)):
			if center.distance_squared_to(Vector2i(x, y)) <= radius * radius + 1:
				var visible_id: int = x + y * W
				enemy.seen[visible_id] = true
				if state.walls.has(visible_id):
					enemy.known_walls[visible_id] = true
				if state.roads.has(visible_id):
					enemy.known_roads[visible_id] = true
				if state.sites.has(visible_id):
					enemy.known_sites[visible_id] = {"kind": int(state.sites[visible_id])}


func _bot_gain_experience(enemy: Dictionary, amount: int) -> void:
	var old_xp: int = int(enemy.xp)
	var new_xp: int = old_xp + amount
	enemy.xp = new_xp
	var level_gains: int = new_xp / 100 - old_xp / 100
	enemy.atk = int(enemy.atk) + level_gains


func _bot_step_cost(enemy: Dictionary, step: int, previous: int) -> int:
	var base: int = 141 if cell(step).distance_squared_to(cell(previous)) == 2 else 100
	if step in enemy.get("known_roads", {}):
		return base / 2
	var army: Array = enemy.army
	var foreign := 0
	for unit in army:
		if native_zone(String(unit)) != zone(step):
			foreign += 1
	var cost := base * (2 * army.size() + foreign) / (2 * army.size()) if foreign > 0 else base
	if "path" in enemy.skills:
		cost = cost * 3 / 4
	return cost


func _bot_capture_site(enemy: Dictionary, id: int) -> void:
	# Map sites are exclusive holdings: AI gains are never layered on top of
	# player income from the same captured mine/town.
	state.taken.erase(id)
	enemy.taken.append(id)
	var kind: int = int(state.sites[id])
	match kind:
		0:
			if id not in enemy.towns:
				enemy.towns.append(id)
				enemy.levels[id] = 0
			state.taken.erase(id)
			var town_index: int = state.towns.find(id)
			if town_index >= 0:
				state.factions[town_index] = int(enemy.faction)
				if not enemy.has("levels"):
					enemy.levels = {}
				if not enemy.has("districts"):
					enemy.districts = {}
				if not enemy.has("built"):
					enemy.built = {}
				enemy.levels[id] = int(state.levels[town_index])
				enemy.districts[id] = int(state.get("districts", {}).get(town_index, 0))
				enemy.built[id] = int(state.get("built", {}).get(id, 0))
			if state.has("guards"):
				state.guards.erase(id)
		1:
			enemy.wood = int(enemy.wood) + 3
		2:
			enemy.ore = int(enemy.ore) + 3
		3:
			enemy.traits[3] = int(enemy.traits[3]) + 1
		4:
			enemy.gold = int(enemy.gold) + 350
		5:
			var relic: int = int(state.loot.get(id, 0))
			var relic_value: int = int(state.values.get(id, 0))
			enemy.traits[relic] = int(enemy.traits[relic]) + (2 if relic_value >= 25000 else 1)
		6:
			enemy.gold = int(enemy.gold) + maxi(25, roundi(float(state.values.get(id, 5000)) / 50.0))
		11:
			enemy.gold = int(enemy.gold) + 100
		12:
			enemy.atk = int(enemy.atk) + 2
		13:
			enemy.def = int(enemy.def) + 1
		15:
			if int(enemy.gold) >= 1000:
				enemy.gold = int(enemy.gold) - 1000
				enemy.atk = int(enemy.atk) + 1
				enemy.def = maxi(0, int(enemy.def) - 1)
			else:
				enemy.academy_pending = true
		16:
			enemy.atk = int(enemy.atk) + 1
		17:
			var bank: String = ARMY[int(enemy.faction)][3]
			for copy in 2:
				if enemy.army.size() < 7:
					enemy.army.append(bank)
				else:
					enemy.reserve[bank] = int(enemy.reserve.get(bank, 0)) + 1
		18:
			pass


func _simulate_rules_battle(
	attacker: Array, defender: Array, seed_value: int, attacker_hero: Dictionary
) -> Dictionary:
	if battle_content.is_empty() or attacker.is_empty() or defender.is_empty():
		return {"won": false, "attacker_dead": attacker.duplicate(), "defender_dead": []}
	var content: Dictionary = battle_content.duplicate(true)
	for key in content.cards:
		var card: Dictionary = content.cards[key]
		if int(card.get("hp", 0)) > 0:
			card.cost = ceili(float(card.cost) / 2.0)
			card.hp = 7 + 2 * int(card.hp)
			card.atk = maxi(2, int(card.atk))
	RulesBook.install(content)
	var level := 7
	content.stages[level][4] = " ".join(defender + ["SP01", "SP06", "SP02"])
	var rules = BattleRules.new(
		content, seed_value, level, 0, attacker + ["SP02", "SP06", "SP01"]
	)
	for side_id in 2:
		var side: Dictionary = rules.sides[side_id]
		var team: Array = attacker if side_id == 0 else defender
		side.roster = team.duplicate()
		side.hand = team.duplicate() + ["SP02", "SP06", "SP01"]
		side.deployed = true
	rules.started = true
	rules.round_limit = 80
	rules.traits = attacker_hero.get("traits", [0, 0, 0, 0]).duplicate()
	rules.hero_atk = int(attacker_hero.get("atk", 0))
	rules.hero_def = int(attacker_hero.get("def", 0))
	var loops := 0
	while rules.winner == -1 and loops < 2400:
		rules.bot()
		loops += 1
	var attacker_dead: Array = rules.sides[0].discard.duplicate()
	var defender_dead: Array = rules.sides[1].discard.duplicate()
	return {
		"won": rules.winner == 0,
		"attacker_dead": attacker_dead,
		"defender_dead": defender_dead,
		"steps": loops
	}


func owns(q: int) -> bool:
	return q >= 0 and q < state.towns.size() and state.towns[q] in state.taken


func district(q: int) -> int:
	return state.get("districts", {}).get(q, 0)


func income(q: int) -> int:
	# Торговля (пул P02): +50 золота в день.
	return [150, 250, 400, 650][district(q)] + (50 if knows("trade") else 0)


func price(q: int, economy: bool) -> Array:
	var tier: int = district(q) if economy else int(state.levels[q])
	return price_at(q, economy, tier)


func price_at(q: int, economy: bool, tier: int) -> Array:
	if economy:
		return [[250, 2, 0], [400, 1, 2], [650, 3, 3]][tier]
	return [100 if tier == 2 and state.rare[faction(q)] > 0 else 200, 1, 1]


func build_preview(q: int, economy: bool, index: int) -> Dictionary:
	# Read-only adapter for the existing two upgrade chains; never calls build or RNG.
	var result := {"built": false, "next": false, "cost": [], "reasons": []}
	if not owns(q) or index < 0 or index >= (3 if economy else 5):
		result.reasons.append("Город или здание недоступны")
		return result
	var tier: int = district(q) if economy else int(state.levels[q])
	var next_index: int = tier if economy else tier + 2
	result.built = index < next_index
	result.next = index == next_index and tier < 3
	if result.built:
		return result
	if not result.next:
		result.reasons.append("Сначала постройте предыдущую ступень")
	if pending >= 0:
		result.reasons.append("Сначала завершите встречу")
	if int(state.built.get(q, 0)) == int(state.day):
		result.reasons.append("Лимит строительства на сегодня исчерпан")
	if economy and index > int(state.levels[q]):
		result.reasons.append("Нужен военный квартал уровня %d" % index)
	var building_tier := index if economy else index - 2
	result.cost = price_at(q, economy, building_tier)
	var names := ["Золото", "Дерево", "Руда"]
	var amounts: Array = [state.gold, state.wood, state.ore]
	for i in 3:
		if int(amounts[i]) < int(result.cost[i]):
			result.reasons.append("%s: не хватает %d" % [names[i], result.cost[i] - amounts[i]])
	return result


func build(target: int = -1, economy := false) -> void:
	var q := town() if target == -1 else target
	if not owns(q) or pending >= 0:
		return
	var tier: int = district(q) if economy else state.levels[q]
	if tier >= 3:
		return
	if state.built.get(q, 0) == state.day:
		note = "Сегодня здесь уже строили."
		return
	if economy and tier > state.levels[q]:
		note = "Сначала улучшите военный квартал."
		return
	var cost := price(q, economy)
	if state.gold < cost[0] or state.wood < cost[1] or state.ore < cost[2]:
		note = "Не хватает ресурсов."
		return
	state.gold -= cost[0]
	state.wood -= cost[1]
	state.ore -= cost[2]
	state.built[q] = state.day
	if economy:
		if not state.has("districts"):
			state.districts = {}
		state.districts[q] = tier + 1
		note = "Доход: %d золота в день." % income(q)
	else:
		if cost[0] == 100:
			state.rare[faction(q)] -= 1
		var slot: int = 2 + state.levels[q]
		state.levels[q] += 1
		# H19: новое жилище сразу даёт прирост (+1 в запас).
		if not state.has("reserve"):
			state.reserve = {}
		var rk: String = ARMY[faction(q)][slot]
		state.reserve[rk] = int(state.reserve.get(rk, 0)) + 1
		note = "Открыто новое жилище."
	save()


func week() -> int:
	return 1 + floori((state.day - 1) / 7.0)


func grow() -> void:
	# H19 (кодекс-H19, чат 18.12): недельный прирост пополняет запас —
	# +1 за каждое жилище каждого своего замка; запас накапливается.
	if not state.has("reserve"):
		state.reserve = {}
	for q in state.towns.size():
		if not owns(q):
			continue
		var squad: Array = ARMY[faction(q)]
		for i in 2 + int(state.levels[q]):
			var k: String = squad[i]
			state.reserve[k] = int(state.reserve.get(k, 0)) + 1
	# H20 (чат 17.12): внешние жилища — собственный пул, +1 в неделю;
	# на городской прирост не влияет.
	if not state.has("ext_reserve"):
		state.ext_reserve = {}
	for id in state.sites:
		if int(state.sites[id]) == 18 and id in state.taken:
			var ek := ext_unit()
			var ep: Dictionary = state.ext_reserve.get(id, {})
			ep[ek] = int(ep.get(ek, 0)) + 1
			state.ext_reserve[id] = ep


func hero_level() -> int:
	# §3 P01: уровень = 1 + xp/100; xp/атака/защита живут в матче (чат 18.12).
	return 1 + int(state.get("xp", 0)) / 100


func grant_xp(n: int) -> int:
	# Опыт героя — только внутри матча (§1, чат 18.12). За уровень — выбор
	# «+1 атака / +1 защита» (п.27 аудита: заменяет случайный бросок) плюс
	# выбор навыка (P02/H38). Возвращает прибавку эха (профиль).
	var old: int = int(state.get("xp", 0))
	var fresh: int = old + n
	state.xp = fresh
	var ups: int = fresh / 100 - old / 100
	if ups > 0:
		state.pending_stats = int(state.get("pending_stats", 0)) + ups
		state.pending_levels = int(state.get("pending_levels", 0)) + ups
		note = "Новый уровень! Выберите усиление."
		_fill_offer()
	var echo := 10 if old % 100 + n >= 100 else 0
	save()
	return echo


func pick_stat(id: String) -> bool:
	# П.27 (аудит заглушек): за уровень игрок выбирает +1 атака или +1
	# защита; без pending_stats или с чужим ключом — отказ.
	if int(state.get("pending_stats", 0)) <= 0:
		return false
	if id != "atk" and id != "def":
		return false
	state[id] = int(state.get(id, 0)) + 1
	state.pending_stats = int(state.get("pending_stats", 0)) - 1
	note = "Атака +1." if id == "atk" else "Защита +1."
	save()
	return true


func knows(id: String) -> bool:
	# Навык есть у активного героя (сброса нет — кодекс-H06).
	return id in state.get("skills", [])


func _roll_skills(count: int) -> Array:
	# P02: стартовые навыки — случайные и разные (ответы-P02).
	var pool: Array = SKILLS.keys()
	_shuffle(pool)
	return pool.slice(0, count)


func _fill_offer() -> void:
	# Два случайных навыка из пула, которых ещё нет; пул исчерпан —
	# уровень проходит без навыка (фл.38).
	if int(state.get("pending_levels", 0)) <= 0:
		return
	var avail: Array = []
	for id in SKILLS:
		if id not in state.get("skills", []):
			avail.append(id)
	if avail.is_empty():
		state.pending_levels = 0
		state.level_offer = []
		return
	_shuffle(avail)
	state.level_offer = avail.slice(0, mini(2, avail.size()))


func pick_skill(id: String) -> bool:
	# H38: выбор одного из двух предложенных навыков; сброса нет (H06).
	if id not in state.get("level_offer", []):
		return false
	var owned: Array = state.get("skills", [])
	owned.append(id)
	state.skills = owned
	state.pending_levels = int(state.get("pending_levels", 0)) - 1
	state.level_offer = []
	_fill_offer()
	note = "Новый навык: %s." % String(SKILLS.get(id, [id])[0])
	save()
	return true


func recruit_status(q: int, i: int) -> String:
	if not owns(q) or pending >= 0 or i < 0:
		return "Недоступно"
	if i >= ARMY[faction(q)].size():
		return "Недоступно"
	if state.day < int(state.get("hire_from", {}).get(state.towns[q], 0)):
		return "Найм со следующего дня"
	if i >= 2 + state.levels[q]:
		return "Нужно построить жилище"
	var k: String = ARMY[faction(q)][i]
	var reserve: Array = state.get("garrison", {}).get(q, [])
	if k in reserve:
		return "В гарнизоне"
	# Чат 19.12: вне зависимости от того, где стоит герой, боец отряда не
	# покупается второй раз — иначе наём в удалённый гарнизон клал бойца
	# в оба списка сразу (перенос после этого молча не работал).
	if k in state.army:
		return "В отряде"
	if int(state.get("reserve", {}).get(k, 0)) <= 0:
		return "Нет запаса — пополнение в понедельник"
	if state.gold < RECRUIT_COST:
		return "Недостаточно золота"
	if (q != town() or state.army.size() >= 7) and reserve.size() >= 7:
		return "Гарнизон заполнен"
	return ""


func hire(i: int, target: int = -1) -> void:
	var q := town() if target == -1 else target
	note = recruit_status(q, i)
	if not note.is_empty():
		return
	var k: String = ARMY[faction(q)][i]
	if not state.has("reserve"):
		state.reserve = {}
	state.reserve[k] = int(state.reserve.get(k, 0)) - 1
	if q == town() and state.army.size() < 7:
		state.army.append(k)
		note = "Боец принят в отряд."
	else:
		if not state.has("garrison"):
			state.garrison = {}
		if not state.garrison.has(q):
			state.garrison[q] = []
		state.garrison[q].append(k)
		note = "Боец в гарнизоне."
	state.gold -= RECRUIT_COST
	save()


func ext_unit() -> String:
	# H20 (чат 17.12): фракция домашнего замка, первый слот жилища (фл.42).
	return ARMY[faction(state.home)][2]


func ext_status(id: int) -> String:
	# H20: наём только на месте (маршрут и контроль); со следующего дня.
	if pending >= 0 or id not in state.taken or int(state.sites.get(id, -1)) != 18:
		return "Недоступно"
	if state.pos != id:
		return "Недоступно"
	if state.day < int(state.get("hire_from", {}).get(id, 0)):
		return "Найм со следующего дня"
	var k := ext_unit()
	if int(state.get("ext_reserve", {}).get(id, {}).get(k, 0)) <= 0:
		return "Нет запаса — пополнение в понедельник"
	# Чат 19.12: боец уже в отряде — не покупаем второй раз (иначе наём при
	# полном отряде класть его и в гарнизон, и в отряд сразу). После запаса:
	# «нет запаса» важнее для чатов/проверок.
	if k in state.army:
		return "В отряде"
	if state.gold < 150:
		return "Недостаточно золота"
	if state.army.size() < 7:
		return ""
	var gar: Array = state.get("garrison", {}).get(state.home, [])
	if gar.size() >= 7:
		return "Гарнизон заполнен"
	return ""


func ext_hire(id: int) -> void:
	note = ext_status(id)
	if not note.is_empty():
		return
	var k := ext_unit()
	if not state.has("ext_reserve"):
		state.ext_reserve = {}
	var pool: Dictionary = state.ext_reserve.get(id, {})
	pool[k] = int(pool.get(k, 0)) - 1
	state.ext_reserve[id] = pool
	state.gold -= 150
	if state.army.size() < 7:
		state.army.append(k)
		note = "Боец принят в отряд."
	else:
		if not state.has("garrison"):
			state.garrison = {}
		if not state.garrison.has(state.home):
			state.garrison[state.home] = []
		state.garrison[state.home].append(k)
		note = "Боец в гарнизоне."
	save()


func select(h: int) -> void:
	if h == state.hero or pending >= 0:
		return
	if h not in state.party:
		# H11 (чат 18.12): каждый новый герой — фиксированные 2500 золота.
		if town() < 0 or state.gold < 2500:
			note = "Таверна: нужен замок и 2500 золота."
			return
		state.gold -= 2500
		state.party[h] = {
			"pos": state.pos, "moves": 800, "army": [], "traits": [0, 0, 0, 0],
			"skills": _roll_skills(2)
		}
	state.party[state.hero] = {
		"pos": state.pos,
		"moves": state.moves,
		"army": state.army,
		"traits": state.traits,
		"xp": int(state.get("xp", 0)),
		"atk": int(state.get("atk", 0)),
		"def": int(state.get("def", 0)),
		"skills": state.get("skills", [])
	}
	state.hero = h
	state.merge(state.party[h], true)
	state.xp = int(state.party[h].get("xp", 0))
	state.atk = int(state.party[h].get("atk", 0))
	state.def = int(state.party[h].get("def", 0))
	state.skills = state.party[h].get("skills", [])
	note = "Наймите отряд в замке." if state.army.is_empty() else "Герой выбран."
	save()


func dismiss(h: int) -> void:
	# H11 (чат 18.12): увольнение в окне героя — армия и артефакты героя
	# теряются (аналог HoMM3); последнего героя уволить нельзя.
	if pending >= 0 or h not in state.party or state.party.size() <= 1:
		return
	state.party.erase(h)
	if state.hero == h:
		var nh: int = int(state.party.keys()[0])
		state.hero = nh
		state.merge(state.party[nh], true)
		state.xp = int(state.party[nh].get("xp", 0))
		state.atk = int(state.party[nh].get("atk", 0))
		state.def = int(state.party[nh].get("def", 0))
		state.skills = state.party[nh].get("skills", [])
	note = "Герой уволен. Армия и артефакты потеряны."
	save()


func native_zone(key: String) -> int:
	# Фракционная земля бойца: C→0, S→1, B→2, I→3; центр (4) чуж всем.
	if key.is_empty():
		return -1
	match key[0]:
		"C":
			return 0
		"S":
			return 1
		"B":
			return 2
		"I":
			return 3
	return -1


func step_cost(step: int, prev: int) -> int:
	# H08/H09/MQ05 (чат 18.12): направление (диагональ ×1.41), дорога −50%;
	# чужая зона — трудный грунт: база × (1 + 0.5 × доля чужих бойцов).
	# Навык «Поиск пути» (пул P02, §14.9): шаг без дороги −25% (фл.37).
	var base: int = 141 if cell(step).distance_squared_to(cell(prev)) == 2 else 100
	if step in state.roads:
		return base / 2
	var cost: int = base
	var total: int = state.army.size()
	if total > 0:
		var z: int = zone(step)
		var foreign := 0
		for key in state.army:
			if native_zone(String(key)) != z:
				foreign += 1
		if foreign > 0:
			cost = base * (2 * total + foreign) / (2 * total)
	if knows("path"):
		cost = cost * 3 / 4
	return cost


func move(id: int) -> void:
	if (
		pending >= 0 or not String(state.get("outcome", "")).is_empty()
		or id not in state.seen
	):
		return
	note = ""
	for step in route(state.pos, id):
		var cost := step_cost(step, state.pos)
		if state.moves < cost:
			note = "Завершите день для продолжения пути."
			break
		if step in state.guards or step == state.bot:
			if state.army.is_empty():
				note = "Сначала наймите бойцов."
				break
			pending = step
			state.moves -= cost
			state["pending_cost"] = cost  # возврат при отмене (§9 «может отменить»)
			break
		state.moves -= cost
		arrive(step)
	save()


func reveal(id: int) -> void:
	# Зоркость (пул P02): радиус разведки 3 → 4 (граница r²+1).
	var rad: int = 4 if knows("vision") else 3
	var c := cell(id)
	for x in range(maxi(0, c.x - rad), mini(W, c.x + rad + 1)):
		for y in range(maxi(0, c.y - rad), mini(W, c.y + rad + 1)):
			if c.distance_squared_to(Vector2i(x, y)) <= rad * rad + 1:
				state.seen[x + y * W] = true


func arrive(id: int) -> void:
	reveal(id)
	state.pos = id
	if state.has("bot_ai"):
		state.bot_ai.taken.erase(id)
	# H12 (кодекс-H12): встреча с другим героем партии — обмен войсками и
	# артефактами; очки движения не передаются. Шаг на клетку встречного.
	state["meet"] = -1
	for h in state.party:
		if h != state.hero and int(state.party[h].get("pos", -1)) == id:
			state["meet"] = int(h)
			note = "Встреча с героем — обмен возможен."
			break
	if id in state.taken or id not in state.sites:
		return
	state.taken.append(id)
	var n: int = state.loot.get(id, 0)
	match state.sites[id]:
		0:
			# Enemy castles change owner exactly once when the player occupies them.
			var town_index: int = state.towns.find(id)
			if town_index >= 0:
				state.factions[town_index] = int(state.home)
				var bot_ai: Dictionary = state.get("bot_ai", {})
				var bot_towns: Array = bot_ai.get("towns", [])
				bot_towns.erase(id)
				bot_ai.towns = bot_towns
				if state.has("bot_ai"):
					state.bot_ai = bot_ai
				var bot_levels: Dictionary = bot_ai.get("levels", {})
				state.levels[town_index] = int(bot_levels.get(id, state.levels[town_index]))
				var districts: Dictionary = state.get("districts", {})
				var bot_districts: Dictionary = bot_ai.get("districts", {})
				districts[town_index] = int(bot_districts.get(id, districts.get(town_index, 0)))
				state.districts = districts
				if not state.has("built"):
					state.built = {}
				state.built[id] = state.day
				# MQ03: city upgrades change owner; recruitment waits until tomorrow.
				# Weekly reserve accrual then follows the new town faction normally.
			if not state.has("hire_from"):
				state.hire_from = {}
			state.hire_from[id] = state.day + 1
			note = "Замок захвачен. Найм — со следующего дня."
		1:
			state.wood += 3
			note = "Лесопилка: +3 дерева."
		2:
			state.ore += 3
			note = "Рудник: +3 руды."
		3:
			state.traits[3] += 1
			note = "Знание +1."
		4:
			state.gold += 350
			note = "Проход открыт."
		5:
			state.traits[n] += 2 if state.get("values", {}).get(id, 0) >= 25000 else 1
			note = RELICS[n]
		6:
			var amount: int = maxi(25, roundi(state.get("values", {}).get(id, 5000) / 50.0))
			state.gold += amount
			note = "Золото +%d" % amount
		12:
			# Арена (§2/MQ01): +2 Атака ИЛИ +2 Защита — выбор на плашке.
			state["arena_pending"] = id
			note = "Арена: выберите атаку или защиту."
		13:
			state["def"] = int(state.get("def", 0)) + 1
			note = "Башня Малрина: Защита +1."
		14:
			if hero_level() > 10:
				state["atk"] = int(state.get("atk", 0)) + 2
				state["def"] = int(state.get("def", 0)) + 2
				note = "Библиотека: Атака +2, Защита +2."
			else:
				state.taken.erase(id)
				note = "Библиотека: нужен уровень выше 10."
		15:
			state["academy_pending"] = id
			note = "Военная академия: +1 атака и −1 защита (или наоборот) за 1000."
		16:
			state["atk"] = int(state.get("atk", 0)) + 1
			note = "Лагерь наёмников: Атака +1."
		17:
			# MQ06 (чат 18.12): охрана побеждена — два бойца фракции зоны
			# (слот3) в отряд, иначе в гарнизон домашнего замка. Чат 19.12:
			# боец не должен попасть в отряд И гарнизон сразу (иначе перенос
			# молча не работает) и не дублируется в гарнизоне.
			var got := 0
			var bank: String = ARMY[zone(id)][3]
			var home_gq: int = int(state.get("home", -1))
			var home_gar: Array = (
				state.get("garrison", {}).get(home_gq, []) if home_gq >= 0 else []
			)
			for slot in 2:
				if state.army.size() < 7 and bank not in home_gar:
					state.army.append(bank)
					got += 1
				elif home_gq >= 0:
					if not state.has("garrison"):
						state.garrison = {}
					var gq: int = home_gq
					if not state.garrison.has(gq):
						state.garrison[gq] = []
					var gar: Array = state.garrison[gq]
					# Чат 19.12 (возврат к правилу MQ06): отряд полон — обе
					# копии банка идут в гарнизон (P-кейс ждёт size==2);
					# перенос-дедуп в station() чинит «в обоих списках».
					if gar.size() < 7:
						gar.append(bank)
						got += 1
			if got > 0:
				note = "Банк существ: +%d бойца." % got
			else:
				note = "Банк взят, но отряд и гарнизон полны."
		18:
			# H20 (чат 17.12): внешнее жилище захвачено — контроль и свой
			# пул; наём со следующего дня (правило MQ03 как у замков).
			if not state.has("ext_reserve"):
				state.ext_reserve = {}
			if not state.has("hire_from"):
				state.hire_from = {}
			state.hire_from[id] = state.day + 1
			note = "Внешнее жилище захвачено. Найм — со следующего дня."


func resolve(won: bool, dead: Array = [], foe_dead: Array = []) -> void:
	if pending < 0 or not String(state.get("outcome", "")).is_empty():
		return
	for key in dead:
		state.army.erase(key)
	var id := pending
	pending = -1
	active_battle_token = ""
	state["pending_cost"] = 0
	state.erase("bot_encounter")
	if won:
		if id == state.bot:
			state.bot = -1
			state.bot_ai.defeated = true
			state.guards.erase(id)
			arrive(id)
			var town_index: int = state.towns.find(id)
			if town_index >= 0:
				state.factions[town_index] = int(state.home)
				state.bot_ai.towns.erase(id)
			state.outcome = "victory"
			note = "Победа! Герой противника разбит."
		else:
			state.guards.erase(id)
			arrive(id)
	else:
		# Neutral garrisons retain casualties between attempts.
		if id != state.bot and id in state.guards:
			for key in foe_dead:
				state.guards[id].erase(key)
			if state.guards[id].is_empty():
				state.guards.erase(id)
		elif id == state.bot:
			for key in foe_dead:
				state.bot_ai.army.erase(key)
		state.pos = BASE[state.home]
		note = "Отступление. Погибших можно нанять в замке."
	if state.army.is_empty() and String(state.get("outcome", "")).is_empty():
		state.outcome = "defeat"
		note = "Поражение: армия уничтожена."
	save()


func cancel() -> void:
	# §9 «может отменить» (чат 18.12, кнопка на мире): подход отменяется,
	# потраченный шаг возвращается.
	if pending < 0:
		return
	pending = -1
	active_battle_token = ""
	state["moves"] = int(state.moves) + int(state.get("pending_cost", 0))
	state["pending_cost"] = 0
	note = "Подход отменён."
	save()


func apply_arena(stat: int) -> void:
	# Арена (§2/MQ01): +2 Атака ИЛИ +2 Защита — выбор игрока, навсегда.
	if int(state.get("arena_pending", -1)) < 0:
		return
	state["atk"] = int(state.get("atk", 0)) + (2 if stat == 0 else 0)
	state["def"] = int(state.get("def", 0)) + (2 if stat == 1 else 0)
	state["arena_pending"] = -1
	note = "Арена: Атака +2." if stat == 0 else "Арена: Защита +2."
	save()


func apply_academy(dir: int) -> void:
	# Военная академия (§2/MQ01): +1/−1 за 1000 золота; направление
	# выбирает игрок (интерпретация «+1/−1», §14).
	if int(state.get("academy_pending", -1)) < 0:
		return
	if state.gold < 1000:
		note = "Военной академии: нужно 1000 золота."
		return
	state.gold -= 1000
	if dir == 0:
		state["atk"] = int(state.get("atk", 0)) + 1
		state["def"] = maxi(0, int(state.get("def", 0)) - 1)
		note = "Академия: Атака +1, Защита −1."
	else:
		state["def"] = int(state.get("def", 0)) + 1
		state["atk"] = maxi(0, int(state.get("atk", 0)) - 1)
		note = "Академия: Защита +1, Атака −1."
	state["academy_pending"] = -1
	save()


func exchange(to_other: bool, index: int) -> void:
	# H12: передача одного бойца активного героя ↔ встречного (лимит 7).
	var h: int = int(state.get("meet", -1))
	if h < 0 or h not in state.party:
		return
	if not state.party[h].has("army"):
		state.party[h]["army"] = []
	var mine: Array = state.army
	var theirs: Array = state.party[h]["army"]
	if to_other:
		if index < 0 or index >= mine.size() or theirs.size() >= 7:
			return
		theirs.append(mine[index])
		mine.remove_at(index)
	else:
		if index < 0 or index >= theirs.size() or mine.size() >= 7:
			return
		mine.append(theirs[index])
		theirs.remove_at(index)
	note = "Обмен завершён."
	save()


func exchange_relic(slot: int, to_other: bool) -> void:
	# H12: артефакты (реликты-черты) — по одному за передачу.
	var h: int = int(state.get("meet", -1))
	if h < 0 or h not in state.party or slot < 0 or slot > 3:
		return
	if not state.party[h].has("traits"):
		state.party[h]["traits"] = [0, 0, 0, 0]
	var mine: Array = state.traits
	var theirs: Array = state.party[h]["traits"]
	if to_other:
		if int(mine[slot]) <= 0:
			return
		mine[slot] = int(mine[slot]) - 1
		theirs[slot] = int(theirs[slot]) + 1
	else:
		if int(theirs[slot]) <= 0:
			return
		theirs[slot] = int(theirs[slot]) - 1
		mine[slot] = int(mine[slot]) + 1
	note = "Обмен завершён."
	save()


func meet_done() -> void:
	state["meet"] = -1
	save()


## Snapshot the actual map armies; no battle state or save is modified here.
func battle_request(db: Dictionary) -> Dictionary:
	if pending < 0 or state.is_empty() or state.get("army", []).is_empty():
		return {}
	if pending != state.get("bot", -1) and not state.get("guards", {}).has(pending):
		return {}
	var f: int = int(state.get("bot_f", -1))
	if pending == state.bot and f not in range(ARMY.size()):
		return {}
	var foes: Array = (
		state.bot_ai.get("army", ARMY[f]).duplicate()
		if pending == state.bot else state.guards[pending].duplicate()
	)
	if pending == state.bot and foes.is_empty():
		return {}
	var allies: Array = state.army.duplicate()
	var enemy_modifiers: Dictionary = {
		"traits": [0, 0, 0, 0], "atk": 0, "def": 0
	}
	if pending == state.bot:
		enemy_modifiers = {
			"traits": state.get("bot_ai", {}).get("traits", [0, 0, 0, 0]).duplicate(),
			"atk": int(state.get("bot_ai", {}).get("atk", 0)),
			"def": int(state.get("bot_ai", {}).get("def", 0)),
		}
	if allies.size() > 7 or foes.is_empty() or foes.size() > 7:
		return {}
	for key in allies + foes:
		if not db.get("cards", {}).has(key) or int(db.cards[key].get("hp", 0)) <= 0:
			return {}
	return {
		"encounter_id": pending, "hero": int(state.hero), "day": int(state.day),
		"player_army": allies, "enemy_army": foes, "bot": pending == state.bot,
		"world_position": int(state.pos),
		"battle_type": "HERO_VS_HERO" if pending == state.bot else "HERO_VS_NEUTRAL",
		"terrain_id": zone(pending), "battle_seed": int(state.day) * 31 + pending,
		"hero_modifiers": {
			"traits": state.traits.duplicate(), "atk": int(state.get("atk", 0)),
			"def": int(state.get("def", 0)),
		},
		"enemy_modifiers": enemy_modifiers,
	}


## Runtime-only ticket: no save format change. A pending map encounter can
## resume after reload, but an old in-memory battle result cannot resolve it.
func begin_battle_request(db: Dictionary) -> Dictionary:
	if not active_battle_token.is_empty():
		return {}
	var request := battle_request(db)
	if request.is_empty():
		return {}
	battle_serial += 1
	active_battle_token = "%d:%d:%d" % [int(state.day), pending, battle_serial]
	request["battle_id"] = active_battle_token
	return request


func abandon_battle_request(request: Dictionary) -> void:
	if not active_battle_token.is_empty() and request.get("battle_id", "") == active_battle_token:
		active_battle_token = ""


## Match the result to the same pending encounter and hero before mutating the map.
func apply_battle_result(request: Dictionary, result: Dictionary) -> bool:
	if request.is_empty() or pending < 0 or int(request.get("encounter_id", -1)) != pending:
		return false
	if active_battle_token.is_empty() or request.get("battle_id", "") != active_battle_token:
		return false
	if int(request.get("hero", -1)) != int(state.get("hero", -2)):
		return false
	if request.get("player_army", []) != state.get("army", []):
		return false
	if int(request.get("day", -1)) != int(state.get("day", -2)):
		return false
	if int(request.get("world_position", -1)) != int(state.get("pos", -2)):
		return false
	if (
		not bool(request.get("bot", false))
		and request.get("enemy_army", []) != state.get("guards", {}).get(pending, [])
	):
		return false
	var dead: Array = result.get("player_casualties", [])
	var foe_dead: Array = result.get("enemy_casualties", [])
	# Reject impossible losses, including repeated keys beyond their actual count.
	for pair in [[dead, request.player_army], [foe_dead, request.enemy_army]]:
		var available: Array = pair[1].duplicate()
		for key in pair[0]:
			if key not in available:
				return false
			available.erase(key)
	if typeof(result.get("won")) != TYPE_BOOL:
		return false
	resolve(bool(result.won), dead, foe_dead)
	return true


## Reuse JCK and its real battle UI; route armies must not be deduplicated by
## the collection/deck roster helper (map armies can legitimately contain copies).
func encounter(db: Dictionary, request: Dictionary = {}):
	if request.is_empty():
		request = battle_request(db)
	if request.is_empty() or int(request.get("encounter_id", -1)) != pending:
		return null
	var level := 7 if request.bot else 1 + mini(3, zone(pending))
	var content := db.duplicate(true)
	RulesBook.install(content)
	var troops: Array = request.enemy_army.duplicate()
	content.stages[level][4] = " ".join(troops + ["SP01", "SP06", "SP02", "SP03", "SP04"])
	var rival: String = "Соперник"
	var bh: int = int(state.get("bot_hero", -1))
	if request.bot and bh in range(3):
		var names: Array = db.get("heroes", [])
		if bh in range(names.size()):
			rival = String(names[bh])
	content.stages[level][0] = rival if request.bot else "Охрана"
	var game := BattleRules.new(
		content, int(request.battle_seed), level, int(request.hero),
		request.player_army + ["SP02", "SP06", "SP01", "SP03", "SP04"]
	)
	for side_id in 2:
		var side: Dictionary = game.sides[side_id]
		var support_instances: Array = []
		for old_index in side.hand.size():
			if int(content.cards[side.hand[old_index]].get("hp", 0)) == 0:
				support_instances.append(side.origins[old_index].duplicate())
		var actual: Array = request.player_army.duplicate() if side_id == 0 else troops.duplicate()
		side.roster = actual.duplicate()
		if side_id == 1:
			game._shuffle(actual)
		side.hand = actual
		side.origins.clear()
		for old_origin in support_instances:
			var instance_id: String = String(old_origin.instance_id)
			var card_id: String = String(side.card_instances[instance_id].definition_id)
			var index: int = side.hand.size()
			side.hand.append(card_id)
			side.origins[index] = old_origin
			side.card_instances[instance_id].current_zone = "HAND"
	game.round_limit = 100
	game.traits = request.hero_modifiers.traits.duplicate()
	game.hero_atk = int(request.hero_modifiers.atk)
	game.hero_def = int(request.hero_modifiers.def)
	game.enemy_traits = request.enemy_modifiers.traits.duplicate()
	game.enemy_hero_atk = int(request.enemy_modifiers.atk)
	game.enemy_hero_def = int(request.enemy_modifiers.def)
	return game


func market_built() -> bool:
	# Чат батча (HoMM3): Рынок — отдельная постройка, сначала отстройка
	# за ресурсы; без неё обмен недоступен.
	return int(state.get("market", 0)) > 0


func build_market() -> void:
	# Стоимость дефолтная (пометка в документе отладки): 500 золота, 3 дерева, 3 руды.
	if market_built() or pending >= 0:
		return
	var cost := [500, 3, 3]
	if state.gold < cost[0] or state.wood < cost[1] or state.ore < cost[2]:
		note = "Не хватает ресурсов на рынок."
		return
	state.gold -= cost[0]
	state.wood -= cost[1]
	state.ore -= cost[2]
	state.market = 1
	note = "Рынок построен — обмен доступен."
	save()


func trade(resource: String) -> void:
	if town() < 0 or resource not in ["wood", "ore"] or state.gold < 100:
		return
	if not market_built():
		note = "Сначала постройте рынок."
		return
	state.gold -= 100
	state[resource] += 1
	note = "Обмен завершён."
	save()


func station(key: String, source_row := -1) -> void:
	# Чат 19.12: source_row — строка-источник перетаскивания (0 — из
	# гарнизона в отряд, 1 — обратно); -1 — старое поведение по спискам
	# (проверки и вызовы кодом). Раньше боец, числящийся в ОБОИХ списках
	# (банк MQ06, наём при полном отряде), молча не переносился — и
	# перетаскивание выглядело «сломанным».
	var q := town()
	if q < 0:
		return
	if not state.has("garrison"):
		state.garrison = {}
	if not state.garrison.has(q):
		state.garrison[q] = []
	var reserve: Array = state.garrison[q]
	if key not in state.army and key not in reserve:
		return
	var to_squad: bool = key in reserve and key not in state.army
	if source_row == 0:
		if key not in reserve:
			return
		to_squad = true
	elif source_row == 1:
		if key not in state.army:
			return
		to_squad = false
	var source: Array = reserve if to_squad else state.army
	var destination: Array = state.army if to_squad else reserve
	# Existing armies may contain repeated keys. Never erase a source unit
	# when the destination cannot accept it (including an existing duplicate).
	if key not in source or key in destination or destination.size() >= 7:
		note = "Перенос невозможен: боец уже там или нет места."
		return
	source.erase(key)
	destination.append(key)
	save()
