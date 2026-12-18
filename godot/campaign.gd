# gdlint: disable=max-returns
extends RefCounted
## Local version 2 profile. Imported files are never opened for writing.
var db: Dictionary
var p: Dictionary = {}
var path: String
var dirty := false
var recovered := false


func _init(content: Dictionary, save_path: String = "user://campaign.json") -> void:
	db = content
	path = save_path
	if path.is_empty():
		return
	for file in [path, path + ".bak"]:
		if FileAccess.file_exists(file) and load_copy(file):
			recovered = file != path
			break


func number(v) -> bool:
	return (v is float or v is int) and v >= 0 and v == int(v)


func valid_deck(deck: Array, owned: Dictionary) -> bool:
	if deck.size() < 20 or deck.size() > 30:
		return false
	var cheap := false
	var heroic := 0
	var counts := {}
	for key in deck:
		if not key is String or not db.cards.has(key):
			return false
		if deck.count(key) > mini(2, owned.get(key, 0)):
			return false
		if key.begins_with("F"):
			heroic += 1
		var c: Dictionary = db.cards[key]
		if c.hp and c.cost <= 3:
			cheap = true
		var suit: String = db.factions[key]
		if suit in "CSBI":
			counts[suit] = counts.get(suit, 0) + 1
	if counts.size() > 1 and counts.values().max() > 8:
		return false
	return heroic <= 1 and cheap


func load_copy(file: String) -> bool:
	if not FileAccess.file_exists(file):
		return false
	var value = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not value is Dictionary:
		return false
	var q: Dictionary = value
	for k in ["version", "hero", "stage", "gold", "echo", "mat", "wins", "losses", "rounds", "xp"]:
		if not number(q.get(k)):
			return false
		q[k] = int(q[k])
	if q.version != 2 or q.hero >= 3 or q.stage > 8:
		return false
	if not q.get("best") is Array or q.best.size() != 8 or not q.best.all(number):
		return false
	if not q.get("owned") is Dictionary or not q.get("deck") is Array:
		return false
	for key in q.owned:
		if not db.cards.has(key) or not number(q.owned[key]):
			return false
	if not valid_deck(q.deck, q.owned):
		return false
	p = q
	return true


func save() -> bool:
	if path.is_empty():
		return true
	dirty = true
	var temp := path + ".tmp"
	var handle := FileAccess.open(temp, FileAccess.WRITE)
	if not handle:
		return false
	handle.store_string(JSON.stringify(p))
	handle.flush()
	var ok := handle.get_error() == OK
	handle.close()
	if not ok:
		return false
	if FileAccess.file_exists(path) and not recovered:
		if DirAccess.copy_absolute(path, path + ".bak") != OK:
			return false
	if DirAccess.rename_absolute(temp, path) != OK:
		return false
	dirty = false
	recovered = false
	return true


func start(hero: int) -> void:
	p = db.profiles[hero].duplicate(true)
	p.hero = hero
	p.stage = 0
	save()


func grant(key: String) -> void:
	p.owned[key] = p.owned.get(key, 0) + 1


func finish(level: int, won: bool, turns: int) -> String:
	if level < 0 or level >= 8 or level > p.stage:
		return ""
	p.rounds += turns
	if not won:
		p.losses += 1
		save()
		return "Поражение"
	var first: bool = level == p.stage
	var stage: Array = db.stages[level]
	var gold := int(stage[2]) if first else 25
	var xp := 50 if first else 10
	var mat := 2 if level == 4 else 1
	var title := "Победа  •  +%d золота   +%d мат.   +%d опыта" % [gold, mat, xp]
	if p.best[level] == 0 or turns < p.best[level]:
		p.best[level] = turns
	if int(p.xp) % 100 + xp >= 100:
		p.echo += 10
	p.gold += gold
	p.mat += mat
	p.xp += xp
	p.wins += 1
	if first:
		p.stage += 1
		grant(stage[3])
		title += "  •  " + db.cards[stage[3]].name
	save()
	return title


func price(key: String) -> Array:
	return db.prices[db.cards[key].rarity]


func unlocked(key: String) -> bool:
	return not key.begins_with("F") and price(key)[1] <= p.stage


func trade(key: String, mode: String) -> String:
	if not db.cards.has(key):
		return "Нет карты"
	var cost := int(price(key)[0])
	if mode == "salvage":
		if p.owned.get(key, 0) <= maxi(1, p.deck.count(key)):
			return "Нужна лишняя копия вне активной колоды"
		p.owned[key] -= 1
		p.echo += floori(cost / 20.0)
	else:
		if not unlocked(key):
			return "Редкость ещё не открыта"
		if mode == "gold" and p.gold >= cost:
			p.gold -= cost
		elif mode == "echo" and p.echo >= cost / 5.0:
			p.echo -= floori(cost / 5.0)
		else:
			return "Недостаточно ресурсов"
		grant(key)
	save()
	return (
		"Разобрано: " + db.cards[key].name
		if mode == "salvage"
		else "Получено: " + db.cards[key].name
	)


func pack() -> String:
	if p.gold < 250:
		return "Нужно 250 золота"
	var pool: Array = db.cards.keys().filter(unlocked)
	pool.shuffle()
	p.gold -= 250
	var names := PackedStringArray()
	for key in pool.slice(0, 3):
		grant(key)
		names.append(db.cards[key].name)
	save()
	return "Набор: " + ", ".join(names)


func craft(index: int) -> String:
	var recipe: Array = db.recipes[index]
	if index == 0 and p.stage < 7:
		return "Рецепт открывается после 7-й победы в матчах"
	if p.gold < recipe[3] or p.mat < recipe[2]:
		return "Недостаточно ресурсов"
	var stock: Dictionary = p.owned.duplicate()
	for k in recipe.slice(0, 2):
		if stock.get(k, 0) <= p.deck.count(k):
			return "Нужны ингредиенты вне активной колоды"
		stock[k] -= 1
	p.owned = stock
	p.gold -= recipe[3]
	p.mat -= recipe[2]
	grant(recipe[4])
	save()
	return "Создано: " + db.cards[recipe[4]].name
