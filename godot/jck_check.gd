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
	_test_corn_lab_alpha_effects()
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
	g.sides[0].origins.clear()
	g.sides[1].origins.clear()
	g.sides[0].card_instances.clear()
	g.sides[1].card_instances.clear()
	g.sides[0].support = []
	g.sides[1].support = []
	return g


func row0(g: Rules) -> Array:
	return g.units(0)


func row1(g: Rules) -> Array:
	return g.units(1)


# ---------------------------------------------------------------- EN: энергия

func _test_energy() -> void:
	var opening = Rules.new(content, 700)
	check(opening.hand_spell_count(opening.sides[0]) == 5,
		"ALPHA starting support hand is five spells (reserve creatures excluded)")
	var support_before: int = opening.sides[0].support.size()
	check(opening.act("end") and opening.act("end"), "ALPHA reaches second player turn")
	check(
		opening.hand_spell_count(opening.sides[0]) == 6
		and opening.sides[0].support.size() == support_before - 1,
		"ALPHA second turn draws one support card from finite draw pile"
	)
	var recycle = Rules.new(content, 701)
	var recycle_side: Dictionary = recycle.sides[0]
	recycle_side.hand.clear()
	recycle_side.origins.clear()
	recycle_side.card_instances.clear()
	recycle_side.support.clear()
	var support_instance: String = recycle._create_card_instance(
		recycle_side, "SP03", "SUPPORT", "DISCARD"
	)
	recycle_side.support_discard = [support_instance]
	check(recycle._support_draw(recycle_side), "ALPHA empty support pile reshuffles played discard")
	check(
		recycle_side.hand == ["SP03"]
		and recycle_side.support_discard.is_empty()
		and recycle_side.origins[0].instance_id == support_instance
		and recycle_side.card_instances[support_instance].current_zone == "HAND",
		"ALPHA support card instance recycles from discard into hand"
	)
	recycle._remove_hand_card(recycle_side, 0)
	check(
		recycle_side.support_discard == [support_instance]
		and recycle_side.card_instances[support_instance].current_zone == "DISCARD",
		"ALPHA played support instance enters discard"
	)
	check(
		recycle._support_draw(recycle_side)
		and recycle_side.hand == ["SP03"]
		and recycle_side.origins[0].instance_id == support_instance,
		"ALPHA recycled support instance can be drawn again"
	)
	recycle_side.hand = ["SP01", "SP01", "SP01", "SP01", "SP01", "SP01", "SP01"]
	recycle_side.support = ["SP02"]
	check(not recycle._support_draw(recycle_side), "ALPHA full seven-spell hand blocks draw")
	check(recycle_side.support == ["SP02"], "blocked draw leaves support pile unchanged")
	var g = battle(["C01"], ["S01"])
	check(g.sides[0].energy == 3, "EN01 старт3")
	check(g.play_cost(0, 0) == 0, "EN04 первый призыв бесплатен по профилю Alpha")
	check(g.act("play", 0, 0), "EN04 первый призыв проходит")
	check(g.sides[0].energy == 3, "EN01 первый бесплатный призыв не списывает ОД")
	check(g.act("end"), "ход1 завершается")
	check(g.sides[1].energy == 3, "EN01 свежая энергия соперника")
	check(g.act("end"), "ход2 завершается")
	check(g.sides[0].energy == 4, "EN01 +1 за свой ход")
	for i in 30:
		g.act("end")
	check(g.sides[g.active].energy == 10, "EN01 потолок 10")


