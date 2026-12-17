extends RefCounted
## Four independent approach roads. Only the guarded passes lead into the common vault.
const REALMS = ["Колосья", "Карамель", "Трясина", "Ледники"]
const SITES = ["Замок", "Лесопилка", "Рудник", "Обсерватория", "Застава", "Реликвия", "Золото"]
const RELICS = ["Перстень силы", "Каменная печать", "Звезда чар", "Книга ветров"]
const ARMY = [
	["C02", "C01", "C05", "C03", "C06"],
	["S03", "S01", "S02", "S04", "S05"],
	["B04", "B02", "B01", "B05", "B03"],
	["I04", "I01", "I02", "I03", "I05"]
]
const W = 29
const MID = 275
const BASE = [262, 43, 288, 507]
const GATE = [270, 188, 280, 362]
var state: Dictionary = {}
var pending := -1
var file := "user://cross.cfg"
var note := ""


func cell(i: int) -> Vector2i:
	return Vector2i(i % W, floori(i / 29.0))


func zone(i: int) -> int:
	var p := cell(i) - cell(MID)
	if absi(p.x) <= 4 and absi(p.y) <= 2:
		return 4
	if absi(p.y) <= 4 and absi(p.x) >= 6:
		return 0 if p.x < 0 else 2
	if absi(p.x) <= 4 and absi(p.y) >= 4:
		return 1 if p.y < 0 else 3
	return 5


func start(f: int) -> void:
	var hero := f % 3
	state = {
		"home": f,
		"pos": BASE[f],
		"bot": BASE[(f + 2) % 4],
		"day": 1,
		"moves": 800,
		"gold": 900,
		"wood": 2,
		"ore": 2,
		"army": ARMY[f].slice(0, 2),
		"levels": [0, 0, 0, 0],
		"traits": [0, 0, 0, 0],
		"taken": [BASE[f]],
		"built": {},
		"stock": {},
		"sites": {},
		"guards": {},
		"loot": {},
		"hero": hero,
		"party": {hero: {}},
		"pending": -1
	}
	for i in 4:
		state.sites[BASE[i]] = 0
		state.sites[GATE[i]] = 4
		state.guards[GATE[i]] = ARMY[i].duplicate()
		if i != f:
			state.guards[BASE[i]] = ARMY[i].slice(0, 3)
	for q in 5:
		var pool := []
		for i in W * 19:
			if zone(i) == q and i not in state.sites:
				pool.append(i)
		pool.shuffle()
		var objects: Array = [1, 2, 3, 5, 6, 6, 6] if q != 4 else [5, 5, 5, 5, 6, 6, 6, 6, 6, 6]
		for kind in objects:
			var id: int = pool.pop_back()
			state.sites[id] = kind
			state.loot[id] = randi_range(0, 3)
			if kind == 5 or q == 4 or randf() < 0.25:
				var team: Array = ARMY.pick_random().duplicate()
				team.shuffle()
				state.guards[id] = team.slice(0, randi_range(3, 5) if q == 4 else 2)
	pending = -1
	note = "Выберите клетку. Победите вражеского героя."
	save()


func save() -> void:
	state.pending = pending
	if file.is_empty():
		return
	var config := ConfigFile.new()
	config.set_value("world", "cross", state)
	if config.save(file + ".tmp") != OK or DirAccess.rename_absolute(file + ".tmp", file) != OK:
		note = "Ошибка записи"


func load_game() -> void:
	var config := ConfigFile.new()
	if not file.is_empty() and config.load(file) == OK:
		state = config.get_value("world", "cross", {})
		pending = state.get("pending", -1)


func route(a: int, b: int) -> Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, W, 19)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for i in W * 19:
		if zone(i) == 5 and i not in GATE:
			grid.set_point_solid(cell(i))
	if grid.is_point_solid(cell(b)):
		return []
	var result := []
	for p in grid.get_id_path(cell(a), cell(b)).slice(1):
		result.append(p.x + p.y * W)
	return result


