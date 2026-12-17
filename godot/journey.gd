extends RefCounted
## Four independent approach roads. Only the guarded passes lead into the common vault.
const REALMS = ["Колосья", "Карамель", "Трясина", "Ледники"]
const SITES = ["Замок", "Лесопилка", "Рудник", "Обсерватория", "Застава", "Реликвия"]
const RELICS = ["Перстень силы", "Каменная печать", "Звезда чар", "Книга ветров"]
const ARMY = [
	["C02", "C01", "C05", "C03", "C06"],
	["S03", "S01", "S02", "S04", "S05"],
	["B04", "B02", "B01", "B05", "B03"],
	["I04", "I01", "I02", "I03", "I05"]
]
const ROADS = [[0, 1], [0, 2], [1, 3], [2, 3], [3, 4], [4, 5], [5, 24]]
var state: Dictionary = {}
var pending := -1
var file := "user://roads.cfg"
var note := ""


func start(f: int) -> void:
	state = {
		"home": f,
		"pos": 6 * f,
		"day": 1,
		"moves": 4,
		"gold": 850,
		"wood": 2,
		"ore": 2,
		"army": ARMY[f].slice(0, 2),
		"levels": [0, 0, 0, 0],
		"traits": [0, 0, 0, 0],
		"taken": [6 * f]
	}
	pending = -1
	note = "Наймите бойцов и захватите четыре замка."
	save()


func save() -> void:
	if file.is_empty():
		return
	var config := ConfigFile.new()
	config.set_value("world", "v1", state)
	if config.save(file + ".tmp") != OK or DirAccess.rename_absolute(file + ".tmp", file) != OK:
		note = "Не удалось записать путешествие"


func load_game() -> void:
	var config := ConfigFile.new()
	if not file.is_empty() and config.load(file) == OK:
		state = config.get_value("world", "v1", {})


func neighbors(id: int) -> Array:
	var result := []
	for q in 4:
		for road in ROADS:
			var a: int = q * 6 + road[0]
			var b: int = 24 if road[1] == 24 else q * 6 + road[1]
			if a == id:
				result.append(b)
			if b == id:
				result.append(a)
	return result


func castles() -> int:
	var n := 0
	for q in 4:
		n += int(6 * q in state.taken)
	return n


func rest() -> void:
	state.day += 1
	state.moves = 4
	state.gold += castles() * 150
	for q in 4:
		state.wood += int(q * 6 + 1 in state.taken)
		state.ore += int(q * 6 + 2 in state.taken)
	note = "Настал новый день. Доход получен."
	save()


func build() -> void:
	var q := floori(state.pos / 6.0)
	if state.pos >= 24 or state.pos % 6 != 0 or state.levels[q] >= 3:
		return
	if state.wood < 1 or state.ore < 1 or state.gold < 200:
		note = "Не хватает ресурсов для стройки."
		return
	state.wood -= 1
	state.ore -= 1
	state.gold -= 200
	state.levels[q] += 1
	note = "Постройка завершена. Открыт новый боец."
	save()


func hire(i: int) -> void:
	var q := floori(state.pos / 6.0)
	if state.pos >= 24 or state.pos % 6 != 0 or i < 0 or i > 1 + state.levels[q]:
		return
	var k: String = ARMY[q][i]
	if state.army.size() >= 5 or k in state.army or state.gold < 150:
		return
	state.army.append(k)
	state.gold -= 150
	save()


func move(id: int) -> void:
	if pending >= 0 or not id in neighbors(state.pos):
		return
	if state.moves <= 0:
		note = "Закончились ходы. Завершите день."
		return
	state.moves -= 1
	if not id in state.taken and (id == 24 or id % 6 in [0, 4]):
		pending = id
		save()
		return
	arrive(id)


func arrive(id: int) -> void:
	state.pos = id
	note = ""
	if id not in state.taken:
		state.taken.append(id)
		var q := floori(id / 6.0)
		if id == 24:
			state.gold += 900
			for j in 4:
				state.traits[j] += 1
			note = "Сокровищница: +900 золота, +1 ко всем параметрам."
		else:
			match id % 6:
				0:
					note = "Замок захвачен. Доход +150 в день."
				1:
					state.wood += 3
					note = "Лесопилка: +3 дерева, затем +1 в день."
				2:
					state.ore += 3
					note = "Рудник: +3 руды, затем +1 в день."
				3:
					state.traits[3] += 1
					note = "Обсерватория: +1 знание."
				4:
					state.gold += 350
					note = "Застава пройдена. +350 золота."
				5:
					state.traits[q] += 1
					note = "Артефакт: " + RELICS[q]
	save()


func resolve(won: bool) -> void:
	if pending < 0:
		return
	var id := pending
	pending = -1
	if won:
		arrive(id)
	else:
		state.pos = state.home * 6
		note = "Отступление в родной замок. Отряд восстановлен."
		save()


func encounter(db: Dictionary):
	var level: int = 7 if pending == 24 else [1, 2, 3, 4][floori(pending / 6.0)]
	var content := db.duplicate(true)
	var count := 5 if pending == 24 or pending % 6 == 0 else 3
	var troops: Array = ARMY[state.home if pending == 24 else floori(pending / 6.0)].slice(0, count)
	content.stages[level][4] = " ".join(troops + ["SP01", "SP06", "SP02"])
	content.stages[level][0] = "Стражи центра" if pending == 24 else SITES[pending % 6]
	var game := preload("res://battle.gd").new(
		content,
		state.day * 31 + pending,
		level,
		state.home % 3,
		state.army + ["SP02", "SP06", "SP01"]
	)
	game.traits = state.traits.duplicate()
	return game