func _test_summon_costs() -> void:
	var g = battle(["C01", "C01", "C01"], ["S01"])
	check(g.play_cost(0, 0) == 0, "первый C01 бесплатен")
	check(g.act("play", 0, 0), "первый призыв C01")
	check(g.sides[0].energy == 3, "энергия не списана за первое выставление")
	check(g.play_cost(0, 0) == 2, "следующий C01 показывает цену 2")
	check(g.act("play", 0, 1), "второй C01 оплачивается")
	check(g.sides[0].energy == 1, "после второго C01 осталось 1 ОД")
	var hand_before: Array = g.sides[0].hand.duplicate()
	check(not g.act("play", 0, 2), "третьего C01 за 1 ОД выставить нельзя")
	check(g.sides[0].hand == hand_before, "O05 рука не изменилась")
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
	check(not g.act("attack", int(att.lane), int(tgt.lane)), "R01 same-turn repeat is rejected")
	check(g.sides[0].hand.size() == hand1, "R01 rejected repeat draws no card")
	check(g.act("end") and g.act("end"), "R01 next own turn begins")
	g.sides[0].energy = 10
	check(g.act("attack", int(att.lane), int(tgt.lane)), "R01b next-turn attack gets next book slot")
	check(g.sides[0].hand.size() == hand1 + 1, "R01b next slot drawn on next turn")
	check(int(att.next_card) == 2, "R02b second book slot advances")
	var hand2: int = g.sides[0].hand.size()
	check(g.act("attack", int(att2.lane), int(tgt.lane)), "R01c second ready unit attacks")
	check(g.sides[0].hand.size() == hand2 + 1, "R01c attack by other creature draws its book")
	check(int(att2.next_card) == 1, "R02c второй боец выдал свой первый слот")

	var finite = battle([], [])
	finite._spawn(0, "C01", 0)
	var carrier: Dictionary = finite.sides[0].row[0]
	finite.sides[0].hand.clear()
	finite.sides[0].origins.clear()
	finite.sides[0].card_instances.clear()
	for slot in 5:
		finite._draw_r01(carrier)
		check(
			finite.sides[0].hand[slot] == Rules.POOLS.C01[slot]
			and finite.sides[0].origins[slot].source_slot == slot,
			"R02 finite book slot %d emitted once" % slot
		)
	var finite_hand: Array = finite.sides[0].hand.duplicate()
	finite._draw_r01(carrier)
	check(
		finite.sides[0].hand == finite_hand and int(carrier.next_card) == 5,
		"R02 six-plus attacks cannot cycle a five-card personal book"
	)
	finite.sides[0].hand = ["SP01", "SP01", "SP01", "SP01", "SP01", "SP01", "SP01"]
	finite._draw_r01(carrier)
	check(
		finite.sides[0].hand.size() == Rules.MAX_HAND_SIZE and int(carrier.next_card) == 5,
		"R03 personal draw respects seven-spell hand cap"
	)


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


