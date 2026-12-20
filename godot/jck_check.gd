extends SceneTree
## Headless-проверки JCK-правил (GDD v0.3 §13) — эталон: tests/test_jck_engine.py.
## Запуск: godot --headless --path godot --script res://jck_check.gd
## CI: печатает JCK_OK при успехе, JCK_FAIL <n> при провале.

const Rules = preload("res://jck_rules.gd")
const Book = preload("res://grimoire.gd")

var fails := 0
var content: Dictionary = {}


func _init() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("cards"):
		print("JCK_FAIL data")
		quit(1)
		return
	content = parsed
	_test_energy()
	_test_summon_costs()
	_test_damage_formula()
	_test_hero_pct()
	_test_shield()
	_test_crit()
	_test_spell_bypass_def()
	_test_no_cap_growth()
	_test_commit_limit()
	_test_taunt()
	_test_counter()
	_test_r01_draw()
	_test_round_limit()
	_test_traits()
	_test_book_pool()
	_test_book_status()
	_test_flop()
	_test_flup_enabled()
	_test_multi_attack()
	_test_roster_seven()
	_test_poison_owner_end()
	_test_freeze()
	_test_atomic()
	_test_win()
	_test_return_to_hand()
	_test_determinism()
	_test_ai_duel()
	_test_turn_deploy_and_unknown_card()
	_test_status_stack_interaction()
	_test_enemy_hero_modifiers()
	_test_ai_taunt_target()
	if fails == 0:
		print("JCK_OK")
		quit(0)
	else:
		print("JCK_FAIL ", fails)
		quit(1)


