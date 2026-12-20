# gdlint: disable=max-file-lines,max-returns
extends CanvasLayer
## Campaign screens. The scene owns the profile and receives battle requests.
signal launch(chapter: int, practice: bool)
signal preferences(music: bool, quality: int, fast: bool)
const Town = preload("res://orchard.gd")
const Mini = preload("res://folio.gd")
const Rules = preload("res://jck_rules.gd")
const Art = preload("res://paintings.gd")
const Letters = preload("res://lettering.gd")
const Save = preload("res://campaign.gd")
const ResIcons = preload("res://res_icons.gd")
const Lot = preload("res://lot.gd")
const BuildingTile = preload("res://town/building_tile.gd")
const ResourceBadge = preload("res://town/resource_badge.gd")
const TownSkin = preload("res://new_game/theme.gd")
const GOLD = Color("ffc66b")
const PALE = Color("ffeac6")
const MINT = Color("bbd69c")
const SUITS = {
	"C": "ffbd43", "S": "ff83ad", "B": "79db88", "I": "77d7ff", "N": "c5a2ff", "F": "ffcd61"
}
## Чат батча-10: страницы бестиария — [метка, префикс фракции].
const BESTIARY := [
	["Кукуруза", "C"], ["Сахар", "S"], ["Бобы", "B"], ["Лёд", "I"], ["Нейтрал", "N"]
]
## Чат 19.12: пиктограмма отдельного здания жилища (стиль HoMM3).
class HouseGlyph extends Control:
	var faction := 0
	var built := true
	var seed := 0

	func _draw() -> void:
		var roof := Color(["aa3830", "953572", "314d46", "346799"][faction])
		var body := Color("d9c296") if built else Color("574450")
		var line := Color("8c744f") if built else Color("3d3040")
		if not built:
			roof = Color("463a4a")
		draw_rect(Rect2(3, 14, 26, 14), body)
		draw_rect(Rect2(3, 14, 26, 2), line)
		draw_colored_polygon(
			PackedVector2Array([Vector2(1, 15), Vector2(31, 15), Vector2(16, 3)]), roof
		)
		if seed == 4:
			# высокий шпиль финального жилища
			draw_colored_polygon(
				PackedVector2Array([Vector2(11, 4), Vector2(21, 4), Vector2(16, -4)]), roof
			)
		if built:
			draw_rect(Rect2(13, 20, 6, 8), Color("281e39"))
			draw_rect(Rect2(6, 18, 4, 4), Color("ffe9b0"))
		else:
			draw_rect(Rect2(13, 22, 6, 6), Color("3d3040"))


var trip := preload("res://journey.gd").new()
var model: Save
var db: Dictionary
var page := 0
var draft: Array = []
var music := true
var quality := 1
var fast := false
var message: Label
var village := preload("res://village.gd").new()
var screen := Control.new()
var settings := ConfigFile.new()
var order := 0
var filter := 0
var service_generation := 0
var castle := -1
var realm := 0
var leader := 0
var gift := 0
# Чат батча-10: выбор соперника на экране старта (−1 = «Случайно»).
var foe_f := -1
var foe_h := -1
var foe_g := -1


func setup(profile: Save) -> void:
	model = profile
	if profile.path == "":
		trip.file = ""
	trip.load_game()
	db = model.db
	trip.configure_content(db)
	layer = 5
	add_child(village)
	village.build(get_parent())
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if settings.load("user://options.cfg") == OK:
		music = settings.get_value("game", "music", true) == true
		fast = settings.get_value("game", "fast", false) == true
		var q = settings.get_value("game", "quality", 1)
		if q is int:
			quality = clampi(q, 0, 2)
	preferences.emit(music, quality, fast)
	home()


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	var node := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(13)
	style.set_border_width_all(2)
	style.border_color = Color("936440")
	node.add_theme_stylebox_override("panel", style)
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(node)


func _label(value: String, x: int, y: int, w: int, size: int = 18, color: Color = PALE) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_override("font", Letters.face(size >= 28))
	node.position = Vector2(x, y)
	node.size = Vector2(w, size + 14)
	node.clip_text = true
	node.add_theme_font_size_override("font_size", size)
	node.modulate = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(node)
	return node


func _btn(title: String, x: int, y: int, w: int, action: Callable, accent := false) -> Button:
	var node := Button.new()
	node.text = title
	node.add_theme_font_override("font", Letters.face())
	node.add_theme_constant_override("outline_size", 3)
	node.position = Vector2(x, y)
	node.size = Vector2(w, 44)
	node.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(13)
	style.set_border_width_all(2)
	style.border_color = Color("dba763")
	style.bg_color = Color("188166") if accent else Color("265878")
	node.add_theme_stylebox_override("normal", style)
	var glow: StyleBoxFlat = style.duplicate()
	glow.bg_color = Color("287c99")
	node.add_theme_stylebox_override("hover", glow)
	node.add_theme_font_size_override("font_size", 16)
	node.pressed.connect(action)
	screen.add_child(node)
	return node


func reset(title: String, back: Callable = Callable()) -> void:
	show()
	village.visible = title in ["ДОЛИНА ЧЕТЫРЁХ ТРОП", "Путь к чемпиону"]
	village.frame(title == "ДОЛИНА ЧЕТЫРЁХ ТРОП")
	for c in screen.get_children():
		c.hide()
		c.queue_free()
	if title in ["ДОЛИНА ЧЕТЫРЁХ ТРОП", "Путь к чемпиону"]:
		_box(0, 0, 1280, 90, Color("161725e3"))
		_box(0, 648, 1280, 72, Color("161725ed"))
	else:
		# Чат батча-10: фон окон непрозрачный — панель дуэли («ВАШ ХОД»,
		# хинты) не должна просвечивать сквозь «Боец на поле» и другие окна.
		_box(0, 0, 1280, 720, Color("21151b"))
	if back.is_valid():
		_btn("‹ Назад", 44, 31, 124, back)
	_label(title, 190 if back.is_valid() else 52, 26, 600, 32, GOLD)
	message = _label("", 48, 664, 1185, 17, MINT)
	# Чат батча-10: подпись героя («Джейк») поверх окон убрана совсем —
	# она налезала на панель дуэли и хинты под полупрозрачным фоном.
	if model.dirty:
		_btn("Запись не удалась • повторить", 915, 656, 320, _retry, true)


func _retry() -> void:
	model.save()
	home()


func home() -> void:
	reset("ДОЛИНА ЧЕТЫРЁХ ТРОП")
	_box(51, 137, 460, 476, Color("1c354de6"))
	_label("МАТЧИ   /   2.0 • PC Preview 3", 84, 162, 402, 21, MINT)
	# Чат батча-10: меню только из шести пунктов владельца. «Продолжить»
	# появляется лишь при незавершённом матче Путешествия; остальные режимы
	# (Путь к чемпиону, Пробный бой, Полевой альбом, Импорт) вырезаны.
	var rows := [
		[
			"Продолжить", _resume,
			not trip.state.is_empty() and String(trip.state.get("outcome", "")).is_empty()
		],
		["Новая игра", _expedition, true],
		["Тренировка • 4 действия", begin.bind(0, true), true],
		["Бестиарий", _deferred_bestiary.bind(0), true],
		["Настройки и правила", options, true],
		["Выход из игры", _quit_game, true],
	]
	# Чат 19.12: «Песочница» — только с флагом --sandbox-ui, чтобы основной
	# список меню оставался точным (шесть пунктов владельца).
	var sandbox_row := "sandbox-ui" in OS.get_cmdline_user_args()
	if sandbox_row:
		rows.insert(3, ["Песочница • ИИ против ИИ", _sandbox, true])
	var y := 217 if sandbox_row else 227
	for row in rows:
		if not row[2]:
			continue
		_btn(row[0], 85, y, 390, row[1], row[0] == "Новая игра")
		y += 58
	_box(636, 137, 483, 476, Color("1c354de6"))
	_label("ПУТЕШЕСТВИЕ   /   ЧЕТЫРЕ ДОРОГИ", 668, 162, 430, 21, MINT)
	_label("Карта 55 × 55", 668, 214, 400, 18, GOLD)
	_label("Цель: пройдите перевал и", 668, 258, 430, 17, PALE)
	_label("победите героя врага.", 668, 284, 430, 17, PALE)
	_label("Соперник — случайный или выбранный", 668, 334, 430, 16, MINT)
	_label("вручную: город, герой, стартовый дар.", 668, 360, 430, 16, MINT)
	_label("Вход в матч — кнопка «Новая игра».", 668, 410, 430, 16, GOLD)
	message.text = "Начните с тренировки: она не влияет на профиль."
	if model.recovered:
		message.text = "Загружена резервная копия профиля."
	elif model.p.is_empty() and FileAccess.file_exists(model.path):
		message.text = "Профиль не читается. Сохраните копию перед новой игрой."
	if trip.load_status in [
		"CORRUPT", "UNSUPPORTED_VERSION", "MIGRATION_ERROR", "MIGRATION_BACKUP_ERROR",
		"MIGRATED_UNSAVED", "INVALID_STATE", "WRITE_ERROR"
	]:
		message.text = trip.note


func _quit_game() -> void:
	if model.dirty:
		reset("Прогресс не записан", home)
		_btn("Выйти без сохранения", 410, 330, 440, get_tree().quit)
	else:
		get_tree().quit()


func options() -> void:
	reset("Настройки и правила", home)
	message.text = "F3 • Производительность: FPS, время кадра и вызовы отрисовки"
	_btn("Звук: " + ("вкл" if music else "выкл"), 60, 120, 320, _change.bind(0))
	_btn("Графика: " + ["низкая", "обычная", "высокая"][quality], 410, 120, 380, _change.bind(1))
	_btn("Темп ИИ: " + ("быстро" if fast else "обычно"), 815, 120, 395, _change.bind(2))
	var rules = [
		"Резерв слева. Первый боец бесплатен; следующие выставления стоят ОД. Земля заменяет старую.",
		"Энергия общая: 3 на старте, +1 за ход до 10. Боец атакует раз за ход; удар даёт карту.",
		"Можно выставлять резерв после потерь. Поражение — нет бойцов ни на поле, ни в резерве.",
		"Slow +1 ОД к атаке; Haste −1 (минимум 1). Silence блокирует карты источника.",
		"Флоп: каждые пять разыгрываний — F-карта из очереди. Портрет открывает книгу.",
		"Щит поглощает удар. Лёд пропускает действие, яд наносит 1 урон три хода.",
		"Павшие бойцы не возвращаются в колоду. Не оставляйте одного бойца без защиты.",
		"Одна фракция: рывок на чётных ходах.",
		"Стрелки: поворот и наклон. Колесо: масштаб. Esc: выход из боя без награды.",
		"Прогресс сохраняется после боя. При смене героя начинается новый матч."
	]
	for i in rules.size():
		_label(rules[i], 73, 209 + 46 * i, 1150, 19, MINT if i % 3 == 0 else PALE)