func _test_corn_lab_alpha_effects() -> void:
	# Explicit experimental Alpha interpretations. Do not treat these as confirmed
	# source-game semantics; costs and intended text live in corn_lab/catalog.gd.
	var db: Dictionary = content.duplicate(true)
	Book.install(db)
	var g = Rules.new(db, 151)
	g._spawn(0, "C03", 0)
	g.sides[0].hand = ["Field Dressing"]
	g.sides[0].energy = 10
	var mine: Dictionary = g.sides[0].row[0]
	mine.hp = 10
	mine.cap = 40
	mine.poison = 2
	mine.block_card = 2
	check(g.act("play", 0, 0), "Corn Lab Field Dressing resolves")
	check(
		mine.hp == 20 and mine.poison == 0 and mine.block_card == 0,
		"Field Dressing heals ceil(25% cap) and clears Poison/Block Card"
	)
	check(g.sides[0].energy == 8, "Field Dressing spends reference cost 2")

	var source_test := Rules.new(db, 161)
	source_test._spawn(0, "C03", 0)
	var source: Dictionary = source_test.sides[0].row[0]
	source_test.sides[0].hand.clear()
	source_test.sides[0].origins.clear()
	source_test.sides[0].card_instances.clear()
	source_test.sides[0].energy = 10
	source_test._draw_r01(source)
	var blocked_instance: String = source_test.sides[0].origins[0].instance_id
	source.block_card = 1
	var blocked_hand: Array = source_test.sides[0].hand.duplicate()
	check(not source_test.act("play", 0, 0), "Block Card rejects its source book card")
	check(
		source_test.sides[0].hand == blocked_hand
		and source_test.sides[0].energy == 10
		and source_test.sides[0].card_instances[blocked_instance].current_zone == "HAND",
		"Blocked card rejection is atomic and preserves the hand zone"
	)
	source.block_card = 0
	source.silence = 1
	check(not source_test.act("play", 0, 0), "Silence rejects its source book card")
	source.silence = 0
	check(source_test.act("play", 0, 0), "Source book card works after unblock")
	check(
		source_test.sides[0].card_instances[blocked_instance].current_zone == "DISCARD"
		and source_test.sides[0].origins.is_empty(),
		"Played personal card enters DISCARD and removes its hand origin"
	)

	g = Rules.new(db, 152)
	g._spawn(0, "C03", 0)
	g.sides[0].hand = ["Yolked Potion"]
	g.sides[0].energy = 10
	mine = g.sides[0].row[0]
	mine.tired = true
	check(g.act("play", 0, 0), "Yolked Potion resolves")
	check(
		mine.fortitude == 2 and mine.haste == 2 and not mine.tired,
		"Yolked Potion sets two-turn Fortitude/Haste and readies target"
	)
	check(g.sides[0].energy == 7, "Yolked Potion spends reference cost 3")
	Book.tick(mine)
	check(mine.fortitude == 1 and mine.haste == 1, "Yolked Potion statuses tick to one turn")
	Book.tick(mine)
	check(mine.fortitude == 0 and mine.haste == 0, "Yolked Potion statuses expire after two ticks")
	mine.fortitude = 2
	var hp_before: int = mine.hp
	g._damage(mine, 3, "direct")
	check(mine.hp == hp_before - 2, "Fortitude reduces one damage")

	g = Rules.new(db, 153)
	g._spawn(0, "C03", 0)
	g._spawn(0, "C04", 1)
	g._spawn(1, "S01", 0)
	g.sides[0].hand = ["Camp Kernel"]
	g.sides[0].energy = 10
	check(g.act("play", 0, 0), "Camp Kernel resolves")
	for ally in g.units(0):
		check(
			ally.fortitude == 2 and ally.aim == 1,
			"Camp Kernel sets Fortitude 2 and one Aim on every ally"
		)
	check(
		g.sides[1].row[0].fortitude == 0 and g.sides[1].row[0].aim == 0,
		"Camp Kernel does not affect enemies"
	)
	check(g.sides[0].energy == 7, "Camp Kernel spends reference cost 3")

	g = Rules.new(db, 154)
	g._spawn(0, "C03", 0)
	g.sides[0].hand = ["Royal Revelry"]
	g.sides[0].energy = 10
	mine = g.sides[0].row[0]
	mine.shield = true
	check(g.act("play", 0, 0), "Royal Revelry resolves")
	check(
		mine.armor == 2 and mine.haste == 2 and mine.armor_immunity == 2,
		"Royal Revelry adds Defense/Haste and conditional Armor Immunity with shield"
	)
	check(g.sides[0].energy == 8, "Royal Revelry spends reference cost 2")
	g = Rules.new(db, 155)
	g._spawn(0, "C03", 0)
	g.sides[0].hand = ["Royal Revelry"]
	g.sides[0].energy = 10
	mine = g.sides[0].row[0]
	check(g.act("play", 0, 0), "Royal Revelry resolves without shield")
	check(mine.armor == 2 and mine.haste == 2 and mine.armor_immunity == 0,
		"Royal Revelry does not grant conditional Immunity without shield")

	g = Rules.new(db, 156)
	g._spawn(0, "C03", 0)
	g.sides[0].hand = ["Husker Garrison"]
	g.sides[0].energy = 10
	mine = g.sides[0].row[0]
	mine.armor = 3
	check(g.act("play", 0, 0), "Husker Garrison resolves")
	check(mine.armor == 3 and mine.armor_immunity == 2,
		"Husker Garrison protects armor from removal for two turns")
	check(g.sides[0].energy == 8, "Husker Garrison spends reference cost 2")
	g = Rules.new(db, 157)
	g._spawn(0, "C04", 0)
	g._spawn(1, "S01", 0)
	g.sides[0].hand = ["Ghost of Maize"]
	g.sides[0].energy = 10
	g.sides[1].row[0].armor = 3
	g.sides[1].row[0].armor_immunity = 2
	check(g.act("play", 0, 0), "Ghost of Maize resolves")
	check(g.sides[1].row[0].armor == 3,
		"Ghost of Maize respects Armor Immunity from Husker Garrison")
	check(g.sides[0].energy == 8, "Ghost of Maize spends reference cost 2")

	g = Rules.new(db, 158)
	g._spawn(0, "C03", 0)
	g._spawn(0, "C04", 1)
	g._spawn(1, "S01", 0)
	g.sides[0].hand = ["Corn Parthanon"]
	g.sides[0].energy = 10
	var first_atk: int = g.sides[0].row[0].atk
	var second_atk: int = g.sides[0].row[1].atk
	check(g.act("play", 0, 0), "Corn Parthanon resolves")
	check(
		g.sides[0].row[0].temp == ceili(first_atk * 0.75)
		and g.sides[0].row[1].temp == ceili(second_atk * 0.75)
		and g.sides[1].row[0].temp == 0,
		"Corn Parthanon adds ceil(75% base ATK) to each ally only"
	)
	check(g.sides[0].energy == 9, "Corn Parthanon spends reference cost 1")

	g = Rules.new(db, 159)
	g._spawn(0, "C03", 0)
	g.sides[0].hand = ["Commendation"]
	g.sides[0].energy = 10
	g.sides[0].deployed_this_turn = true
	mine = g.sides[0].row[0]
	mine.tired = true
	check(g.act("play", 0, 0), "Commendation resolves after deployment")
	check(mine.fortitude == 2 and mine.haste == 2 and not mine.tired,
		"Commendation grants Fortitude and conditional Haste")
	g = Rules.new(db, 160)
	g._spawn(0, "C03", 0)
	g.sides[0].hand = ["Commendation"]
	g.sides[0].energy = 10
	mine = g.sides[0].row[0]
	mine.tired = true
	check(g.act("play", 0, 0), "Commendation resolves without deployment")
	check(mine.fortitude == 2 and mine.haste == 0 and mine.tired,
		"Commendation does not grant Haste absent same-turn deployment")
	check(g.sides[0].energy == 8, "Commendation spends reference cost 2")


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
	check(g.attack_cost(att) == Rules.price(att), "BST UI API and resolver share price")
	att.slow = 2
	att.haste = 0
	check(Rules.price(att) == 3, "BST Slow повышает цену атаки на 1 AP")
	att.haste = 2
	check(Rules.price(att) == 2, "BST Haste и Slow cancel each other")
	att.slow = 0
	check(Rules.price(att) == 1, "BST Haste снижает цену, минимум 1 AP")
	att.haste = 3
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
	# Experimental Alpha profile: one basic attack per unit turn; bonus strikes
	# from card/ability resolvers do not consume another basic action.
	var g = battle(["N02"], ["I03"])
	g.act("play", 0, 0)  # first deployment is free
	g.act("end")
	g.sides[1].energy = 10
	var i1: int = g.sides[1].hand.find("I03")
	g.act("play", i1, 0)
	g.act("end")
	g.sides[0].energy = 10
	var att = row0(g)[0]
	var tgt = row1(g)[0]
	tgt.hp = 100
	check(g.act("attack", int(att.lane), int(tgt.lane)), "первая базовая атака проходит")
	var hp1: int = int(tgt.hp)
	check(att.tired, "базовая атака утомляет существо до следующего хода")
	check(int(g.sides[0].energy) == 7, "энергия 10-3")
	check(not g.act("attack", int(att.lane), int(tgt.lane)), "повторная базовая атака запрещена")
	check(int(tgt.hp) == hp1 and int(g.sides[0].energy) == 7,
		"повторная атака не меняет HP и ОД")
	check(g.act("end") and g.act("end"), "оба хода проходят для восстановления")
	check(not att.tired, "новый ход восстанавливает право на атаку")
	check(g.act("attack", int(att.lane), int(tgt.lane)), "существо атакует один раз в новом ходу")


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
	u.attack_cost = 2
	u.slow = 2
	u.haste = 2
	u.tired = true
	Book.tick(u)
	check(
		bool(u.tired) and Rules.price(u) == 2,
		"H/I status tick keeps exhaustion; Slow/Haste alter attack cost only"
	)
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
