extends RefCounted
## Isolated fixture; all card actions delegate to the unchanged JCK rules.
const Rules = preload("res://jck_rules.gd")
const Book = preload("res://grimoire.gd")
const Data = preload("res://production/archer_dan/cards/card_data.gd")
var game: RefCounted
var selected := -1
var logs: Array[String] = []


func reset() -> void:
	var file := FileAccess.open("res://duel.json", FileAccess.READ)
	var db: Dictionary = JSON.parse_string(file.get_as_text())
	if not db.has("factions"):
		db.factions = {}
		for key in db.cards:
			db.factions[key] = String(key)[0]
	Book.install(db)
	game = Rules.new(db, 71)
	game.active = 0
	game.turn = 2
	game.sides[0].hand = []
	for card in Data.CARDS:
		game.sides[0].hand.append(card.key)
	game.sides[0].energy = 10
	game.sides[0].deployed = false
	game._spawn(0, "C04", 0)
	game._spawn(0, "C02", 1)
	game._spawn(1, "C01", 0)
	game.tracing = true
	selected = -1
	logs.clear()
	note("Учебное поле JCK: C04 — тестовый заменитель, не доказанное Archer Dan.")


func note(message: String) -> void:
	logs.push_front(message)
	if logs.size() > 7:
		logs.pop_back()


func choose(index: int) -> bool:
	var key: String = Data.CARDS[index].key
	if key not in game.sides[0].hand:
		note("Карта уже сыграна: " + key)
		return false
	selected = index
	note("Выбрано: " + key + ". Выберите дружественную линию.")
	return true


func play(lane: int) -> bool:
	if selected < 0:
		note("Сначала выберите карту.")
		return false
	var key: String = Data.CARDS[selected].key
	var index: int = game.sides[0].hand.find(key)
	if index < 0:
		note("Карта отсутствует в руке.")
		return false
	if not game.act("play", index, lane):
		note("Отклонено: проверьте энергию и живую дружественную цель.")
		return false
	note("Сыграно %s → линия %d; энергия %d." % [key, lane + 1, game.sides[0].energy])
	selected = -1
	return true


func deploy() -> bool:
	game.sides[0].hand.append("C02")
	var index: int = game.sides[0].hand.size() - 1
	if game.act("play", index, 2):
		note("Союзник призван обычным действием JCK; условие Gang Up активно.")
		return true
	game.sides[0].hand.remove_at(index)
	note("Призыв отклонён: линия занята или не хватает энергии.")
	return false