func _change(index: int) -> void:
	match index:
		0:
			music = not music
		1:
			quality = (quality + 1) % 3
		2:
			fast = not fast
	for key in ["music", "quality", "fast"]:
		settings.set_value("game", key, get(key))
	preferences.emit(music, quality, fast)
	options()
	if settings.save("user://options.cfg") != OK:
		message.text = "Не удалось сохранить параметры"


func heroes() -> void:
	reset("Выберите героя", home)
	_label(
		"Выбор заменит текущий матч. Для каждой колоды — собственная сила.", 55, 121, 1150, 20
	)
	for h in 3:
		var x := 48 + h * 397
		_box(x, 213, 370, 308, Color("432d2a"))
		_label(db.heroes[h], x + 24, 248, 310, 32, GOLD)
		_label(
			["Первый флоп: удар", "Первый флоп: +3 кукурузе", "Первый флоп: общий щит"][h],
			x + 24,
			323,
			330,
			21
		)
		_label("Награда за каждые пять карт", x + 24, 367, 322, 17, MINT)
		_btn("Начать заново", x + 22, 445, 325, _new_game.bind(h), true)


func _new_game(h: int) -> void:
	model.start(h)
	campaign()


func campaign(page: int = -1) -> void:
	reset("Путь к чемпиону", home)
	var p := model.p
	message.text = (
		"Победы %d   /   Поражения %d   •   Раунды %d   •   Опыт %d/100"
		% [p.wins, p.losses, p.rounds, int(p.xp) % 100]
	)
	_box(0, 90, 1280, 556, Color("19112a99"))
	if page < 0:
		page = int(p.stage >= 4)
	var colors := ["41c7bc", "efa543", "fa91c1", "9670c5", "64bdfa", "bf87ff", "a3c956", "f37542"]
	for n in 4:
		var i := page * 4 + n
		var x := 99 + n * 278
		var poster := preload("res://poster.gd").new()
		poster.hue = Color(colors[i])
		poster.current = i == p.stage
		poster.sealed = i > p.stage
		poster.portrait = Art.find(["H2", "R1", "R2", "R3", "R4", "R5", "H1", "H1"][i])
		poster.position = Vector2(x, 122)
		poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(poster)
		poster.modulate.a = 0
		poster.create_tween().tween_property(poster, "modulate:a", 1.0, 0.18 + n * 0.04)
		if poster.sealed:
			poster.modulate = Color("ada4be")
		_label(db.stages[i][0], x, 130, 248, 21).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var status := (
			"Этап %d  •  %s"
			% [i + 1, "Пройден" if i < p.stage else ("Ваш бой" if poster.current else "Закрыт")]
		)
		var banner := _label(status, x, 351, 248, 19, Color("422031"))
		banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var prize: String = (
			"Рекорд: %d ходов" % p.best[i]
			if p.best[i]
			else "Приз: " + db.cards[db.stages[i][3]].name
		)
		_label(prize, x, 400, 248, 16).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if poster.sealed:
			_label("Пройди этап %d" % i, x + 93, 463, 146, 16, GOLD)
		else:
			var stop := _btn(
				"В бой!" if poster.current else "Повторить", x + 30, 454, 188, versus.bind(i), true
			)
			stop.tooltip_text = "Кукурузная колода" if i == 1 else db.stages[i][1]
	if page:
		_btn("‹", 20, 296, 59, campaign.bind(0))
	else:
		_btn("›", 1201, 296, 59, campaign.bind(1))
	var pages := _label("%d / 2" % (page + 1), 580, 530, 120, 17, GOLD)
	pages.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn("Колода и магазин", 54, 580, 350, open_deck, true)
	_btn("Лаборатория", 423, 580, 300, lab)
	_btn("Набор • 250 золота", 744, 580, 460, _purchase_pack)
	if p.stage == 8:
		message.text = "Чемпион долины • все восемь этапов пройдены!"


func begin(i: int, practice: bool) -> void:
	print("DIAG HUB_BEGIN %d practice=%s" % [i, practice])
	hide()
	launch.emit(i, practice)


func _sandbox() -> void:
	# Чат 19.12: запуск песочницы ИИ-против-ИИ (глава -3 в start_match).
	hide()
	launch.emit(-3, false)


func _purchase_pack() -> void:
	var before: Dictionary = model.p.owned.duplicate()
	var info := model.pack()
	if before == model.p.owned:
		message.text = info
		return
	reset("В наборе", campaign)
	var slot := 0
	for k in model.p.owned:
		if model.p.owned[k] > before.get(k, 0):
			var x := 97 + slot * 375
			_miniature(k, Vector2(x + 64, 155), 1.60)
			var tile: Control = screen.get_child(-1)
			tile.modulate.a = 0
			tile.create_tween().tween_property(tile, "modulate:a", 1.0, 0.32).set_delay(slot * 0.2)
			_label(db.cards[k].rarity, x, 476, 270, 20, GOLD)
			slot += 1
	_btn("Открыть коллекцию", 466, 564, 330, open_deck, true)
	message.text = info


func open_deck() -> void:
	draft = model.p.deck.duplicate()
	page = 0
	filter = 0
	collection()


func collection() -> void:
	reset("Колода  •  %d карт" % draft.size(), campaign)
	_btn(
		["Все карты", "В коллекции", "В колоде", "Существа", "Заклинания", "Ландшафты"][filter],
		48,
		91,
		236,
		_cycle_filter
	)
	_btn(["Каталог", "По цене", "По редкости", "По фракции"][order], 310, 91, 220, _sort)
	_label("20–30 карт • до 2 копий • до 8 на фракцию в смеси", 552, 98, 435, 15)
	_btn("Сохранить колоду", 1004, 91, 225, _keep, true)
	var keys := []
	for k in db.cards:
		var card: Dictionary = db.cards[k]
		if filter == 1 and not model.p.owned.get(k, 0):
			continue
		if filter == 2 and not draft.has(k):
			continue
		if filter == 3 and not card.hp:
			continue
		if filter == 4 and not k.begins_with("SP"):
			continue
		if filter == 5 and not k.begins_with("L"):
			continue
		keys.append(k)
	if order:
		keys.sort_custom(_compare)
	var pages := maxi(1, ceili(keys.size() / 6.0))
	page = posmod(page, pages)
	for i in 6:
		var index := page * 6 + i
		if index >= keys.size():
			break
		var k: String = keys[index]
		var c: Dictionary = db.cards[k]
		var y := 150 + i * 74
		var price := model.price(k)
		var stock: int = model.p.owned.get(k, 0)
		_box(46, y, 1188, 69, Color("432d2a"))
		_label(
			"%d • %s   %d/%d" % [c.cost, c.name, c.atk, c.hp],
			58,
			y + 2,
			435,
			16,
			Color(SUITS[db.factions[k]])
		)
		_label(c.text, 58, y + 31, 338, 14)
		_btn("Осмотр", 401, y + 12, 96, _inspect.bind(k))
		_btn("−", 510, y + 11, 42, _modify.bind(k, -1)).disabled = not draft.has(k)
		_label("%d / %d" % [draft.count(k), stock], 562, y + 18, 71, 16)
		_btn("+", 632, y + 11, 42, _modify.bind(k, 1)).disabled = (
			draft.count(k) >= mini(2, stock) or draft.size() >= 30
		)
		var cost := "Купить %d" % price[0] if model.unlocked(k) else "Закрыто"
		_btn(cost, 691, y + 11, 160, _trade.bind(k, "gold")).disabled = not (model.unlocked(k))
		_btn("Эхо −%d" % (price[0] / 5), 860, y + 11, 165, _trade.bind(k, "echo")).disabled = not (
			model.unlocked(k)
		)
		_btn("Разбор +%d" % (price[0] / 20), 1034, y + 11, 185, _trade.bind(k, "salvage")).disabled = (
			stock <= maxi(1, draft.count(k))
		)
	_btn("Моя команда", 50, 603, 230, lineup, true)
	_btn("‹", 463, 603, 92, scroll.bind(-1))
	_label("%d / %d" % [page + 1, pages], 608, 606, 110, 20)
	_btn("›", 723, 603, 92, scroll.bind(1))
	message.text = "В колоде / всего. Сделки записываются сразу, колода — по кнопке."


func _trade(k: String, mode: String) -> void:
	var info := model.trade(k, mode)
	collection()
	message.text = info


func scroll(d: int) -> void:
	page += d
	collection()


func _cycle_filter() -> void:
	filter = (filter + 1) % 6
	page = 0
	collection()


func _modify(k: String, delta: int) -> void:
	if delta < 0:
		draft.erase(k)
	else:
		draft.append(k)
	collection()


func _keep() -> void:
	if not model.valid_deck(draft, model.p.owned):
		message.text = "Нужна допустимая колода с бойцом за 1–3. Проверьте количество и фракции карт."
		return
	model.p.deck = draft.duplicate()
	model.save()
	campaign()


func lab() -> void:
	reset("Лаборатория", campaign)
	_label(
		"Используются только экземпляры вне сохранённой колоды. Слияние необратимо.", 60, 113, 1130
	)
	for i in db.recipes.size():
		var r: Array = db.recipes[i]
		var y: int = 185 + i * 83
		_box(49, y, 1182, 70, Color("432d2a"))
		_label(db.cards[r[0]].name + " + " + db.cards[r[1]].name, 65, y + 17, 370, 17)
		_label("→ " + db.cards[r[4]].name, 448, y + 17, 270, 18, MINT)
		_label("%d золота / %d мат." % [r[3], r[2]], 730, y + 17, 230)
		var ready: bool = (
			model.p.gold >= r[3] and model.p.mat >= r[2] and (i != 0 or model.p.stage >= 7)
		)
		for k in r.slice(0, 2):
			if model.p.owned.get(k, 0) - model.p.deck.count(k) < r.slice(0, 2).count(k):
				ready = false
		_btn("Создать" if ready else "Чего не хватает?", 979, y + 12, 225, _combine.bind(i), ready)


func _combine(i: int) -> void:
	var info := model.craft(i)
	lab()
	message.text = info


func _sort() -> void:
	order = (order + 1) % 4
	page = 0
	collection()


func _compare(a: String, b: String) -> bool:
	match order:
		1:
			return db.cards[a].cost < db.cards[b].cost
		2:
			return model.price(a)[0] > model.price(b)[0]
		_:
			return db.factions[a] < db.factions[b]


func _miniature(k: String, at: Vector2, factor: float, source: Dictionary = db) -> void:
	var tile := Mini.new()
	tile.configure(k, source.cards[k], Color(SUITS[db.factions[k]]), 0)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.pivot_offset = Vector2.ZERO
	tile.position = at
	tile.scale = Vector2.ONE * factor
	screen.add_child(tile)