func rest() -> void:
	if pending >= 0:
		return
	state.day += 1
	state.moves = 800
	for h in state.party:
		if h != state.hero:
			state.party[h].moves = 800
	for id in state.taken:
		match state.sites[id]:
			0:
				state.gold += 150
			1:
				state.wood += 1
			2:
				state.ore += 1
	note = "Новый день. Доход получен."
	if state.bot >= 0 and not state.army.is_empty():
		for id in route(state.bot, state.pos).slice(0, 3):
			if id == state.pos:
				pending = state.bot
				break
			state.bot = id
	save()


func build() -> void:
	var q := BASE.find(state.pos)
	if q < 0 or state.levels[q] >= 3:
		return
	if state.built.get(q, 0) == state.day:
		note = "В этом замке сегодня уже строили."
		return
	if state.wood < 1 or state.ore < 1 or state.gold < 200:
		note = "Не хватает ресурсов."
		return
	state.built[q] = state.day
	state.wood -= 1
	state.ore -= 1
	state.gold -= 200
	state.levels[q] += 1
	note = "Открыт новый боец."
	save()


func week() -> int:
	return 1 + floori((state.day - 1) / 7.0)


func hire(i: int) -> void:
	var q := BASE.find(state.pos)
	if q < 0 or i < 0 or i > 1 + state.levels[q]:
		return
	var k: String = ARMY[q][i]
	if state.army.size() >= 5 or k in state.army or state.gold < 150:
		return
	if state.stock.get(k, 0) == week():
		note = "Новый найм с начала следующей недели."
		return
	state.stock[k] = week()
	state.army.append(k)
	state.gold -= 150
	note = "Боец принят в отряд."
	save()


func select(h: int) -> void:
	if h == state.hero or pending >= 0:
		return
	if h not in state.party:
		if state.pos not in BASE or state.gold < 300:
			note = "Таверна: нужен замок и 300 золота."
			return
		state.gold -= 300
		state.party[h] = {"pos": state.pos, "moves": 800, "army": [], "traits": [0, 0, 0, 0]}
	state.party[state.hero] = {
		"pos": state.pos, "moves": state.moves, "army": state.army, "traits": state.traits
	}
	state.hero = h
	state.merge(state.party[h], true)
	note = "Наймите отряд в замке." if state.army.is_empty() else "Герой выбран."
	save()


func move(id: int) -> void:
	if pending >= 0:
		return
	note = ""
	for step in route(state.pos, id):
		var cost := 141 if cell(step).distance_squared_to(cell(state.pos)) == 2 else 100
		if state.moves < cost:
			note = "Завершите день для продолжения пути."
			break
		if step in state.guards or step == state.bot:
			if state.army.is_empty():
				note = "Сначала наймите бойцов."
				break
			pending = step
			state.moves -= cost
			break
		state.moves -= cost
		arrive(step)
	save()


func arrive(id: int) -> void:
	state.pos = id
	if id in state.taken or id not in state.sites:
		return
	state.taken.append(id)
	var n: int = state.loot.get(id, 0)
	match state.sites[id]:
		0:
			note = "Замок захвачен."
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
			state.traits[n] += 1
			note = RELICS[n]
		6:
			var amount: int = (n + 1) * (200 if zone(id) == 4 else 50)
			state.gold += amount
			note = "Золото +%d" % amount


func resolve(won: bool, dead: Array = []) -> void:
	if pending < 0:
		return
	for key in dead:
		state.army.erase(key)
	var id := pending
	pending = -1
	if won:
		if id == state.bot:
			state.bot = -1
		else:
			state.guards.erase(id)
			arrive(id)
	else:
		state.pos = BASE[state.home]
		note = "Отступление. Погибших можно нанять в замке."
	save()


func encounter(db: Dictionary):
	var level := 7 if pending == state.bot else 1 + mini(3, zone(pending))
	var content := db.duplicate(true)
	var troops: Array = (
		ARMY[(state.home + 2) % 4] if pending == state.bot else state.guards[pending]
	)
	content.stages[level][4] = " ".join(troops + ["SP01", "SP06", "SP02"])
	content.stages[level][0] = "Соперник" if pending == state.bot else "Охрана"
	var game := preload("res://battle.gd").new(
		content, state.day * 31 + pending, level, state.hero, state.army + ["SP02", "SP06", "SP01"]
	)
	game.traits = state.traits.duplicate()
	return game
