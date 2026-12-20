# gdlint: disable=max-public-methods,max-returns,max-file-lines
extends RefCounted
## Four independent approach roads. Only the guarded passes lead into the common vault.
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
var grid := AStarGrid2D.new()
var state: Dictionary = {}
var pending := -1
var battle_serial := 0
var active_battle_token := ""
var file := "user://expedition4.cfg"
var note := ""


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
	return opts[randi_range(0, opts.size() - 1)]


func start(
	f: int, chosen: int = -1, gift: int = -1, bot: int = -1, bot_hero: int = -1, bot_gift: int = -1
) -> void:
	var hero := chosen if chosen in range(3) else f % 3
	var foe: int = bot if bot in range(4) and bot != f else roll_bot(f)
	state = {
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
	if gift == 0:
		state.gold += 500
	elif gift == 1:
		state.wood += 4
	elif gift == 2:
		state.ore += 4
	elif gift in range(3, 7):
		state.rare[gift - 3] += 2
	elif gift == 7:
		var relic := randi_range(0, 3)
		state.traits[relic] += 1
		state.start_relic = relic
		state.start_owner = hero
	for i in 4:
		state.sites[BASE[i]] = 0
		state.sites[GATE[i]] = 4
		state.values[GATE[i]] = PASS_VALUE
		_guard(GATE[i], 5)
		if i != f:
			state.guards[BASE[i]] = ARMY[i].slice(0, randi_range(2, 4))
	for q in 5:
		var pool := []
		for i in W * W:
			if zone(i) == q and i not in state.sites:
				var p := cell(i) - cell(MID)
				if p.x == 0 or p.y == 0:
					state.roads[i] = true
				elif p.x % 3 == 0 and p.y % 3 == 0 and randf() < 0.72:
					state.walls[i] = true
				else:
					pool.append(i)
		pool.shuffle()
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
				_guard(id18, randi_range(3, 4))
	_prepare_grid()
	grow()
	reveal(state.pos)
	# Навыки катим ПОСЛЕ стартового раскрытия: стартовое окно всегда
	# радиус 3 (регрессия checks/туман), эффекты действуют дальше.
	state.skills = _roll_skills(2)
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
			state.factions.append(randi_range(0, 3))
			state.levels.append(0)
		if kind == 17:
			# MQ06: банк — охрана 4–5 бойцов (как в центре/на заставе).
			_guard(id, 5)
		elif kind == 18:
			# H20: охрану внешнего жилища решаем после генерации —
			# правило «больше двух замков фракции — без охраны».
			pass
		elif center or kind == 0 or randf() < 0.2:
			_guard(id, 5 if center else 2)
	# Density is a relative weight, not a fixed count per map.
	var bands: Array = CENTER if center else OUTER
	for j in 12 if center else 9:
		var id: int = pool.pop_back()
		var roll := randi_range(1, 23 if center else 21)
		for band in bands:
			roll -= band[2]
			if roll <= 0:
				state.values[id] = randi_range(band[0], band[1])
				break
		state.sites[id] = 5 if randf() < 0.35 else 6
		state.loot[id] = randi_range(0, 3)
		if center or state.values[id] >= 5000 or state.sites[id] == 5:
			_guard(id, clampi(1 + ceili(state.values[id] / 12000.0), 4 if center else 2, 5))


func _guard(id: int, count: int) -> void:
	var team: Array = ARMY.pick_random().duplicate()
	team.shuffle()
	var size := (
		randi_range(4, 5)
		if count == 5
		else (randi_range(1, 2) if count == 2 else randi_range(2, 4))
	)
	state.guards[id] = team.slice(0, size)


func town() -> int:
	return state.get("towns", BASE).find(state.pos)


func faction(q: int) -> int:
	return state.get("factions", [0, 1, 2, 3])[q]


func save() -> void:
	state.pending = pending
	if file.is_empty():
		return
	var config := ConfigFile.new()
	config.set_value("world", "cross", state)
	if config.save(file + ".tmp") != OK or DirAccess.rename_absolute(file + ".tmp", file) != OK:
		note = "Ошибка записи"


func load_game() -> void:
	active_battle_token = ""
	var config := ConfigFile.new()
	if not file.is_empty() and config.load(file) == OK:
		state = config.get_value("world", "cross", {})
		if not state.is_empty() and not state.has("rare"):
			state.rare = [0, 0, 0, 0]
		if not state.is_empty() and not state.has("xp"):
			state.xp = 0
			state.atk = 0
			state.def = 0
		if not state.is_empty() and not state.has("bot_f"):
			# Старые сохранения: фракция соперника выводится из его позиции.
			state.bot_f = BASE.find(state.bot) if state.bot in BASE else -1
			state.bot_hero = -1
			state.bot_gift = -1
		if not state.is_empty() and not state.has("skills"):
			state.skills = _roll_skills(2)
		if not state.is_empty() and not state.has("reserve"):
			state.reserve = {}
		pending = state.get("pending", -1)
		if not state.is_empty():
			_prepare_grid()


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
	if pending >= 0:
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
	if state.bot >= 0 and not state.army.is_empty():
		for id in route(state.bot, state.pos).slice(0, 3):
			if id == state.pos:
				pending = state.bot
				break
			state.bot = id
	save()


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
	pool.shuffle()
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
	avail.shuffle()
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
	if pending >= 0 or id not in state.seen:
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
			# MQ03 (опрос): здания/запасы переходят, найм — со следующего дня.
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
	if pending < 0:
		return
	for key in dead:
		state.army.erase(key)
	var id := pending
	pending = -1
	active_battle_token = ""
	state["pending_cost"] = 0
	if won:
		if id == state.bot:
			state.bot = -1
		else:
			state.guards.erase(id)
			arrive(id)
	else:
		# M07 (§9, ответы-M07): охрана сохраняет урон между заходами — потери
		# соперника вычитаются; прорыв «забегами» = охрана кончилась. Босс
		# (state.bot) дерётся свежим отрядом — его потери не накапливаем.
		if id != state.bot and id in state.guards:
			for key in foe_dead:
				state.guards[id].erase(key)
			if state.guards[id].is_empty():
				state.guards.erase(id)
		state.pos = BASE[state.home]
		note = "Отступление. Погибших можно нанять в замке."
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
		ARMY[f].duplicate() if pending == state.bot else state.guards[pending].duplicate()
	)
	if pending == state.bot and int(state.get("bot_gift", -1)) in range(8):
		foes.push_front(ARMY[f][2])
	var allies: Array = state.army.duplicate()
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
	preload("res://grimoire.gd").install(content)
	var troops: Array = request.enemy_army.duplicate()
	content.stages[level][4] = " ".join(troops + ["SP01", "SP06", "SP02"])
	var rival: String = "Соперник"
	var bh: int = int(state.get("bot_hero", -1))
	if request.bot and bh in range(3):
		var names: Array = db.get("heroes", [])
		if bh in range(names.size()):
			rival = String(names[bh])
	content.stages[level][0] = rival if request.bot else "Охрана"
	var game := preload("res://jck_rules.gd").new(
		content, int(request.battle_seed), level, int(request.hero),
		request.player_army + ["SP02", "SP06", "SP01"]
	)
	for side_id in 2:
		var side: Dictionary = game.sides[side_id]
		var support: Array = side.hand.filter(
			func(key): return int(content.cards[key].get("hp", 0)) == 0
		)
		var actual: Array = request.player_army.duplicate() if side_id == 0 else troops.duplicate()
		side.roster = actual.duplicate()
		if side_id == 1:
			game._shuffle(actual)
		side.hand = actual + support
	game.round_limit = 100
	game.traits = request.hero_modifiers.traits.duplicate()
	game.hero_atk = int(request.hero_modifiers.atk)
	game.hero_def = int(request.hero_modifiers.def)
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