func _inspect(k: String) -> void:
	var c: Dictionary = db.cards[k]
	reset("Книга коллекции", collection)
	_miniature(k, Vector2(161, 107), 1.98)
	if c.hp:
		_pool(k, 0, Rules.magic_for(k, c))
	_label(c.name, 576, 180, 656, 31, GOLD)
	_label(c.rarity + "   •   Энергия %d" % c.cost, 576, 243, 636, 22, MINT)
	var note := _label(c.text, 576, 314, 628, 21)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size.y = 122
	_label(
		"В колоде %d  /  В коллекции %d" % [draft.count(k), model.p.owned.get(k, 0)], 576, 465, 600
	)
	_btn("К колоде", 576, 534, 270, collection, true)


func results(
	chapter: int, won: bool, rounds: int, old_xp: int, first: bool, reward: String
) -> void:
	var title := "Победа" if won else "Поражение"
	if won and chapter == 7:
		title = "Чемпион долины"
	reset(title, campaign)
	_box(94, 130, 1090, 465, Color("392934"))
	_label(
		"%02d   /   %s     •     %d раундов" % [chapter + 1, db.stages[chapter][0], rounds],
		149,
		181,
		810,
		26,
		GOLD
	)
	_label(reward, 149, 255, 980, 19)
	var xp := int(model.p.xp)
	var bar := ProgressBar.new()
	bar.position = Vector2(151, 361)
	bar.size = Vector2(524, 30)
	bar.value = old_xp % 100
	screen.add_child(bar)
	var fill := bar.create_tween()
	if xp / 100 > old_xp / 100:
		fill.tween_property(bar, "value", 100, 0.45)
		fill.tween_property(bar, "value", 0, 0)
		_label("Новый уровень!   +10 эха", 151, 412, 510, 21, MINT)
	fill.tween_property(bar, "value", xp % 100, 0.45)
	_label("Опыт   •   Уровень %d" % (1 + xp / 100), 151, 317, 515, 18)
	if first and won:
		_miniature(db.stages[chapter][3], Vector2(815, 296), 1.05)
	_btn("На карту", 150, 507, 261, campaign, true)
	_btn("Сыграть ещё", 439, 507, 261, begin.bind(chapter, false))
	if chapter == 7 and won:
		_btn("Титры", 777, 507, 252, _credits)
	if model.dirty:
		message.text = "Сохранение не удалось"


func _credits() -> void:
	reset("Конец путешествия", campaign)
	_label("Долина четырёх троп", 319, 192, 780, 44, GOLD)
	_label("Проект JohnnyMarlison   /   Godot 4.4.1", 321, 298, 760, 24)
	_label("Спасибо за прохождение!", 321, 379, 750, 27, MINT)
	_btn("Вернуться в долину", 321, 490, 395, campaign, true)


func _deferred_bestiary(page: int) -> void:
	# Rebuilding the active Control tree inside Button.pressed makes Godot's
	# GUI post-dispatch hover update query the old, detached Control transform.
	call_deferred("_bestiary", page)


func _bestiary(page: int = 0) -> void:
	reset("Бестиарий", home)
	var prefix: String = BESTIARY[page][1]
	var keys := []
	for k in db.cards:
		if k.begins_with(prefix) and int(db.cards[k].get("hp", 0)) > 0:
			keys.append(k)
	keys.sort()
	for t in BESTIARY.size():
		_btn(BESTIARY[t][0], 48 + t * 160, 88, 150, _deferred_bestiary.bind(t), t == page)
	_label(
		"Клик по существу — карта, характеристики, модель и личная книга.",
		48,
		144,
		1180,
		16,
		MINT
	)
	for i in keys.size():
		var k: String = keys[i]
		var c: Dictionary = db.cards[k]
		var x := 48 + i * 202
		var y := 196
		_box(x, y, 190, 240, Color("273047"))
		_icon(Art.card_face(k, c), x + 35, y + 12, 120)
		_label(c.name, x + 8, y + 144, 174, 15, GOLD)
		_label(
			"HP %d   АТК %d   •   %d энерг." % [c.hp, c.atk, c.cost],
			x + 8,
			y + 172,
			174,
			13,
			MINT
		)
		var pick := Button.new()
		pick.flat = true
		pick.position = Vector2(x, y)
		pick.size = Vector2(190, 240)
		pick.tooltip_text = c.text
		pick.pressed.connect(_beast.bind(k, _deferred_bestiary.bind(page), "Бестиарий"))
		screen.add_child(pick)
	message.text = "Фракция «%s» — %d существ. Всего в бестиарии — существа всех фракций." % [
		BESTIARY[page][0], keys.size()
	]


func _beast(key: String, back: Callable, label: String) -> void:
	var content := db.duplicate(true)
	Rules.Book.install(content)
	var demo := Rules.new(content, 1)
	demo._spawn(0, key, 0)
	# Defer teardown until the pressed Control's GUI input dispatch is complete.
	call_deferred("examine", get_parent(), demo.sides[0].row[0], demo, back, label)


## Чат батча-10 (референс HoMM3, окно героя): портрет, уровень и опыт,
## атака/защита, навыки, реликвии и ряд армии с характеристиками.
func _hero() -> void:
	var s := trip.state
	reset("Герой", _world)
	_box(44, 96, 392, 500, Color("2c2333"))
	_icon(Art.find("H%d" % s.hero), 84, 124, 160)
	_label(db.heroes[s.hero], 64, 300, 352, 26, GOLD)
	_label(
		"Уровень %d   •   опыт %d/100" % [trip.hero_level(), int(s.get("xp", 0)) % 100],
		64,
		344,
		352,
		16,
		MINT
	)
	_box(64, 378, 348, 14, Color("221929"))
	var share := int(s.get("xp", 0)) % 100
	if share > 0:
		_box(64, 378, int(348 * share / 100.0), 14, GOLD)
	_label(
		"Атака + %d      Защита + %d" % [int(s.get("atk", 0)), int(s.get("def", 0))],
		64,
		408,
		352,
		18,
		GOLD
	)
	_label("Навыки:   А %d   З %d   Ч %d   Зн %d" % s.traits, 64, 444, 352, 16, MINT)
	var relics := PackedStringArray()
	if s.get("start_owner", -1) == s.hero:
		relics.append(trip.RELICS[s.start_relic])
	for id in s.taken:
		if int(s.sites.get(id, 0)) == 5 and trip.RELICS[s.loot[id]] not in relics:
			relics.append(trip.RELICS[s.loot[id]])
	var list := _label(
		"Реликвии:   " + ("  •  ".join(relics) if relics.size() else "нет"),
		64,
		486,
		352,
		15,
		GOLD
	)
	list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.size.y = 90
	_box(460, 96, 776, 500, Color("192f48"))
	_label("АРМИЯ ГЕРОЯ", 484, 112, 500, 20, GOLD)
	_label("Ряд бойцов • клик — карта, характеристики и модель существа.", 484, 144, 720, 15, MINT)
	var expedition := db.duplicate(true)
	Rules.Book.install(expedition)
	for i in 7:
		var x := 484 + i * 106
		_box(x, 186, 96, 96, Color("302132"))
		if i < s.army.size():
			var k: String = s.army[i]
			_icon(Art.card_face(k, expedition.cards[k]), x + 6, 192, 84)
			var pick := Button.new()
			pick.flat = true
			pick.position = Vector2(x, 186)
			pick.size = Vector2(96, 96)
			pick.tooltip_text = expedition.cards[k].name
			pick.pressed.connect(_beast.bind(k, _hero, "Боец отряда"))
			screen.add_child(pick)
	for i in s.army.size():
		var k: String = s.army[i]
		var c: Dictionary = expedition.cards[k]
		_label(
			"%d.  %s   —   HP %d   АТК %d   •   %d энерг." % [i + 1, c.name, c.hp, c.atk, c.cost],
			484,
			310 + i * 38,
			720,
			15,
			PALE
		)
	message.text = "В отряде %d из 7. Найм — в замке, через жилища." % s.army.size()


func _catalog(n: int) -> void:
	var content := db.duplicate(true)
	Rules.Book.install(content)
	var demo := Rules.new(content, 1)
	var keys := Rules.Book.BOOK.keys() + Rules.Book.FRONTIER.keys()
	demo._spawn(0, keys[n], 0)
	examine(get_parent(), demo.sides[0].row[0], demo)
	_btn("Предыдущий", 610, 592, 170, _catalog.bind(posmod(n - 1, keys.size())))
	_btn("Следующий", 792, 592, 170, _catalog.bind((n + 1) % keys.size()), true)


func examine(board, u: Dictionary, demo = null, origin: Callable = Callable(), label := "") -> void:
	var duel = demo if demo else board.game
	reset(
		label if label != "" else ("Воины фракций" if demo else "Боец на поле"),
		origin if origin.is_valid() else (_world if demo else close_view)
	)
	_box(42, 105, 1196, 389, Color("153444"))
	_box(567, 120, 651, 211, Color("21485a"))
	_box(567, 337, 651, 241, Color("1b2d3c"))
	_box(86, 142, 464, 344, Color("273047"))
	var stage := preload("res://dais.gd").new()
	stage.position = Vector2(318, 297)
	stage.hue = Color(SUITS[u.suit])
	screen.add_child(stage)
	var display := SubViewportContainer.new()
	display.position = Vector2(90, 146)
	screen.add_child(display)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(910, 660) if quality > 0 else Vector2i(455, 330)
	display.scale = Vector2.ONE * (.5 if quality > 0 else 1.0)
	viewport.msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	display.add_child(viewport)
	var lens := Camera3D.new()
	viewport.add_child(lens)
	lens.position = Vector3(0, 2, 5)
	lens.look_at(Vector3.UP * 1.08)
	lens.fov = 36
	var light := DirectionalLight3D.new()
	viewport.add_child(light)
	light.rotation_degrees = Vector3(-40, -30, 0)
	light.light_energy = 1.5
	var actor := preload("res://puppet.gd").new()
	viewport.add_child(actor)
	actor.assemble(board, u)
	actor.rotation.y = -0.45
	var spin := actor.create_tween().set_loops()
	spin.tween_property(actor, "rotation:y", 0.45, 3)
	spin.tween_property(actor, "rotation:y", -0.45, 3)
	_label(u.name, 600, 133, 630, 32, GOLD)
	_label(
		"Атака %d    •    Здоровье %d/%d" % [duel.power(u), u.hp, u.cap], 600, 199, 610, 23, MINT
	)
	# Чат батча-10: цена атаки с учётом «Ускорения» (haste −1 ОД).
	_label("Цена атаки %d   •   Магия %d" % [Rules.price(u), u.magic], 600, 236, 610, 19, GOLD)
	var ability := _label(duel.data.cards[u.key].text, 600, 276, 574, 20)
	ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ability.size.y = 90
	if demo:
		_label("Личная колода", 600, 356, 555, 22, GOLD)
		for j in 5:
			var spell: String = duel.data.cards[u.key].get("book", Rules.POOLS[u.key])[j]
			_label(
				(
					"%d.  %s   •   %d энерг."
					% [j + 1, duel.data.cards[spell].name, duel.data.cards[spell].cost]
				),
				602,
				398 + j * 32,
				590,
				18,
				MINT
			)
	elif u.land >= 0:
		var k: String = "L0%d" % (u.land + 1)
		_miniature(k, Vector2(598, 354), 1.1)
		_label(db.cards[k].name, 774, 383, 438, 24, GOLD)
		var effect := _label(db.cards[k].text, 774, 435, 410, 19)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.size.y = 98
	else:
		_label("Земля не установлена", 600, 390, 555, 22, GOLD)
	_pool(u.key, u.next_card, u.magic, duel.data)
	if not demo:
		_btn("Вернуться в бой", 600, 592, 310, close_view, true)