func check(cond: bool, name: String) -> void:
	if cond:
		print("  ok   ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func battle(hand0: Array, hand1: Array, seed_v: int = 1) -> Rules:
	var g = Rules.new(content, seed_v)
	g.sides[0].hand = hand0.duplicate()
	g.sides[1].hand = hand1.duplicate()
	g.sides[0].support = []
	g.sides[1].support = []
	return g


func row0(g: Rules) -> Array:
	return g.units(0)


func row1(g: Rules) -> Array:
	return g.units(1)


# ---------------------------------------------------------------- EN: энергия

func _test_energy() -> void:
	var g = battle(["C01"], ["S01"])
	check(g.sides[0].energy == 3, "EN01 старт3")
	check(g.act("play", 0, 0), "EN04 первый призыв платный")
	check(g.sides[0].energy == 1, "EN01 после призыва C01 (3-2=1)")
	check(g.act("end"), "ход1 завершается")
	check(g.sides[1].energy == 3, "EN01 свежая энергия соперника")
	check(g.act("end"), "ход2 завершается")
	check(g.sides[0].energy == 4, "EN01 +1 за свой ход")
	for i in 30:
		g.act("end")
	check(g.sides[g.active].energy == 10, "EN01 потолок 10")


func _test_summon_costs() -> void:
	var g = battle(["C01", "C01"], ["S01"])
	check(g.act("play", 0, 0), "призыв C01")
	check(g.sides[0].energy == 1, "энергия1 осталась")
	var hand_before: int = g.sides[0].hand.size()
	check(not g.act("play", 0, 1), "второй C01 не по карману")
	check(g.sides[0].hand.size() == hand_before, "O05 рука не изменилась")
	check(g.sides[0].energy == 1, "O05 энергия не изменилась")


# ---------------------------------------------------------------- F: формулы

func _test_damage_formula() -> void:
	var g = battle(["C01"], ["S01"])
	g.act("play", 0, 0)
	g.act("end")
	g.act("play", 0, 0)
	g.act("end")
	var att = row0(g)[0]
	var tgt = row1(g)[0]
	tgt["def"] = 50
	var hp: int = tgt.hp
	g.act("attack", int(att.lane), int(tgt.lane))
	# чат 19.12: C01 atk3, флюп себе +1 (союзников нет) → 4 × 50% = 2 (floor)
	check(hp - int(tgt.hp) == 2, "F01/F03 атака4 × защита50%% = 2")

	var g2 = battle(["C01"], ["S01"])
	g2.act("play", 0, 0)
	g2.act("end")
	g2.act("play", 0, 0)
	g2.act("end")
	var t2 = row1(g2)[0]
	t2["def"] = 100
	var hp2: int = t2.hp
	g2.act("attack", 0, int(t2.lane))
	check(int(t2.hp) == hp2, "F09 урон0 при защите100%%")
	check(g2.last_action == "attack", "F09 попадание засчитано")


func _test_hero_pct() -> void:
	# P01 (чат 18.12): личные атака/защита героя — прямые % на урон.
	var g = battle(["C01"], ["S01"])
	g.hero_atk = 10
	var t = {"shield": false, "def": 0, "hp": 100, "side": 1}
	var d: int = g._damage(t, 100, "physical")
	check(d == 110, "P01 атака героя +10%% → урон 110")
	var p = {"shield": false, "def": 0, "hp": 100, "side": 0}
	g.hero_def = 20
	var d2: int = g._damage(p, 100, "physical")
	check(d2 == 80, "P01 защита героя 20%% → входящий 80")
	var t3 = {"shield": false, "def": 50, "hp": 100, "side": 1}
	g.hero_atk = 10
	g.hero_def = 0
	var d3: int = g._damage(t3, 100, "physical")
	check(d3 == 55, "P01+F03: атака10%% доходит до55 после защиты50%%")
	var t4 = {"shield": false, "def": 0, "hp": 100, "side": 1}
	var d4: int = g._damage(t4, 100, "magic")
	check(d4 == 110, "P01 магия игрока тоже ×1.10 (интерпретация §8)")


func _test_shield() -> void:
	var g = battle(["C04"], ["C05"])
	g.act("play", 0, 0)
	g.act("end")
	check(g.act("play", 0, 0), "C05 со щитом (старая игра)")
	g.act("end")
	var tgt = row1(g)[0]
	var hp: int = tgt.hp
	g.act("attack", 0, int(tgt.lane))
	check(bool(tgt.shield) == false and int(tgt.hp) == hp, "F05 щит поглощает первое попадание")
	g.act("end")
	g.act("end")
	g.act("attack", 0, int(tgt.lane))
	check(int(tgt.hp) == hp - 1, "F05 второй удар проходит")


func _test_crit() -> void:
	var found := false
	for seed_v in 80:
		var g = battle(["N02"], ["I03"], seed_v + 1)
		g.act("play", 0, 0)
		g.act("end")
		g.sides[1].energy = 10
		g.act("play", 0, 0)
		g.act("end")
		g.sides[0].energy = 10
		var tgt = row1(g)[0]
		var hp: int = tgt.hp
		g.act("attack", 0, int(tgt.lane))
		# Броня1 I03 (чат 19.12): N02 atk4, крит 4×2=8 ×99% → 7
		if hp - int(tgt.hp) == 7:
			found = true
			break
	check(found, "F04 крит N02 12%%×2 находится за 80 seed")


func _test_spell_bypass_def() -> void:
	var g = battle(["SP01"], ["S01"])
	g.act("end")
	g.act("play", 0, 0)
	g.act("end")
	var tgt = row1(g)[0]
	tgt["def"] = 90
	check(g.act("play", 0, int(tgt.lane)), "SP01 летит в цель")
	check(int(tgt.cap) - int(tgt.hp) == 3, "F06 заклинание обходит защиту (3 урона)")


func _test_no_cap_growth() -> void:
	var g = battle(["C01", "SP11"], ["S01"])
	g.act("play", 0, 0)
	g.sides[0].energy = 10
	var ally = row0(g)[0]
	var idx: int = g.sides[0].hand.find("SP11")
	check(g.act("play", idx, int(ally.lane)), "SP11 применён")
	check(int(ally.hp) == int(ally.cap), "F07 без роста максимума — лечение до потолка")


# ---------------------------------------------------------------- EN/K37: поле

func _test_commit_limit() -> void:
	var g = battle(["C01", "C04", "C05", "C02", "C03", "C06"], [])
	g.sides[0].commit = 5          # правило проверяем с явным лимитом
	g.sides[0].energy = 30
	var ok := true
	for key in ["C01", "C04", "C05", "C02"]:
		var idx: int = g.sides[0].hand.find(key)
		ok = g.act("play", idx, g._first_free_slot()) and ok
	check(ok and row0(g).size() == 4, "EN03 четыре позиции заняты")
	var idx3: int = g.sides[0].hand.find("C03")
	check(not g.act("play", idx3, 0), "EN03 позиция занята")
	var dead1 = row0(g)[0]
	dead1.hp = 0
	g._clean()
	var idx3b: int = g.sides[0].hand.find("C03")
	check(g.act("play", idx3b, g._first_free_slot()), "K37 3 активных +1 сброшенный < 5")
	var dead2 = row0(g)[0]
	dead2.hp = 0
	g._clean()
	var idx6: int = g.sides[0].hand.find("C06")
	check(not g.act("play", idx6, g._first_free_slot()), "K37 3+2 = 5 → призыв запрещён")
	check(g.sides[0].hand.has("C06"), "O05 карта осталась в руке")


func _test_taunt() -> void:
	var g = battle(["C01", "B04"], ["C05", "C04"])
	g.act("play", 0, 0)
	g.act("end")
	g.sides[1].energy = 10
	g.act("play", 0, 0)  # C04 → слот0
	g.act("play", 0, 1)  # C05 → слот1 (проводка)
	g.act("end")
	g.sides[0].energy = 10
	check(not g.act("attack", 0, 1), "L03 мимо провокации нельзя (C04)")
	check(g.act("attack", 0, 0), "L03 по провокации (C05) — можно")
	g.sides[0].energy = 10
	var idx_b04: int = g.sides[0].hand.find("B04")
	check(g.act("play", idx_b04, g._first_free_slot()), "B04 призван")
	var b04 = null
	for u in row0(g):
		if u.key == "B04":
			b04 = u
	check(b04 != null and g.act("attack", int(b04.lane), 1), "B04 игнорирует провокацию")

	var g2 = battle(["I03"], ["S01"])
	g2.sides[0].energy = 10
	g2.act("play", 0, 0)
	g2.act("end")
	g2.act("play", 0, 0)
	g2.act("end")
	check(not g2.act("attack", 0, 0), "I03 не может атаковать")


func _test_counter() -> void:
	var g = battle(["C01", "C04"], ["S01"])
	g.act("play", 0, 0)
	g.act("play", 0, 1)
	g.act("end")
	g.act("play", 0, 0)
	g.act("end")
	var att = row0(g)[0]
	var att2 = row0(g)[1]
	var tgt = row1(g)[0]
	var hp_att: int = att.hp
	g.act("attack", int(att.lane), int(tgt.lane))
	check(int(att.hp) == hp_att - 1, "H25 S01 контратакует (Ответ1 = 1 урон)")
	check(int(g.sides[1].counter) == 0, "H25 бюджет контратак израсходован")
	var hp2: int = att2.hp
	g.act("attack", int(att2.lane), int(tgt.lane))
	check(int(att2.hp) == hp2, "H25 второй атаке в раунде контратаки нет")
	g.act("end")
	check(int(g.sides[1].counter) == 1, "H25 бюджет восстановлен на своём ходу")

	var g3 = battle(["I02"], ["S01"])
	g3.sides[0].energy = 10
	g3.act("play", 0, 0)
	g3.act("end")
	g3.act("play", 0, 0)
	g3.act("end")
	g3.sides[0].energy = 10
	var i02 = row0(g3)[0]
	var foe = row1(g3)[0]
	var hp_i: int = i02.hp
	g3.act("attack", int(i02.lane), int(foe.lane))
	check(int(i02.hp) == hp_i, "I02 не провоцирует контратаку")


# ---------------------------------------------------------------- R: карты

func _test_r01_draw() -> void:
	# Чат 18.12 (сверено со старой battle.gd: `if hit: _reward(u)`):
	# карту личного набора даёт КАЖДАЯ атака, включая повторные.
	var g = battle(["C01", "C04", "C05"], ["S01"])
	g.act("play", 0, 0)
	g.act("play", 0, 1)
	g.act("end")
	g.act("play", 0, 0)
	g.act("end")
	g.sides[0].energy = 10
	var att = row0(g)[0]
	var att2 = row0(g)[1]
	var tgt = row1(g)[0]
	tgt.hp = 100
	var hand0: int = g.sides[0].hand.size()
	g.act("attack", int(att.lane), int(tgt.lane))
	check(g.sides[0].hand.size() == hand0 + 1, "R01 первая атака → карта личного набора")
	check(g.sides[0].hand.has("SP03"), "R01 карта из пула C01 (POOLS[C01][0])")
	check(int(att.next_card) == 1, "R02 индекс личного набора сдвинулся")
	var hand1: int = g.sides[0].hand.size()
	g.act("attack", int(att.lane), int(tgt.lane))
	check(g.sides[0].hand.size() == hand1 + 1, "R01b ПОВТОРНАЯ атака → тоже карта пула")
	check(int(att.next_card) == 2, "R02b цикл сдвинулся второй раз")
	var hand2: int = g.sides[0].hand.size()
	g.act("attack", int(att2.lane), int(tgt.lane))
	check(g.sides[0].hand.size() == hand2 + 1, "R01c атака другого существа → его пул")
	check(int(att2.next_card) == 1, "R02c цикл второго бойца сдвинулся")


func _test_round_limit() -> void:
	# Шаг маршрут: journey ставит встрече round_limit=100; по истечении лимита
	# побеждает соперник — как в battle.gd `_begin`.
	var g = battle([], [])
	g.round_limit = 1
	check(g.act("end"), "RND первый ход завершается")
	check(g.act("end"), "RND ход соперника завершается")
	check(g.winner == 1, "RND лимит раундов исчерпан → победа соперника")
	check(not g.act("end"), "RND после лимита ходы запрещены")


func _test_traits() -> void:
	# Реликты маршрута (journey state.traits = [сила, hp, магия, энергия]) —
	# усиливают только игрока, как в battle.gd (power/_spawn/magic/энергия).
	var g = battle(["C01", "SP01"], ["S01"])
	g.traits = [2, 1, 1, 1]
	g.sides[0].energy = 10
	check(g.act("play", 0, 0), "TRAIT призыв C01")
	var u = row0(g)[0]
	check(int(u.hp) == int(g.cards["C01"].hp) + 2, "TRAIT hp +2 (traits[1])")
	check(int(u.cap) == int(u.hp), "TRAIT cap синхронен с hp")
	check(
		int(u.magic) == Rules.magic_for("C01", g.cards["C01"]) + 1,
		"TRAIT магия +1 (traits[2])"
	)
	g.traits = [0, 1, 1, 1]
	var pow0: int = g.power(u)
	g.traits = [2, 1, 1, 1]
	check(g.power(u) - pow0 == 2, "TRAIT сила +2 (traits[0])")
	# энергия: следующий ход игрока учитывает traits[3]
	var g2 = battle([], [])
	g2.traits = [0, 0, 0, 1]
	check(g2.act("end"), "TRAIT ход завершён")
	check(g2.act("end"), "TRAIT ход соперника завершён")
	check(int(g2.sides[0].energy) == 5, "TRAIT энергия 3+1+1=5 (traits[3])")


func _test_book_pool() -> void:
	# grimoire.install (встреча на карте) пишет существам личную книгу book —
	# пул R01 берётся из неё, а не из общего POOLS (battle.gd `_reward`).
	var db: Dictionary = content.duplicate(true)
	db.cards["C01"]["book"] = ["L02", "SP11", "SP01", "SP06", "SP02"]
	var g = Rules.new(db, 7)
	g.sides[0].hand = ["C01"]
	g.sides[1].hand = ["S01"]
	g.sides[0].support = []
	g.sides[1].support = []
	g.sides[0].energy = 10
	check(g.act("play", 0, 0), "BOOK призыв C01")
	check(g.act("end"), "BOOK ход завершён")
	check(g.act("play", 0, 0), "BOOK призыв S01 соперником")
	check(g.act("end"), "BOOK ход соперника завершён")
	g.sides[0].energy = 10
	var att = row0(g)[0]
	var tgt = row1(g)[0]
	tgt.hp = 100
	check(g.act("attack", int(att.lane), int(tgt.lane)), "BOOK атака проходит")
	check(g.sides[0].hand.has("L02"), "BOOK первая карта — из личной книги (L02)")
	check(not g.sides[0].hand.has("SP03"), "BOOK общий POOLS[C01][0]=SP03 не выдан")


func _test_book_status() -> void:
	# Чат батча (п.5+п.6): книжные заклинания срабатывают при сыгровке,
	# «Ускорение» (haste) удешевляет атаку существа на 1 ОД.
	var db: Dictionary = content.duplicate(true)
	Book.install(db)
	var g = Rules.new(db, 11)
	g.sides[0].hand = ["C01", "Frenzy Ring", "Magic Ring"]
	g.sides[1].hand = ["S01"]
	g.sides[0].support = []
	g.sides[1].support = []
	g.sides[0].energy = 10
	check(g.act("play", 0, 0), "BST призыв C01")
	var fri: int = g.sides[0].hand.find("Frenzy Ring")
	check(fri >= 0, "BST Frenzy Ring в руке (install)")
	check(g.act("play", fri, 0), "BST Frenzy Ring сыгран")
	var att = row0(g)[0]
	check(int(att.get("haste", 0)) == 3, "BST haste=3 после сыгровки")
	check(not bool(att.tired), "BST ускорение снимает усталость")
	check(g.act("end"), "BST ход завершён")
	check(g.act("play", 0, 0), "BST призыв S01 соперником")
	check(g.act("end"), "BST ход соперника завершён")
	g.sides[0].energy = 5
	att = row0(g)[0]
	var tgt = row1(g)[0]
	tgt.hp = 100
	check(int(att.attack_cost) == 2, "BST базовая цена атаки C01 = 2")
	check(g.act("attack", int(att.lane), int(tgt.lane)), "BST атака с haste проходит")
	check(int(g.sides[0].energy) == 4, "BST haste удешевляет атаку на 1 ОД (5−1)")
	var mri: int = g.sides[0].hand.find("Magic Ring")
	check(mri >= 0, "BST Magic Ring в руке")
	check(g.act("play", mri, int(tgt.lane)), "BST Magic Ring сыгран на врага")
	check(int(tgt.get("weak", 0)) == 2, "BST ярость: weak=2 у цели")
	check(int(tgt.get("shield", false)) == 0, "BST ярость снимает щит")


func _test_flop() -> void:
	# Аудит заглушек: флоп включён — 5 разыгрываний дают F-карту, сама F не
	# даёт деления (K36); очередь — цикл K34.
	var g = battle(["C01", "SP06", "SP02", "L01", "L02"], [])
	g.sides[0].energy = 30
	g.sides[0].flop = ["F03"]  # очередь на тест
	g.act("play", 0, 0)  # призыв — шаг 1
	check(int(g.sides[0].meter) == 1, "флоп: призыв даёт деление")
	var idx6: int = g.sides[0].hand.find("SP06")
	g.act("play", idx6, 0)
	var idx2: int = g.sides[0].hand.find("SP02")
	g.act("play", idx2, 0)
	check(int(g.sides[0].meter) == 3, "флоп: три шага накоплены")
	var idxl1: int = g.sides[0].hand.find("L01")
	g.act("play", idxl1, 1)
	var idxl2: int = g.sides[0].hand.find("L02")
	g.act("play", idxl2, 2)
	check(int(g.sides[0].meter) == 0, "флоп: после пяти шагов счётчик сброшен")
	check("F03" in g.sides[0].hand, "флоп: F-карта выдана из очереди")
	g.sides[0].energy = 30
	var idxf: int = g.sides[0].hand.find("F03")
	g.act("play", idxf, 0)
	check(int(g.sides[0].meter) == 0, "флоп: F-карта не даёт деления")
	check(not ("F03" in g.sides[0].hand), "флоп: F-карта сыграна")


func _test_flup_enabled() -> void:
	# Чат 19.12: «Флюп»-эффекты существ включены («карта играет как
	# написано», §14#1): первая атака за ход применяет эффект N01 (+1 энергия).
	var g = battle(["N01"], ["I03"])
	g.act("play", 0, 0)  # N01 стоимость2 → энергия1
	g.act("end")
	g.sides[1].energy = 10
	var i1: int = g.sides[1].hand.find("I03")
	g.act("play", i1, 0)
	g.act("end")
	g.sides[0].energy = 5
	var att = row0(g)[0]
	var tgt = row1(g)[0]
	check(g.act("attack", int(att.lane), int(tgt.lane)), "N01 атака проходит")
	# −2 цена атаки, +1 «Флюп» → 5-2+1 = 4
	check(int(g.sides[0].energy) == 4, "флюп включён: −2 атака +1 N01 (5-2+1)")


func _test_multi_attack() -> void:
	# Чат 17.12: существо атакует сколько раз, пока хватает энергии (старая игра).
	var g = battle(["N02"], ["I03"])
	g.act("play", 0, 0)  # N02 стоимость3
	g.act("end")
	g.sides[1].energy = 10
	var i1: int = g.sides[1].hand.find("I03")
	g.act("play", i1, 0)
	g.act("end")
	g.sides[0].energy = 10
	var att = row0(g)[0]
	var tgt = row1(g)[0]
	tgt.hp = 100
	check(g.act("attack", int(att.lane), int(tgt.lane)), "1-я атака")
	var hp1: int = int(tgt.hp)
	check(not att.tired, "атака не утомляет существо")
	check(int(g.sides[0].energy) == 7, "энергия 10-3")
	check(g.act("attack", int(att.lane), int(tgt.lane)), "2-я атака тем же существом")
	check(int(tgt.hp) < hp1, "цель получила урон второй раз")
	check(int(g.sides[0].energy) == 4, "энергия 10-3-3")


func _test_roster_seven() -> void:
	# E06/чат 17.12: отряд вмещает до7, лимит K37 = вместимость.
	var g = battle([], [])
	var team: Array = g._roster(["C01", "C02", "C03", "C04", "C05", "C06", "S01"])
	check(team.size() == 7, "E06 отряд вмещает7")
	check(String(team[0]) == "C01", "стартовый — первый стоимостью ≤3")
	check(int(g.sides[0].commit) == 7, "лимит K37 = вместимость отряда")
	# side.roster заполняется существами колоды (checks.gd roads: roster.size()==3)
	var g2 = Rules.new(content, 3, 0, 0, ["C01", "C02", "SP01", "S01", "SP06"])
	check(g2.sides[0].roster.size() == 3, "ROSTER side.roster =3 существа колоды")
	check(
		g2.sides[0].roster.has("C01") and g2.sides[0].roster.has("S01"),
		"ROSTER состав верен (только существа)"
	)


func _test_poison_owner_end() -> void:
	var g = battle(["B01"], ["I03"])
	g.sides[0].energy = 10
	g.act("play", 0, 0)
	g.act("end")
	g.sides[1].energy = 10
	g.act("play", 0, 0)
	g.act("end")
	var att = row0(g)[0]
	var tgt = row1(g)[0]
	var hp: int = tgt.hp
	g.act("attack", int(att.lane), int(tgt.lane))
	# Броня1 I03 (чат 19.12): B01 атака4 ×99% → 3
	check(int(tgt.poison) == 3 and int(tgt.hp) == hp - 3, "яд наложен, тикает не сразу")
	g.act("end")
	check(int(tgt.hp) == hp - 4 and int(tgt.poison) == 2, "O02 тик яда в конце хода наложившего")

	var g2 = battle(["I03"], ["B01"])
	g2.sides[0].energy = 10
	g2.act("play", 0, 0)
	g2.act("end")
	g2.sides[1].energy = 10
	g2.act("play", 0, 0)
	g2.act("end")
	g2.act("end")  # ход0 пропускаем — B01 готов со2-го хода
	var me = row0(g2)[0]
	var foe = row1(g2)[0]
	var hp2: int = me.hp
	g2.act("attack", int(foe.lane), int(me.lane))
	check(int(me.poison) == 3, "яд от соперника наложен")
	g2.act("end")  # конец хода наложившего (сторона1)
	# −3 атака (Броня1 I03), −1 тик яда
	check(int(me.hp) == hp2 - 4 and int(me.poison) == 2, "O02 чужой яд тикает в конце чужого хода")


func _test_freeze() -> void:
	var g = battle(["C01"], ["S01", "SP04"])
	g.act("play", 0, 0)
	g.act("end")
	g.sides[1].energy = 10
	g.act("play", 0, 0)
	var idx: int = g.sides[1].hand.find("SP04")
	check(g.act("play", idx, 0), "SP04 заморозил C01")
	g.act("end")
	var att = row0(g)[0]
	var tgt = row1(g)[0]
	check(bool(att.tired), "замороженный пропускает ход")
	check(not g.act("attack", int(att.lane), int(tgt.lane)), "атака замороженного запрещена")
	g.act("end")
	g.act("end")
	check(not bool(att.tired), "заморозка снята к следующему ходу")


func _test_atomic() -> void:
	var g = battle(["SP01"], [])
	var hand := str(g.sides[0].hand)
	var energy: int = g.sides[0].energy
	check(not g.act("play", 0, 0), "O05 заклинание без цели отклонено")
	check(str(g.sides[0].hand) == hand and g.sides[0].energy == energy, "O05 состояние не изменилось")


func _test_win() -> void:
	var g = battle(["C01", "C04"], ["S01"])
	g.act("play", 0, 0)
	g.act("end")
	g.act("play", 0, 0)
	g.act("end")
	var dead_foe = row1(g)[0]
	dead_foe.hp = 0
	g._clean()
	check(g.winner == 0, "H38 победа, когда у соперника нет существ")
	check(not g.act("end"), "после победы ходы запрещены")

	var g2 = battle(["C01"], [])
	g2.act("play", 0, 0)
	g2._check_win()
	check(g2.winner == -1, "§6.0 нет победы до развёртывания обеих сторон")


func _test_return_to_hand() -> void:
	var g = battle(["C01", "SP08"], [])
	g.act("play", 0, 0)
	g.act("end")
	g.act("end")
	var ally = row0(g)[0]
	var idx: int = g.sides[0].hand.find("SP08")
	check(g.act("play", idx, int(ally.lane)), "SP08 применён")
	check(row0(g).is_empty(), "существо покинуло поле")
	check(g.sides[0].hand.has("C01"), "существо вернулось в руку")
	check(g.sides[0].discard.is_empty(), "это не смерть (в discard не попало)")


# ---------------------------------------------------------------- детерминизм / ИИ

func _run_ai(seed_v: int) -> Dictionary:
	var g = Rules.new(content, seed_v)
	var log := ""
	var steps := 0
	while g.winner == -1 and steps < 600:
		g.bot()
		log += str(g.frame()) + "|"
		steps += 1
	return {"winner": g.winner, "log": log, "steps": steps, "game": g}


func _test_determinism() -> void:
	var a := _run_ai(42)
	var b := _run_ai(42)
	check(int(a.winner) != -1, "GM04 AI-партия завершается")
	check(a.log == b.log and a.winner == b.winner, "GM04 одинаковый seed → одинаковый ход партии")
	var g = Rules.new(content, 42)
	var log := ""
	var steps := 0
	while g.winner == -1 and steps < 600:
		g.bot()
		log += str(g.frame()) + "|"
		steps += 1
	check(log == a.log, "GM04 повторная партия воспроизводима покадрово")


func _test_ai_duel() -> void:
	var res := _run_ai(3)
	check(int(res.winner) in [0, 1], "AI-дуэль доходит до победы")
	print("  info AI-партия: ходов ", res.steps, ", победитель ", res.winner)


func _test_turn_deploy_and_unknown_card() -> void:
	var db: Dictionary = content.duplicate(true)
	Book.install(db)
	db.cards["NOOP"] = {"name": "Unknown", "cost": 1, "hp": 0, "atk": 0}
	var g = Rules.new(db, 7)
	g.sides[0].hand = ["C01", "BFFs", "NOOP"]
	g.sides[1].hand = ["S01"]
	g.sides[0].energy = 10
	check(g.act("play", 0, 0), "H/I deploy for BFF")
	check(g.sides[0].deployed_this_turn, "H/I deploy tracked this turn")
	var u: Dictionary = g.sides[0].row[0]
	var buff_before: int = int(u.temp)
	check(g.act("play", g.sides[0].hand.find("BFFs"), 0), "H/I BFF same turn")
	check(int(u.temp) - buff_before == ceili(float(u.atk) * 1.5), "H/I BFF summon bonus")
	var before: Dictionary = g.sides[0].duplicate(true)
	check(not g.act("play", g.sides[0].hand.find("NOOP"), 0), "H/I reject unknown card")
	check(g.sides[0] == before, "H/I rejected card is atomic")
	g.act("end")
	g.act("end")
	check(not g.sides[0].deployed_this_turn, "H/I summon bonus reset next turn")
	check(g.sides[0].deployed, "H/I retain initial deployment state")


func _test_status_stack_interaction() -> void:
	var g = battle([], [], 19)
	g._spawn(0, "C01", 0)
	var u: Dictionary = g.sides[0].row[0]
	var base: int = g.power(u)
	u.temp = 3
	u.weak = 1
	check(g.power(u) == base + 2, "H/I attack buff and weak debuff combine additively")
	u.slow = 2
	u.haste = 2
	u.tired = true
	Book.tick(u)
	check(not bool(u.tired), "H/I haste overrides slow action lock on the same tick")
	check(int(u.slow) == 1 and int(u.haste) == 1, "H/I slow and haste durations tick together")


func _test_enemy_hero_modifiers() -> void:
	var g = battle([], [], 23)
	g.enemy_traits = [2, 1, 1, 1]
	g.enemy_hero_atk = 50
	g.enemy_hero_def = 20
	g._spawn(1, "S01", 0)
	var foe: Dictionary = g.sides[1].row[0]
	check(int(foe.hp) == int(g.cards["S01"].hp) + 2, "K enemy vitality artifact changes deployed HP")
	check(g.power(foe) == int(foe.atk) + 2, "K enemy strength artifact changes attack")
	g._spawn(0, "C01", 0)
	var ally: Dictionary = g.sides[0].row[0]
	ally.hp = 100
	ally.cap = 100
	var ally_hp: int = int(ally.hp)
	g._damage(ally, 10, "direct")
	check(ally_hp - int(ally.hp) == 15, "K enemy hero attack applies to incoming damage")
	var foe_hp: int = int(foe.hp)
	g._damage(foe, 10, "direct")
	check(foe_hp - int(foe.hp) == 8, "K enemy hero defense mitigates incoming damage")


func _test_ai_taunt_target() -> void:
	var g = battle([], [], 9)
	g._spawn(0, "C02", 0)
	g._spawn(1, "C05", 0)
	g._spawn(1, "S03", 1)
	g.started = true
	g.sides[0].energy = 10
	g.sides[0].row[0].tired = false
	g.sides[1].row[0].shield = false
	g.sides[1].row[1].hp = 1
	var hp: int = int(g.sides[1].row[0].hp)
	g.bot()
	check(g.sides[1].row[0] == null or int(g.sides[1].row[0].hp) < hp,
		"H/I AI attacks legal guard instead of illegal weaker target")