func close_view() -> void:
	hide()
	for child in screen.get_children():
		child.queue_free()


func versus(i: int) -> void:
	reset("Перед боем", campaign.bind(int(i >= 4)))
	for side in 2:
		var x := 73 + side * 605
		_box(x, 126, 530, 435, Color("8a3545" if side else "176082"))
		var who: String = db.stages[i][0] if side else db.heroes[model.p.hero]
		_label(who, x + 12, 141, 506, 28, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var face := TextureRect.new()
		face.texture = Art.find(
			["H2", "R1", "R2", "R3", "R4", "R5", "H1", "H1"][i] if side else "H%d" % model.p.hero
		)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.size = Vector2(218, 218)
		face.position = Vector2(x + 156, 196)
		screen.add_child(face)
		var cards: Array = Array(db.stages[i][4].split(" ")) if side else model.p.deck
		var shown := []
		for k in Rules.roster(db.cards, cards):
			var tile := TextureRect.new()
			tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tile.texture = Art.find(k)
			tile.tooltip_text = db.cards[k].name + " • " + db.cards[k].text
			tile.position = Vector2(x + 27 + shown.size() * 97, 444)
			tile.size = Vector2(85, 85)
			_box(tile.position.x - 3, 441, 91, 91, Color("30283a"))
			screen.add_child(tile)
			shown.append(k)
			if shown.size() == 5:
				break
	_label("VS", 601, 292, 100, 42, GOLD)
	_btn("Колода", 130, 587, 290, open_deck)
	_btn("Начать бой", 847, 587, 310, begin.bind(i, false), true)
	message.text = "Кукурузная колода" if i == 1 else db.stages[i][1]


func promote(key: String) -> void:
	draft.erase(key)
	draft.push_front(key)
	lineup()


func lineup(offset: int = 0) -> void:
	reset("Состав колоды", collection)
	var team := Rules.roster(db.cards, draft)
	var roster := team.duplicate()
	for k in draft:
		if db.cards[k].hp and k not in roster:
			roster.append(k)
	var hero := TextureRect.new()
	hero.texture = Art.find("H%d" % model.p.hero)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.position = Vector2(58, 177)
	hero.size = Vector2(185, 185)
	_box(45, 164, 211, 265, Color("693b31"))
	screen.add_child(hero)
	var title := _label(db.heroes[model.p.hero], 49, 371, 205, 23, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for n in mini(5, roster.size() - offset):
		var k: String = roster[offset + n]
		var x := 290 + n * 190
		_box(x, 142, 178, 320, Color("382d42"))
		_miniature(k, Vector2(x + 16, 156), 1.1)
		_btn("На первое место" if team.has(k) else "Взять в бой", x + 14, 351, 150, promote.bind(k))
		_btn("Осмотреть", x + 14, 402, 150, _inspect.bind(k))
	if offset > 0:
		_btn("‹", 275, 475, 70, lineup.bind(offset - 5))
	if roster.size() > offset + 5:
		_btn("›", 1150, 475, 70, lineup.bind(offset + 5))
	_label(
		(
			"Бойцы %d–%d из %d"
			% [mini(offset + 1, roster.size()), mini(offset + 5, roster.size()), roster.size()]
		),
		575,
		478,
		335,
		18
	)
	_btn("Изменить колоду", 45, 554, 210, collection, true)
	for i in draft.size():
		_miniature(draft[i], Vector2(281 + i * 30, 547), 0.54)
	message.text = "В бой идут первые семь разных бойцов. Сохраните в редакторе."


func _pool(key: String, next: int, magic: int, source: Dictionary = db) -> void:
	var cards: Array = source.cards[key].get("book", Rules.POOLS[key])
	for i in 5:
		var x := 46 + 103 * i
		var id: String = cards[i]
		var card: Dictionary = source.cards[id].duplicate()
		if id in Rules.SPELL_SHIFT:
			var damage := maxi(1, magic + int(Rules.SPELL_SHIFT[id]))
			card.text = card.text.replace("Магия", str(damage))
		if i == next:
			_box(x - 4, 520, 104, 149, GOLD)
			_label("Следующая", x, 492, 102, 16, GOLD)
		var tile := Mini.new()
		tile.configure(id, card, Color(SUITS[source.factions[id]]), 0)
		tile.pivot_offset = Vector2.ZERO
		tile.scale = Vector2.ONE * 0.73
		tile.mouse_entered.disconnect(tile.lift.bind(true))
		tile.mouse_exited.disconnect(tile.lift.bind(false))
		tile.pressed.connect(card_detail.bind(id, card))
		tile.position = Vector2(x, 526)
		screen.add_child(tile)
	message.text = "Удар по существу даёт следующую карту. После пятой цикл начинается заново."


func flop_book(g) -> void:
	reset("Книга флопа", close_view)
	var a: Dictionary = g.sides[0]
	_box(110, 109, 1060, 486, Color("173c48"))
	_box(146, 130, 142, 142, Color("e5ad58"))
	var portrait := TextureRect.new()
	portrait.texture = Art.find("H%d" % g.hero)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(153, 137)
	portrait.size = Vector2(128, 128)
	screen.add_child(portrait)
	_label(db.heroes[g.hero], 323, 134, 510, 32, GOLD)
	_label(
		"Разыграно %d из 5   •   Бойцов в строю: %d" % [a.meter, g.units(0).size()],
		323,
		191,
		760,
		22
	)
	for i in 5:
		_box(324 + 148 * i, 240, 140, 16, GOLD if i < a.meter else Color("112532"))
		var id: String = a.flop[i]
		var tile := Mini.new()
		var info: Dictionary = db.cards[id].duplicate()
		if id in Rules.SPELL_SHIFT:
			info.text = info.text.replace("Магия", str(g.spell_damage(id)))
		tile.configure(id, info, [Color("6dc2ee"), Color("ffa946"), Color("67dac3")][g.hero], 0)
		tile.mouse_entered.disconnect(tile.lift.bind(true))
		tile.mouse_exited.disconnect(tile.lift.bind(false))
		tile.pressed.connect(card_detail.bind(id, info))
		tile.pivot_offset = Vector2.ZERO
		tile.position = Vector2(155 + 203 * i, 311)
		tile.scale = Vector2.ONE * 1.28
		screen.add_child(tile)
		if not i:
			_label("Следующая", 185, 272, 170, 18, GOLD)
		tile.modulate.a = 0
		tile.create_tween().tween_property(tile, "modulate:a", 1.0, 0.18).set_delay(i * 0.055)
	_label(
		"Каждая пятая карта даёт бесплатный флоп. Атаки и сами флопы не считаются.",
		170,
		553,
		980,
		19,
		MINT
	)
	_btn("Вернуться в бой", 488, 605, 310, close_view, true)


func card_detail(key: String, info: Dictionary) -> void:
	var cover := ColorRect.new()
	cover.color = Color("101120eb")
	cover.size = Vector2(1280, 720)
	screen.add_child(cover)
	var tile := Mini.new()
	tile.configure(key, info, Color(SUITS[db.factions.get(key, info.get("realm", "N"))]), 0)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = Vector2(221, 267)
	tile.pivot_offset = Vector2(66, 94)
	cover.add_child(tile)
	(
		tile
		. create_tween()
		. tween_property(tile, "scale", Vector2.ONE * 2.7, 0.18)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	var notes := Label.new()
	notes.position = Vector2(535, 153)
	notes.size = Vector2(615, 420)
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.add_theme_font_override("font", Letters.face())
	notes.add_theme_font_size_override("font_size", 25)
	notes.text = info.name + "   •   Энергия: %d\n\n" % info.cost + info.text
	if info.hp:
		notes.text += (
			"\n\nЗдоровье %d   •   Атака %d   •   Магия %d\nУдар стоит %d энергии.\n\nКарты за атаки: "
			% [info.hp, info.atk, Rules.magic_for(key, info), int(info.cost)]
		)
		var pool := PackedStringArray()
		for id in info.get("book", Rules.POOLS[key]):
			pool.append(db.cards[id].name if id in db.cards else id)
		notes.text += ", ".join(pool)
	elif key in Rules.EARTH:
		notes.text += "\n\nДайте одному союзнику. Новая земля заменит прежнюю."
	cover.add_child(notes)
	var back := Button.new()
	back.position = Vector2(535, 580)
	back.size = Vector2(300, 54)
	back.text = "Закрыть"
	cover.add_child(back)
	back.pressed.connect(cover.queue_free)


func preview(key: String, info: Dictionary) -> void:
	reset("Карта", close_view)
	card_detail(key, info)
	screen.get_child(-1).tree_exiting.connect(hide, CONNECT_ONE_SHOT)


func _expedition() -> void:
	_choose_realm()


func _journey_battle_results(won: bool, player_lost: Array, enemy_lost: Array) -> void:
	if not String(trip.state.get("outcome", "")).is_empty():
		_game_over()
		return
	reset("Победа!" if won else "Поражение")
	_box(120, 112, 1040, 436, Color("192b40"))
	_label("БИТВА ЗАВЕРШЕНА", 160, 140, 900, 24, GOLD)
	_label("Ваши потери: " + _battle_casualties(player_lost), 160, 210, 950, 20)
	_label("Потери противника: " + _battle_casualties(enemy_lost), 160, 258, 950, 20)
	_label("Опыт героя: +50" if won else "Герой отступил в стартовый город.",
		160, 310, 950, 20, MINT)
	_label("Последствия уже применены к карте.", 160, 358, 950, 18, MINT)
	var next := _btn("Продолжить", 430, 460, 420, _after_journey_battle.bind(won), true)
	next.name = "BattleResultContinue"


func _game_over() -> void:
	var outcome: String = String(trip.state.get("outcome", ""))
	if outcome.is_empty():
		return
	var won := outcome == "victory"
	reset("Итоги партии • победа" if won else "Итоги партии • поражение")
	_box(120, 130, 1040, 430, Color("192b40"))
	_label("ПОБЕДА" if won else "ПОРАЖЕНИЕ", 180, 172, 920, 42, GOLD)
	_label(
		"Вы разбили героя противника и завершили поход на день %d." % int(trip.state.day)
		if won else "Армия героя уничтожена на день %d." % int(trip.state.day),
		180, 250, 920, 26, MINT
	)
	_label("Партия окончена. Ресурсы и потери больше не изменяются.", 180, 318, 920, 22, PALE)
	_btn("Новая партия", 300, 430, 300, _choose_realm, true)
	_btn("Главное меню", 680, 430, 300, home)


func _battle_casualties(ids: Array) -> String:
	if ids.is_empty():
		return "нет"
	var names: PackedStringArray = []
	for id in ids:
		names.append(str(db.cards.get(id, {}).get("name", id)))
	return ", ".join(names)


func _after_journey_battle(won: bool) -> void:
	if won and (
		int(trip.state.get("pending_stats", 0)) > 0
		or int(trip.state.get("pending_levels", 0)) > 0
	):
		_level_screen()
	else:
		_world()


func _resume() -> void:
	if trip.pending >= 0:
		_world()  # плашка «В бой!/Отменить» (§9 — можем отменить)
	elif trip.state.is_empty():
		_choose_realm()
	else:
		_world()


func _icon(texture: Texture2D, x: int, y: int, w: int) -> void:
	var pic := TextureRect.new()
	pic.texture = texture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.position = Vector2(x, y)
	pic.size = Vector2(w, w)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(pic)


func _choose_realm() -> void:
	_setup(0, realm)


func _setup(row: int, index: int) -> void:
	# The setup view edits the existing hub state; Journey remains the authority.
	if row == 0:
		realm = index
	show()
	village.visible = false
	village.frame(false)
	for child in screen.get_children():
		child.hide()
		child.queue_free()
	var setup_view := preload("res://new_game/setup.gd").new()
	screen.add_child(setup_view)
	setup_view.build(self)


func _found() -> void:
	castle = realm
	trip.start(realm, leader, gift, foe_f, foe_h, foe_g)
	_world()


func _travel(action: Callable) -> void:
	action.call()
	_world()


func _march(id: int) -> void:
	trip.move(id)
	if trip.town() >= 0:
		castle = trip.town()
	_world()  # при pending — плашка «В бой!/Отменить»; бой не стартует сам


func _cancel_encounter() -> void:
	trip.cancel()
	_world()


func _arena(stat: int) -> void:
	trip.apply_arena(stat)
	_world()


func _academy(dir: int) -> void:
	trip.apply_academy(dir)
	_world()


func _ext_hire(id: int) -> void:
	trip.ext_hire(id)
	_world()


func _exchange() -> void:
	var s := trip.state
	var h: int = int(s.get("meet", -1))
	if h < 0 or h not in s.party:
		_world()
		return
	reset("Встреча • обмен", _meet_done)
	var content := db.duplicate(true)
	Rules.Book.install(content)
	_label(db.heroes[int(s.hero)] + " (активный)", 60, 96, 540, 22, GOLD)
	_label(db.heroes[h], 700, 96, 540, 22, GOLD)
	var mine: Array = s.army
	var theirs: Array = s.party[h].get("army", [])
	if mine.is_empty():
		_label("нет бойцов", 60, 140, 540, 18)
	for i in mine.size():
		var k: String = String(mine[i])
		var nm: String = String(content.cards.get(k, {}).get("name", k))
		_btn("→ %s • %s" % [k, nm], 60, 134 + 44 * i, 540, _swap.bind(true, i))
	if theirs.is_empty():
		_label("нет бойцов", 700, 140, 540, 18)
	for i in theirs.size():
		var k2: String = String(theirs[i])
		var nm2: String = String(content.cards.get(k2, {}).get("name", k2))
		_btn("← %s • %s" % [k2, nm2], 700, 134 + 44 * i, 540, _swap.bind(false, i))
	_label("Артефакты:", 60, 470, 300, 18, GOLD)
	for slot in 4:
		var y: int = 500 + 34 * slot
		var mc: int = int(s.traits[slot])
		var tc: int = int(s.party[h].get("traits", [0, 0, 0, 0])[slot])
		_label("%s: %d ↔ %d" % [trip.RELICS[slot], mc, tc], 60, y, 330, 16)
		if mc > 0:
			_btn("→ %s" % trip.RELICS[slot], 420, y - 6, 240, _relic.bind(slot, true))
		if tc > 0:
			_btn("← %s" % trip.RELICS[slot], 680, y - 6, 240, _relic.bind(slot, false))
	_btn("Готово", 540, 646, 200, _meet_done, true)


func _route_diag_stage(stage: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		print("VISUAL_DIAG_STAGE hero-transfer-ui " + stage)


func _swap(to_other: bool, index: int) -> void:
	trip.exchange(to_other, index)
	_route_diag_stage("exchange-refresh-begin")
	_exchange()
	_route_diag_stage("exchange-refresh-end")


func _relic(slot: int, to_other: bool) -> void:
	trip.exchange_relic(slot, to_other)
	_route_diag_stage("relic-refresh-begin")
	_exchange()
	_route_diag_stage("relic-refresh-end")


func _meet_done() -> void:
	trip.meet_done()
	_route_diag_stage("world-refresh-begin")
	_world()
	_route_diag_stage("world-refresh-return")


func _level_screen() -> void:
	# P02/H38 (чат 18.12) + п.27 аудита: сначала выбор «+1 атака / +1
	# защита» за уровень, затем выбор одного из двух навыков.
	var s := trip.state
	if int(s.get("pending_stats", 0)) > 0:
		reset("Новый уровень")
		_label(
			"Уровень %d • опыт %d" % [trip.hero_level(), int(s.get("xp", 0))],
			52, 96, 1180, 22, GOLD
		)
		_label("Выберите +1 к показателю за уровень:", 52, 150, 1180, 18)
		_btn(
			"Атака +1  (сейчас %d)" % int(s.get("atk", 0)),
			140, 230, 1000, _stat_pick.bind("atk"), true
		)
		_btn(
			"Защита +1  (сейчас %d)" % int(s.get("def", 0)),
			140, 326, 1000, _stat_pick.bind("def"), true
		)
		_label(
			"Осталось выборов: %d" % int(s.get("pending_stats", 0)),
			52, 470, 1180, 18, GOLD
		)
		return
	if int(s.get("pending_levels", 0)) <= 0 or s.get("level_offer", []).is_empty():
		_world()
		return
	reset("Новый уровень")
	_label(
		"Уровень %d • опыт %d" % [trip.hero_level(), int(s.get("xp", 0))],
		52, 96, 1180, 22, GOLD
	)
	_label("Выберите один из двух навыков — навыки не сбрасываются (H06):", 52, 150, 1180, 18)
	var offer: Array = s.level_offer
	for i in offer.size():
		var id: String = String(offer[i])
		var meta: Array = trip.SKILLS.get(id, [id, ""])
		_btn("%s — %s" % [meta[0], meta[1]], 140, 230 + 96 * i, 1000, _level_pick.bind(id), true)
	var known := ""
	for id in s.get("skills", []):
		if not known.is_empty():
			known += ", "
		known += String(trip.SKILLS.get(id, [id])[0])
	_label("Известно: " + (known if not known.is_empty() else "нет"), 52, 470, 1180, 18, GOLD)


func _level_pick(id: String) -> void:
	trip.pick_skill(id)
	_level_screen()  # остались уровни — снова выбор; иначе уйдёт в _world


func _stat_pick(id: String) -> void:
	trip.pick_stat(id)
	_level_screen()  # статы → навыки → мир


func _confirm_dismiss() -> void:
	# H11 (чат 18.12): подтверждение — армия и артефакты теряются.
	var dialog := ConfirmationDialog.new()
	dialog.title = "Увольнение героя"
	dialog.dialog_text = "Армия и артефакты героя будут потеряны. Уволить?"
	dialog.ok_button_text = "Уволить"
	dialog.cancel_button_text = "Отмена"
	add_child(dialog)
	dialog.confirmed.connect(_dismiss.bind(dialog))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()


func _dismiss(dialog: Node) -> void:
	dialog.queue_free()
	trip.dismiss(trip.state.hero)
	_world()


func _world() -> void:
	_route_diag_stage("world-function-entry")
	var state: Dictionary = trip.state
	_route_diag_stage("world-state-captured")
	var outcome := String(state.get("outcome", "")) if not state.is_empty() else ""
	var mt: int = int(state.get("meet", -1)) if not state.is_empty() else -1
	_route_diag_stage("world-entry outcome=%s meet=%d" % [outcome, mt])
	if not outcome.is_empty():
		_route_diag_stage("world-game-over-begin")
		_game_over()
		_route_diag_stage("world-game-over-end")
		return
	if mt >= 0 and mt in state.party:
		_route_diag_stage("world-meet-exchange-begin")
		_exchange()  # H12: встреча героев — сразу экран обмена
		_route_diag_stage("world-meet-exchange-end")
		return
	_route_diag_stage("world-show-begin")
	show()
	village.visible = false
	_route_diag_stage("village-frame-begin")
	village.frame(false)
	_route_diag_stage("village-frame-end")
	_route_diag_stage("world-clear-begin")
	for child in screen.get_children():
		child.hide()
		screen.remove_child(child)
		child.queue_free()
	_route_diag_stage("world-clear-end")
	var s := trip.state
	var expedition := db.duplicate(true)
	Rules.Book.install(expedition)
	var map := preload("res://atlas.gd").new()
	map.name = "AdventureMap"
	map.trip = trip
	map.board = get_parent()
	map.position = -offset
	map.size = get_viewport().get_visible_rect().size - Vector2(236, 54)
	map.clip_contents = true
	_route_diag_stage("world-map-add-begin")
	screen.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.offset_left = -offset.x
	map.offset_top = -offset.y
	map.offset_right = -offset.x - 236
	map.offset_bottom = -offset.y - 54
	_route_diag_stage("world-map-center-begin")
	map.center_on(s.pos)
	_route_diag_stage("world-map-center-end")
	map.travel.connect(_march)
	map.open_city.connect(_town)
	var hud := preload("res://adventure/hud.gd").new()
	screen.add_child(hud)
	_route_diag_stage("world-hud-build-begin")
	hud.build(self, map)
	_route_diag_stage("world-hud-build-end")
	hud.offset_left = -offset.x
	hud.offset_top = -offset.y
	hud.offset_right = -offset.x
	hud.offset_bottom = -offset.y
	message = hud.status

	# H20 (чат 17.12): внешнее жилище — герой стоит на захваченном жилище.
	var hid: int = -1
	for id18 in s.sites:
		if int(s.sites[id18]) == 18 and id18 in s.taken and int(id18) == int(s.pos):
			hid = int(id18)
			break
	if trip.pending >= 0:
		# §9 «может отменить» (чат 18.12): сила охраны + вход/отмена боя.
		_box(60, 466, 780, 170, Color("1c354de6"))
		_label("Встреча на карте", 80, 480, 740, 20, GOLD)
		var intel := _label(map.report(trip.pending), 80, 508, 740, 48, MINT)
		intel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_btn("В бой!", 80, 574, 240, begin.bind(-2, false))
		_btn("Отменить", 340, 574, 240, _cancel_encounter)
	elif hid >= 0:
		_box(60, 466, 780, 170, Color("1c354de6"))
		var eu18: String = trip.ext_unit()
		var st18: String = trip.ext_status(hid)
		var pool18: int = int(s.get("ext_reserve", {}).get(hid, {}).get(eu18, 0))
		_label("Внешнее жилище — запас %d" % pool18, 80, 480, 740, 20, GOLD)
		var hint18 := _label(
			expedition.cards[eu18].name if st18 == "" else st18, 80, 508, 740, 20, MINT
		)
		hint18.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var hb18 := _btn(
			"Нанять • 150" if st18 == "" else "Недоступно",
			80,
			574,
			240,
			_ext_hire.bind(hid),
			st18 == ""
		)
		hb18.disabled = st18 != ""
		_label(
			"Найм в отряд" if s.army.size() < 7 else "Найм в гарнизон",
			340,
			574,
			480,
			20,
			MINT
		)

	# Объекты §14.22 (чат 18.12): арена/академия — выбор награды плашкой.
	if int(s.get("arena_pending", -1)) >= 0:
		_box(60, 286, 780, 170, Color("1c354de6"))
		_label("Арена — выберите награду (навсегда):", 80, 300, 740, 20, GOLD)
		_btn("+2 Атака", 80, 374, 240, _arena.bind(0))
		_btn("+2 Защита", 340, 374, 240, _arena.bind(1))
	if int(s.get("academy_pending", -1)) >= 0:
		var ay: int = 106 if int(s.get("arena_pending", -1)) >= 0 else 286
		_box(60, ay, 780, 170, Color("1c354de6"))
		_label("Военная академия — 1000 золота:", 80, ay + 14, 740, 20, GOLD)
		_btn("+1 Атака −1 Защита", 80, ay + 88, 240, _academy.bind(0))
		_btn("+1 Защита −1 Атака", 340, ay + 88, 240, _academy.bind(1))


func _realm_short(f: int) -> String:
	# Короткие имена фракций для чипов полосы (REALMS — полные).
	return ["Кукуруза", "Сласти", "Трясина", "Пустошь"][f]


func _town_action(action: Callable) -> void:
	action.call()
	_town(castle)


func _town(target: int = -1) -> void:
	var q := trip.town() if target == -1 else target
	if not trip.owns(q):
		_world()
		return
	castle = q
	var local := trip.town() == q
	var f := trip.faction(q)
	var content := db.duplicate(true)
	Rules.Book.install(content)
	reset("Совет замка", _world)
	# Detach the previous screen immediately so controls retain stable names
	# when switching towns in the same frame; they remain queued for deletion.
	for old in screen.get_children():
		if not old.visible:
			screen.remove_child(old)
	_label(
		"%s №%d • %s" % [_realm_short(f), q + 1, "герой в городе" if local else "удалённо"],
		540,
		30,
		365,
		17,
		GOLD
	)
	_box(10, 90, 886, 401, Color("702539"))
	var s := trip.state
	var level: int = s.levels[q]
	var view := SubViewportContainer.new()
	view.position = Vector2(16, 99)
	screen.add_child(view)
	var town := Town.new()
	view.add_child(town)
	town.build(level, f, trip.district(q))
	# Чат батча-10: каждое жилище открывает СВОЁ окно (раньше непостроенные
	# дублировали «Зал строительства» — council был у трёх жилищ сразу);
	# хулл замка (hulls[0]) — кликабельный «Форт • сводка» на панораме.
	var keep_hit := Lot.new()
	keep_hit.position = view.position
	keep_hit.size = Vector2(town.size)
	keep_hit.hull = town.hulls[0]
	keep_hit.tooltip_text = "Форт • сводка"
	keep_hit.chosen.connect(_fort)
	screen.add_child(keep_hit)
	for j in [2, 3, 4, 0, 1]:
		var hit := Lot.new()
		hit.position = view.position
		hit.size = Vector2(town.size)
		hit.hull = town.hulls[j + 1]
		hit.tooltip_text = town.HOMES[f][j] + " • " + content.cards[trip.ARMY[f][j]].name
		hit.chosen.connect(_recruit.bind(j))
		screen.add_child(hit)
	# Чат 20.12: у Зала строительства не было визуального жилища на
	# панораме замка — хулл hulls[6] (само здание рисуется в orchard.gd
	# после пяти жилищ) кликается в своё окно совета.
	if town.hulls.size() > 6:
		var hall_hit := Lot.new()
		hall_hit.position = view.position
		hall_hit.size = Vector2(town.size)
		hall_hit.hull = town.hulls[6]
		hall_hit.tooltip_text = "Зал строительства"
		hall_hit.chosen.connect(_council)
		screen.add_child(hall_hit)
	_box(902, 99, 360, 479, Color("502332"))
	_label("День %d   •   +%d золота/день" % [s.day, trip.income(q)], 920, 111, 325, 20, GOLD)
	_label("Жилища %d/5	 Хозяйство %d/3" % [level + 2, trip.district(q)], 920, 154, 328, 17)
	_btn("Зал строительства", 918, 198, 160, _council, true)
	_btn("Форт • сводка", 1086, 198, 160, _fort)
	# Чат батча (HoMM3): окно найма — своё жилище (существа фракции не все).
	_btn("Найм • жилище I", 918, 249, 328, _recruit.bind(0))
	_label("Городские службы", 920, 299, 328, 18, GOLD)
	var market_button := _btn("Рынок", 918, 335, 328, _market)
	market_button.name = "TownMarket"
	var tavern_button := _btn("Таверна", 918, 390, 328, _tavern)
	tavern_button.name = "TownTavern"
	_box(12, 493, 884, 154, Color("542030"))
	_town_summary(q, f, content)
	_ranks(q, content, local)
	_town_switcher(q)
	_btn("На карту", 918, 596, 328, _world)
	_wallet()
	var transfer_hint := _label(
		"Перенос: клик или перетаскивание" if local else "Найм в гарнизон • активный герой вне города",
		540,
		58,
		365,
		13,
		MINT
	)
	transfer_hint.name = "TownTransferHint"


func _service_reset(title: String) -> void:
	service_generation += 1
	reset(title, _town.bind(castle))
	for old in screen.get_children():
		if not old.visible:
			screen.remove_child(old)


func _service_btn(
	title: String, x: int, y: int, w: int, action: Callable, selected := false
) -> Button:
	var button := _btn(title, x, y, w, action, selected)
	button.focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(5)
		style.set_border_width_all(2)
		style.border_color = Color("d7b678" if state in ["hover", "focus"] else "8e6b47")
		style.bg_color = Color("614933" if selected else "3a2d29")
		if state == "hover":
			style.bg_color = Color("705138")
		elif state == "pressed":
			style.bg_color = Color("8a6039")
		elif state == "disabled":
			style.bg_color = Color("302b2b")
			style.border_color = Color("594c46")
		elif state == "focus":
			style.draw_center = false
		button.add_theme_stylebox_override(state, style)
	return button


func _market_reason(q: int, building: bool) -> String:
	if not trip.owns(q) or castle != q:
		return "Город недоступен"
	if trip.town() != q:
		return "Для торговли и постройки герой должен быть в этом городе"
	if building:
		if trip.market_built():
			return "Рынок уже построен"
		if trip.pending >= 0:
			return "Действие недоступно во время встречи"
		if trip.state.gold < 500 or trip.state.wood < 3 or trip.state.ore < 3:
			return "Недостаточно ресурсов для постройки"
	else:
		if not trip.market_built():
			return "Сначала постройте рынок"
		if trip.state.gold < 100:
			return "Недостаточно золота"
	return ""


func _market() -> void:
	var q := castle
	if not trip.owns(q):
		_world()
		return
	_service_reset("Рынок")
	_box(60, 111, 1160, 467, Color(["302527", "39262c", "26342e", "29273b"][trip.faction(q)]))
	_label("Торговая лавка • %s №%d" % [_realm_short(trip.faction(q)), q + 1], 90, 129, 950, 23, GOLD)
	var built: bool = trip.market_built()
	var reason := _market_reason(q, not built)
	var status_text := reason
	if reason.is_empty():
		status_text = "Рынок открыт" if built else "Можно построить"
	var status := _label(status_text, 90, 180, 1030, 17, MINT)
	status.name = "MarketStatus"
	if not built:
		_label("Постройка: 500 золота • 3 дерева • 3 руды", 90, 239, 1000, 20)
		var build := _service_btn(
			"Построить рынок", 90, 300, 300, _market_build.bind(q, service_generation), true
		)
		build.name = "MarketBuild"
		build.disabled = not reason.is_empty()
	else:
		for j in 2:
			var resource: String = ["wood", "ore"][j]
			var x := 90 + j * 500
			_box(x, 231, 454, 235, Color("44352e"))
			var glyph := ResourceBadge.new()
			glyph.resource_index = j + 1
			glyph.position = Vector2(x + 20, 244)
			glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
			screen.add_child(glyph)
			_label(["Дерево", "Руда"][j], x + 70, 245, 350, 23, GOLD)
			_label("Количество: 1 • Цена: 100 золота", x + 24, 292, 410, 17)
			_label("После покупки: %d золота" % (int(trip.state.gold) - 100), x + 24, 327, 410, 16, MINT)
			var buy := _service_btn(
				"Купить 1", x + 24, 388, 210,
				_market_buy.bind(q, resource, service_generation), true
			)
			buy.name = "MarketBuy%d" % j
			buy.disabled = not reason.is_empty()
	_wallet()


func _market_build(q: int, generation: int) -> void:
	if generation != service_generation:
		return
	var button := screen.get_node_or_null("MarketBuild") as Button
	if button == null or button.disabled:
		return
	button.disabled = true
	if _market_reason(q, true).is_empty():
		trip.build_market()
	_market()


func _market_buy(q: int, resource: String, generation: int) -> void:
	if generation != service_generation:
		return
	var index := ["wood", "ore"].find(resource)
	if index < 0:
		return
	var button := screen.get_node_or_null("MarketBuy%d" % index) as Button
	if button == null or button.disabled:
		return
	button.disabled = true
	if _market_reason(q, false).is_empty():
		trip.trade(resource)
	_market()


func _tavern_reason(q: int, hero: int) -> String:
	if castle != q or not trip.owns(q):
		return "Город недоступен"
	if trip.town() != q:
		return "Герой должен находиться в этом городе"
	if trip.pending >= 0:
		return "Действие недоступно во время встречи"
	if hero in trip.state.party:
		return "Герой уже нанят"
	if trip.state.gold < 2500:
		return "Недостаточно золота"
	return ""


func _tavern(selected: int = -1) -> void:
	var q := castle
	if not trip.owns(q):
		_world()
		return
	_service_reset("Таверна")
	_box(60, 111, 1160, 467, Color(["302527", "39262c", "26342e", "29273b"][trip.faction(q)]))
	_label("Герои • %s №%d" % [_realm_short(trip.faction(q)), q + 1], 90, 126, 900, 22, GOLD)
	for h in 3:
		var x := 90 + h * 365
		_box(x, 175, 340, 239, Color("44352e" if h != selected else "6a4b32"))
		_icon(Art.find("H%d" % h), x + 17, 194, 100)
		_label(String(db.heroes[h]), x + 128, 197, 200, 18, GOLD)
		_label("2500 золота", x + 128, 232, 200, 16)
		_label("Без армии при найме", x + 128, 270, 200, 14)
		var reason := _tavern_reason(q, h)
		var state_label := _label("Доступен" if reason.is_empty() else reason, x + 17, 305, 306, 14, MINT)
		state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		state_label.size.y = 45
		var choose := _service_btn("Выбрать", x + 17, 355, 306, _tavern.bind(h), h == selected)
		choose.name = "TavernHero%d" % h
	if selected in range(3):
		var reason := _tavern_reason(q, selected)
		var caption := "%s • 2500 золота • %s" % [
			db.heroes[selected], "Доступен" if reason.is_empty() else reason
		]
		var info := _label(caption, 90, 449, 820, 17, GOLD)
		info.name = "TavernStatus"
		var hire := _service_btn("Нанять героя", 90, 502, 300, _tavern_hire.bind(q, selected), true)
		hire.name = "TavernConfirm"
		hire.disabled = not reason.is_empty()
	else:
		_label("Выберите героя для осмотра", 90, 460, 800, 18, MINT)
	_wallet()


func _tavern_hire(q: int, hero: int) -> void:
	var button := screen.get_node_or_null("TavernConfirm") as Button
	if button == null or button.disabled:
		return
	button.disabled = true
	if hero in range(3) and _tavern_reason(q, hero).is_empty():
		trip.select(hero)
	_town(q)


func _wallet() -> void:
	var s := trip.state
	# Чат 19.12: строку кошелька занял ряд тематических иконок ресурсов.
	message.text = ""
	var icons := ResIcons.new()
	icons.position = Vector2(48, 656)
	icons.set_amounts([
		s.gold, s.wood, s.ore,
		s.rare[0], s.rare[1], s.rare[2], s.rare[3],
	])
	screen.add_child(icons)


func _transfer(row: int, key: String) -> void:
	if trip.town() != castle:
		return
	var army: Array = trip.state.army.duplicate()
	var reserve: Array = trip.state.get("garrison", {}).get(castle, []).duplicate()
	trip.station(key, row)
	var changed: bool = (
		army != trip.state.army or reserve != trip.state.get("garrison", {}).get(castle, [])
	)
	_route_diag_stage("town-transfer-refresh-scheduled target=%d changed=%s" % [castle, changed])
	call_deferred("_refresh_town_after_transfer", castle, not changed)


func _refresh_town_after_transfer(target: int, rejected: bool) -> void:
	await get_tree().process_frame
	_route_diag_stage("town-transfer-refresh-begin")
	_town(target)
	if rejected:
		var hint := screen.get_node_or_null("TownTransferHint") as Label
		if hint:
			hint.text = "Перенос невозможен: боец уже там или нет места."
	_route_diag_stage("town-transfer-refresh-end")


func _visiting_hero(q: int) -> int:
	var s: Dictionary = trip.state
	if int(s.pos) == int(s.towns[q]):
		return int(s.hero)
	for h in s.party:
		if int(h) != int(s.hero) and int(s.party[h].get("pos", -1)) == int(s.towns[q]):
			return int(h)
	return -1


func _town_switcher(selected: int) -> void:
	for q in trip.state.towns.size():
		if not trip.owns(q):
			continue
		var button := _btn("", 920 + q * 82, 31, 76, _town.bind(q), q == selected)
		button.name = "TownSwitch%d" % q
		button.icon = Art.find("L0%d" % (trip.faction(q) + 1))
		button.expand_icon = true
		button.tooltip_text = (
			"%s №%d%s" % [trip.REALMS[trip.faction(q)], q + 1, " • выбран" if q == selected else ""]
		)


func _town_summary(q: int, f: int, content: Dictionary) -> void:
	var s: Dictionary = trip.state
	_icon(Art.find("L0%d" % (f + 1)), 22, 504, 48)
	_label("%s №%d" % [_realm_short(f), q + 1], 74, 500, 155, 15, GOLD)
	var income_label := _label("+%d золота / день" % trip.income(q), 74, 520, 155, 14, PALE)
	income_label.name = "TownIncome"
	var construction := (
		"Строили сегодня" if s.built.get(q, 0) == s.day else "Лимит дня свободен"
	)
	if int(s.levels[q]) >= 3 and trip.district(q) >= 3:
		construction = "Кварталы построены"
	var info := _label(construction, 22, 552, 205, 13, MINT)
	info.name = "TownConstructionStatus"
	_label("Жилища %d/5 • запас:" % (2 + int(s.levels[q])), 22, 573, 210, 13, GOLD)
	for i in 5:
		var key: String = trip.ARMY[f][i]
		var built: bool = i < 2 + int(s.levels[q])
		var tile := TextureButton.new()
		tile.name = "TownRecruit%d" % i
		tile.position = Vector2(22 + i * 40, 596)
		tile.size = Vector2(36, 38)
		tile.ignore_texture_size = true
		tile.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tile.texture_normal = Art.card_face(key, content.cards[key])
		tile.modulate = Color.WHITE if built else Color("62606a")
		var stock := int(s.get("reserve", {}).get(key, 0))
		var status := trip.recruit_status(q, i)
		tile.tooltip_text = (
			"%s • запас %d • 150 золота\n%s"
			% [content.cards[key].name, stock, "Доступен" if status.is_empty() else status]
		)
		tile.pressed.connect(_recruit.bind(i))
		screen.add_child(tile)
		_label(str(stock) if built else "—", 22 + i * 40, 625, 36, 12, GOLD)


func _ranks(q: int, content: Dictionary, local: bool) -> void:
	var visitor := _visiting_hero(q)
	var visitor_army: Array = []
	if visitor == int(trip.state.hero):
		visitor_army = trip.state.army
	elif visitor >= 0:
		visitor_army = trip.state.party[visitor].get("army", [])
	for row in 2:
		var y := 499 + row * 73
		var army: Array = visitor_army if row else trip.state.get("garrison", {}).get(q, [])
		var title := "Гарнизон"
		if row:
			title = "Нет героя" if visitor < 0 else String(db.heroes[visitor])
			if visitor >= 0 and not local:
				title += " (не активен)"
		var heading := _label(title, 235, y + 8, 145, 14, GOLD)
		heading.name = "VisitingHeroLabel" if row else "GarrisonLabel"
		if row and visitor >= 0:
			_icon(Art.find("H%d" % visitor), 236, y + 29, 32)
		elif not row:
			_icon(Art.find("L0%d" % (trip.faction(q) + 1)), 236, y + 29, 32)
		for i in 7:
			var x := 376 + i * 73
			_box(x, y, 68, 67, Color("281c2e"))
			var slot := preload("res://rank.gd").new()
			slot.name = "TownRank%d_%d" % [row, i]
			slot.row = row
			slot.position = Vector2(x, y)
			slot.size = Vector2(68, 67)
			slot.disabled = not local
			slot.ignore_texture_size = true
			slot.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			slot.transfer.connect(_transfer)
			screen.add_child(slot)
			if i < army.size():
				var k: String = army[i]
				slot.key = k
				slot.texture_normal = Art.card_face(k, content.cards[k])
				slot.tooltip_text = content.cards[k].name
				slot.pressed.connect(_transfer.bind(row, k))


func _recruit(j: int, from_fort := false) -> void:
	var q := castle
	if not trip.owns(q):
		_world()
		return
	var f := trip.faction(q)
	var homes: Array = Town.HOMES[f]
	if j < 0 or j >= mini(homes.size(), trip.ARMY[f].size()):
		return
	var back := _fort if from_fort else _town.bind(q)
	reset("Палата найма", back)
	for old in screen.get_children():
		if not old.visible:
			screen.remove_child(old)
	var content := db.duplicate(true)
	Rules.Book.install(content)
	var key: String = trip.ARMY[f][j]
	var creature: Dictionary = content.cards[key]
	var s := trip.state
	var built: bool = j < 2 + int(s.levels[q])
	var stock: int = int(s.get("reserve", {}).get(key, 0))
	var reason: String = trip.recruit_status(q, j)
	var local := trip.town() == q
	var to_hero: bool = local and s.army.size() < 7
	_box(42, 100, 1196, 478, Color("19283c"))
	_label(homes[j], 64, 116, 1100, 23, GOLD)
	_icon(Art.card_face(key, creature), 88, 166, 250)
	_label(String(creature.name), 390, 164, 700, 24, GOLD)
	_label(
		"Атака %d  •  Здоровье %d  •  Энергия %d" % [creature.atk, creature.hp, creature.cost],
		390, 208, 720, 18
	)
	var ability := _label(String(creature.get("text", "")), 390, 244, 720, 16, MINT)
	ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ability.size.y = 50
	_label("Запас: %d" % stock, 390, 306, 400, 19, GOLD)
	_label("Количество: 1 • единичный найм", 390, 337, 700, 17)
	_label("Стоимость: %d золота" % trip.RECRUIT_COST, 390, 370, 600, 18, GOLD)
	_label("После найма: %d золота" % (int(s.gold) - trip.RECRUIT_COST), 390, 400, 700, 17)
	var destination := _label(
		"Найм в отряд" if to_hero else "Найм в гарнизон", 390, 433, 700, 18, GOLD
	)
	destination.name = "RecruitDestination"
	var recipient := String(db.heroes[s.hero]) if to_hero else ("Гарнизон города №%d" % (q + 1))
	_label("Получатель: " + recipient, 390, 458, 700, 15, MINT)
	var status := _label("Доступен" if reason.is_empty() else reason, 390, 490, 700, 16, MINT)
	status.name = "RecruitStatus"
	if built:
		var hire := _btn(
			"Нанять • %d" % trip.RECRUIT_COST, 390, 523, 250,
			_hire_from_window.bind(q, j, key, to_hero, s.hero), true
		)
		hire.name = "RecruitConfirm"
		hire.disabled = not reason.is_empty()
	else:
		_btn("В Зал строительства", 390, 523, 250, _council, true)
	_btn("Зал строительства", 870, 595, 345, _council)
	_wallet()


func _hire_from_window(q: int, index: int, key: String, to_hero: bool, hero: int) -> void:
	var button := screen.get_node_or_null("RecruitConfirm") as Button
	if not is_instance_valid(button) or button.disabled:
		return
	button.disabled = true
	var current_hero: bool = trip.town() == q and trip.state.army.size() < 7
	var changed: bool = current_hero != to_hero or (to_hero and trip.state.hero != hero)
	if q != castle or not trip.owns(q) or not trip.recruit_status(q, index).is_empty():
		changed = true
	elif trip.ARMY[trip.faction(q)][index] != key:
		changed = true
	if changed:
		var status := screen.get_node_or_null("RecruitStatus") as Label
		if status:
			status.text = "Условия изменились: обновите окно найма."
		return
	trip.hire(index, q)
	_town(q)


func _fort_input(event: InputEvent, key: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_beast(key, _fort, "Боец отряда")


func _fort() -> void:
	var q := castle
	if not trip.owns(q):
		_world()
		return
	var s := trip.state
	var f := trip.faction(q)
	reset("Форт • сводка", _town.bind(q))
	for old in screen.get_children():
		if not old.visible:
			screen.remove_child(old)
	var content := db.duplicate(true)
	Rules.Book.install(content)
	var homes: Array = Town.HOMES[f]
	var count: int = mini(homes.size(), trip.ARMY[f].size())
	_label("Жилища замка • отстройка и найм", 42, 87, 760, 17, GOLD)
	var rows := maxi(1, ceili(count / 2.0))
	var card_height := mini(137, floori((435.0 - (rows - 1) * 10) / rows))
	var compact := card_height < 130
	for i in count:
		var key: String = trip.ARMY[f][i]
		var creature: Dictionary = content.cards[key]
		var built: bool = i < 2 + int(s.levels[q])
		var stock: int = int(s.get("reserve", {}).get(key, 0))
		var x := 48 + (i % 2) * 592
		if i == count - 1 and count % 2 == 1:
			x = 344
		var y := 118 + int(i / 2) * (card_height + 10)
		_box(x, y, 566, card_height, Color("18304a" if built else "202331"))
		var glyph := HouseGlyph.new()
		glyph.faction = f
		glyph.built = built
		glyph.seed = i
		glyph.position = Vector2(x + 10, y + 8)
		glyph.size = Vector2(34, 34)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(glyph)
		_icon(Art.card_face(key, creature), x + 47, y + (12 if compact else 24), 75 if compact else 95)
		_label(String(homes[i]), x + 148, y + (2 if compact else 8), 402, 17, GOLD)
		_label(String(creature.name), x + 148, y + (20 if compact else 31), 402, 16)
		_label(
			"Атака %d • Здоровье %d • Энергия %d" % [creature.atk, creature.hp, creature.cost],
			x + 148, y + (38 if compact else 54), 402, 15, MINT
		)
		var desc := "Запас: %d • %d золота" % [stock, trip.RECRUIT_COST]
		if not built:
			desc = "Не построено • требуется строительство"
		_label(desc, x + 148, y + (57 if compact else 77), 402, 15, GOLD if built else Color("b8aab2"))
		var reason := trip.recruit_status(q, i)
		_label(
			"Доступно" if reason.is_empty() else reason,
			x + 148, y + (75 if compact else 100), 402, 13, MINT
		)
		var card := Button.new()
		card.name = "FortDwelling%d" % i
		card.flat = true
		card.position = Vector2(x, y)
		card.size = Vector2(566, card_height)
		card.tooltip_text = "%s • %s
ПКМ: сведения о существе" % [homes[i], creature.name]
		card.pressed.connect(_recruit.bind(i, true) if built else _council)
		card.gui_input.connect(_fort_input.bind(key))
		screen.add_child(card)
	_btn("К залу строительства", 870, 588, 345, _council)
	_wallet()


func _building_name(q: int, economy: bool, index: int) -> String:
	if economy:
		return ["Ратуша", "Гильдия купцов", "Казначейство"][index]
	return Town.HOMES[trip.faction(q)][index]


func _building_description(q: int, economy: bool, index: int) -> String:
	if economy:
		return "Базовый доход ступени: %d золота/день; навыки отдельно." % [250, 400, 650][index]
	var key: String = trip.ARMY[trip.faction(q)][index]
	var unit_name: String = Rules.Book.NAMES.get(key, db.cards[key].name)
	return "Открывает жилище: %s. При строительстве запас +1." % unit_name


func _council() -> void:
	var q := castle
	if not trip.owns(q):
		_world()
		return
	reset("Зал строительства", _town.bind(q))
	for old in screen.get_children():
		if not old.visible:
			screen.remove_child(old)
	_label("Жилища", 48, 88, 360, 19, GOLD)
	_label("Хозяйство", 48, 349, 360, 19, GOLD)
	for row in 2:
		var economy := row == 1
		var count := 3 if economy else 5
		for index in count:
			var info: Dictionary = trip.build_preview(q, economy, index)
			var label := "Построено" if info.built else "Предыдущая ступень"
			var tint := Color("d6b675") if info.built else Color("b7a6a7")
			if info.next:
				label = "Доступно" if info.reasons.is_empty() else "Недоступно"
				tint = Color("a9d68d") if info.reasons.is_empty() else Color("efb47d")
				for reason in info.reasons:
					if String(reason).contains("Лимит"):
						label = "Лимит на сегодня"
						tint = Color("9abce0")
					elif String(reason).contains("квартал"):
						label = "Нужен квартал"
						tint = Color("e89d91")
					elif String(reason).contains("не хватает") and label == "Недоступно":
						label = "Не хватает ресурсов"
			var tile = BuildingTile.new()
			tile.name = ("Economy" if economy else "Dwelling") + str(index)
			tile.position = Vector2(48 + index * 240, 120 + row * 261)
			tile.size = Vector2(224, 171)
			tile.faction = trip.faction(q)
			tile.building = index
			tile.economy = economy
			tile.built = info.built
			tile.title = _building_name(q, economy, index)
			tile.state_text = label
			tile.state_color = tint
			tile.tooltip_text = tile.title + "\n" + _building_description(q, economy, index)
			if not info.reasons.is_empty():
				tile.tooltip_text += "\n" + "\n".join(info.reasons)
			if info.built and not economy:
				tile.pressed.connect(_recruit.bind(index))
			else:
				tile.pressed.connect(_building_dialog.bind(q, economy, index))
			screen.add_child(tile)
			if economy and index < 2:
				_label("→", 273 + index * 240, 180 + row * 261, 24, 18, GOLD)
	var status := _label(
		"Одна постройка в день на замок • выберите здание для осмотра", 48, 580, 1140, 16
	)
	status.name = "ConstructionStatus"
	_wallet()


func _building_dialog(q: int, economy: bool, index: int) -> void:
	if q != castle or not trip.owns(q):
		return
	var info: Dictionary = trip.build_preview(q, economy, index)
	var dialog := ConfirmationDialog.new()
	dialog.name = "BuildingConfirmationDialog"
	dialog.title = "Строительство • " + _building_name(q, economy, index)
	var dialog_theme := TownSkin.make()
	dialog_theme.set_stylebox(
		"panel", "Window", TownSkin.box("101f35", "d6ae69", 2)
	)
	dialog.theme = dialog_theme
	dialog.ok_button_text = "Построить"
	dialog.cancel_button_text = "Отмена"
	dialog.min_size = Vector2i(700, 400)
	add_child(dialog)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dialog.add_child(body)
	var portrait = BuildingTile.new()
	portrait.custom_minimum_size = Vector2(200, 171)
	portrait.size = Vector2(200, 171)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait.faction = trip.faction(q)
	portrait.building = index
	portrait.economy = economy
	portrait.built = info.built
	portrait.title = _building_name(q, economy, index)
	portrait.state_text = "Построено" if info.built else "Проект"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(portrait)
	var details := VBoxContainer.new()
	details.custom_minimum_size.x = 350
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(details)
	var title := Label.new()
	title.text = _building_name(q, economy, index)
	title.add_theme_font_size_override("font_size", 20)
	details.add_child(title)
	var effect := Label.new()
	effect.text = _building_description(q, economy, index)
	if not economy:
		var key: String = trip.ARMY[trip.faction(q)][index]
		var unit_name: String = Rules.Book.NAMES.get(key, db.cards[key].name)
		effect.text = "Открывает жилище: %s.\nЗапас при постройке: +1." % unit_name
	else:
		effect.text = (
			"Базовый доход: %d золота/день.\nНавыки учитываются отдельно."
			% [250, 400, 650][index]
		)
	details.add_child(effect)
	var req := Label.new()
	req.name = "BuildingRequirements"
	req.text = "Построено"
	if not info.built:
		var previous := "нет" if economy and index == 0 else _building_name(q, economy, index - 1)
		req.text = "Предыдущая ступень: " + previous
		if economy and index > 0:
			req.text += "\nВоенный квартал: уровень %d" % index
		req.text += "\nЛимит дня: "
		req.text += "исчерпан" if trip.state.built.get(q, 0) == trip.state.day else "свободен"
		if not info.reasons.is_empty():
			req.text += "\n" + "\n".join(info.reasons)
	details.add_child(req)
	var costs := Label.new()
	costs.name = "BuildingCosts"
	if info.cost.is_empty():
		costs.text = "Стоимость будет известна для следующей ступени."
	else:
		var c: Array = info.cost
		var s := trip.state
		var template := ("Стоимость / в наличии / остаток\nЗолото: %d / %d / %d"
			+ "\nДерево: %d / %d / %d\nРуда: %d / %d / %d")
		costs.text = template % [
			c[0], s.gold, s.gold - c[0], c[1], s.wood, s.wood - c[1], c[2], s.ore, s.ore - c[2]
		]
		if not economy and c[0] == 100:
			var f := trip.faction(q)
			costs.text += "\nРедкий ресурс: 1 / %d / %d" % [s.rare[f], s.rare[f] - 1]
	details.add_child(costs)
	var can_build: bool = info.next and info.reasons.is_empty() and not info.built
	dialog.set_meta("quoted_cost", info.cost.duplicate())
	dialog.get_ok_button().disabled = not can_build
	dialog.confirmed.connect(_confirm_build.bind(q, economy, index, dialog))
	dialog.canceled.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(700, 430))


func _confirm_build(q: int, economy: bool, index: int, dialog: ConfirmationDialog) -> void:
	if not is_instance_valid(dialog) or dialog.has_meta("used"):
		return
	dialog.set_meta("used", true)
	var valid := q == castle and trip.owns(q)
	var info: Dictionary = trip.build_preview(q, economy, index) if valid else {}
	if (
		not valid
		or not info.get("next", false)
		or not info.get("reasons", []).is_empty()
		or info.get("cost", []) != dialog.get_meta("quoted_cost", [])
	):
		var reason := "Выбран другой город или ступень."
		if valid and not info.get("reasons", []).is_empty():
			reason = "; ".join(info.reasons)
		elif valid and info.get("cost", []) != dialog.get_meta("quoted_cost", []):
			reason = "Стоимость изменилась; проверьте её ещё раз."
		dialog.queue_free()
		_council()
		var failure := screen.get_node_or_null("ConstructionStatus") as Label
		if failure:
			failure.text = "Не построено: " + reason
		return
	var tier: int = trip.district(q) if economy else int(trip.state.levels[q])
	trip.build(q, economy)
	var new_tier: int = trip.district(q) if economy else int(trip.state.levels[q])
	dialog.queue_free()
	_council()
	var result := screen.get_node_or_null("ConstructionStatus") as Label
	if result:
		result.text = trip.note if new_tier == tier + 1 else "Постройка не выполнена."
