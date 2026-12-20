# gdlint: disable=max-returns
extends RefCounted
const Rules = preload("res://battle.gd")
const BOOK = Rules.Book

# Fixed baseline: two allies, two foes; 4 physical, 4 magic, 10/20 HP.
# Expected outcomes are independent of the effect implementation.
const EXPECT = {
	"Primal Rage": {"temp": 10, "aim": 1},
	"Cornish Rage": {"counter": 1, "temp": 0},
	"Cornlands": {"land": 0, "power": 5},
	"Cripple Seeds": {"enemy.slow": 2, "enemy.land": -1},
	"Ghost of Maize": {"enemy.shield": false, "enemy.armor": 0, "enemy.aim": 0, "enemy.counter": 0},
	"Field Dressing": {"hp": 15, "poison": 0, "block_card": 0},
	"Yolked Potion": {"fortitude": 2, "haste": 2, "tired": false},
	"Camp Kernel": {"fortitude": 2, "aim": 1, "ally.fortitude": 2, "ally.aim": 1},
	"Royal Revelry": {"armor": 2, "haste": 2, "armor_immunity": 2},
	"Husker Garrison": {"armor_immunity": 2},
	"Corn Parthanon": {"temp": 3, "ally.temp": 3},
	"Commendation": {"fortitude": 2, "haste": 2, "tired": false},
	"Toxic Toughness": {"temp": 6, "toxic": 1},
	"Frenzy Ring": {"haste": 3, "tired": false},
	"Brazenness": {"haste": 2, "tired": false, "temp": 4, "hp": 5},
	"Lucky Penny": {"temp": 4, "draw": 1},
	"Lost Kung Fu Manual": {"temp": 4},
	"Underdogs": {"temp": 4},
	"Genie's Wish": {"temp": 2, "counter": 1},
	"BFFs": {"temp": 2},
	"Maize Arrow": {"aim": 1},
	"Legion of Pops": {"temp": 4},
	"Ring of Damage": {"hp": 8, "armor": 2, "aim": 2},
	"Gang Up": {"aim": 1, "temp": 0},
	"Hoe of Ro": {"enemy.hp": 36, "enemy.armor": 3, "enemy.land": -1},
	"Homefield Advantage":
	{"aim": 2, "haste": 2, "ally.aim": 2, "ally.haste": 2, "ally.tired": false},
	"Wizard Rawk": {"refund": 2},
	"Abraca Amadeus": {"enemy.hp": 36},
	"Cave of Solitude": {"armor": 2, "magic_now": 5},
	"Glowing Green Shot": {"armor": 2, "enemy.hp": 36},
	"Crystal Skin": {"shield": true},
	"Portal To Nowhere": {"reflect": 1, "draw": 1},
	"Blue Comet": {"enemy.hp": 32},
	"Elf Blood": {"shield": true, "enemy.hp": 36},
	"Illusory Anchor": {"enemy.slow": 2, "enemy.weak": 2, "enemy.silence": 2},
	"Arcane Shield": {"shield": true, "land": -1},
	"Blood Transfusion": {"draw": 2, "shield": false},
	"Magic Ring": {"enemy.shield": false, "enemy.weak": 2},
	"Infant Scholar": {"wisdom": 2},
	"Ghost Thief": {"regen": 4, "draw": 1},
	"School House": {"armor": 5, "refund": 1, "draw": 1},
	"Elven Bullying": {"enemy.hp": 36},
	"Blue Eye Ring": {"draw": 1, "enemy.hp": 36},
	"SP01": {"enemy.hp": 36},
	"SP02": {"hp": 14},
	"SP03": {"atk": 6},
	"SP04": {"enemy.ice": true},
	"SP05": {"enemy.hp": 37, "enemy.poison": 3},
	"SP06": {"shield": true},
	"SP07": {"hp": 12, "enemy.hp": 37},
	"SP08": {"hp": 12, "poison": 0, "ice": false},
	"SP09": {"enemy.hp": 36, "other.hp": 36},
	"SP10": {"enemy.hp": 38, "other.hp": 38, "enemy.ice": true, "other.ice": true},
	"SP11": {"hp": 13, "cap": 23},
	"SP12": {"combined": 77},
	"L01": {"power": 5},
	"L02": {"cap": 21, "hp": 11},
	"L03": {"land": 2},
	"L04": {"land": 3},
	"F01": {"enemy.hp": 35},
	"F02": {"temp": 5, "ally.temp": 3},
	"F03": {"hp": 15, "ally.hp": 15},
	"F04": {"enemy.hp": 37, "other.hp": 37},
	"F05": {"shield": true, "ally.shield": true},
	"F06": {"hp": 10, "enemy.hp": 36, "other.hp": 36}
}


func fixture(db: Dictionary, p: int, k: String) -> Rules:
	var g := Rules.new(db, 71)
	g.active = p
	g.turn = 2
	for i in 2:
		g._spawn(p, "C02", i)
		g._spawn(1 - p, "C01", i)
		var x: Dictionary = g.sides[p].row[i]
		x.atk = 4
		x.magic = 4
		x.hp = 10
		x.cap = 20
		var y: Dictionary = g.sides[1 - p].row[i]
		y.hp = 40
		y.cap = 40
	g.sides[p].hand = [k]
	g.sides[p].energy = 9
	return g


func verify(db: Dictionary, p: int, k: String) -> bool:
	var g := fixture(db, p, k)
	var a: Dictionary = g.sides[p]
	var x: Dictionary = a.row[0]
	var y: Dictionary = g.sides[1 - p].row[0]
	var z: Dictionary = g.sides[1 - p].row[1]
	match k:
		"Field Dressing":
			x.hp = 10
			x.poison = 3
			x.block_card = 2
		"Royal Revelry":
			x.shield = true
		"Commendation":
			a.deployed = true
		"Ghost of Maize", "Magic Ring":
			y.shield = true
			y.armor = 2
			y.aim = 2
			y.counter = 1
		"Portal To Nowhere":
			x.shield = true
		"Arcane Shield":
			x.land = 0
		"Cripple Seeds", "Hoe of Ro":
			y.land = 3
		"SP08":
			x.ice = true
			x.poison = 3
		"SP03":
			x.atk = db.cards.C02.atk
		"L02":
			x.suit = "S"
		"L03":
			x.suit = "B"
		"L04":
			x.suit = "I"
		"F02":
			x.temp = 2
		"F06":
			y.counter = 1
			y.reflect = 1
	if not g.act("play", 0, 0):
		return false
	var expected: Dictionary = EXPECT[k].duplicate()
	if k == "SP03":
		expected.atk = db.cards.C02.atk + 2
	if (
		a.hand.size() != expected.get("draw", 0)
		or a.meter != int(not k in Rules.SPECIALS[0] + Rules.SPECIALS[1])
	):
		return false
	if a.energy != 9 - int(db.cards[k].cost) + int(expected.get("refund", 0)):
		return false
	var values: Dictionary = x.duplicate()
	values.draw = a.hand.size()
	values.refund = a.energy - 9 + int(db.cards[k].cost)
	values.power = g.power(x)
	values.magic_now = BOOK.magic(x)
	values.combined = y.hp + z.hp
	for field in expected:
		var parts: String = field.get_slice(".", 0)
		var source: Dictionary = {"enemy": y, "other": z, "ally": a.row[1]}.get(parts, values)
		if source.get(field.get_slice(".", field.count("."))) != expected[field]:
			push_error("Effect %s: %s expected %s" % [k, field, expected[field]])
			return false
	return true


func boundaries(db: Dictionary, p: int) -> bool:
	var g := fixture(db, p, "Elven Bullying")
	g.sides[1 - p].row[1] = null
	if not g.act("play") or g.sides[1 - p].row[0].hp != 32:
		return false
	g = fixture(db, p, "Wizard Rawk")
	g.turn = 1
	var snapshot := g.sides.duplicate(true)
	if g.act("play") or snapshot != g.sides:
		return false
	g = fixture(db, p, "Illusory Anchor")
	var x: Dictionary = g.sides[p].row[0]
	var y: Dictionary = g.sides[1 - p].row[0]
	y.magic = 4
	y.atk = 4
	y.tired = false
	if not g.act("play") or y.slow != 2 or y.silence != 2:
		return false
	if g.attack_cost(y) != y.attack_cost + 1:
		return false
	var source_side: Dictionary = g.sides[1 - p]
	source_side.hand = ["Cave of Solitude"]
	source_side.origins = {0: {"uid": int(y.uid), "key": String(y.key), "magic": int(y.magic)}}
	source_side.energy = 10
	g.active = 1 - p
	var energy_before: int = int(source_side.energy)
	if g.act("play", 0, int(y.lane)) or source_side.energy != energy_before:
		return false
	y.haste = 2
	if g.attack_cost(y) != y.attack_cost:
		return false
	y.haste = 0
	g.active = p
	for i in 4:
		g.act("end")
	if y.slow != 0 or y.silence != 0:
		return false
	g.active = 1 - p
	g.sides[1 - p].energy = g.attack_cost(y) + 1
	x.hp = 100
	x.cap = 100
	y.tired = false
	var paid_cost: int = g.attack_cost(y)
	if not g.act("attack", int(y.lane), int(x.lane)) or not y.tired:
		return false
	if int(g.sides[1 - p].energy) != 1 or g.act("attack", int(y.lane), int(x.lane)):
		return false
	if paid_cost != int(y.attack_cost):
		return false
	g = fixture(db, p, "Cave of Solitude")
	x = g.sides[p].row[0]
	g.sides[p].hand.append("Cave of Solitude")
	if not g.act("play") or not g.act("play") or BOOK.magic(x) != 5:
		return false
	for i in 4:
		g.act("end")
	if BOOK.magic(x) != 4 or x.armor != 0:
		return false
	for hp in [7, 8]:
		g = fixture(db, p, "Blood Transfusion")
		x = g.sides[p].row[0]
		x.hp = hp
		if not g.act("play") or x.shield != (hp == 7):
			return false
	for spell in ["BFFs", "Gang Up"]:
		g = fixture(db, p, spell)
		g.sides[p].deployed = true
		if not g.act("play") or g.sides[p].row[0].temp != (6 if spell == "BFFs" else 4):
			return false
	g = fixture(db, p, "Yolked Potion")
	x = g.sides[p].row[0]
	x.hp = 20
	if not g.act("play"):
		return false
	g._hit(x, 3)
	if x.hp != 18:
		return false
	BOOK.tick(x)
	if x.fortitude != 1:
		return false
	BOOK.tick(x)
	g._hit(x, 3)
	if x.fortitude != 0 or x.hp != 15:
		return false
	g = fixture(db, p, "Ghost of Maize")
	y = g.sides[1 - p].row[0]
	y.armor = 2
	y.armor_immunity = 2
	if not g.act("play") or y.armor != 2 or y.aim != 0 or y.counter != 0:
		return false
	g = fixture(db, p, "Royal Revelry")
	x = g.sides[p].row[0]
	x.shield = false
	if not g.act("play") or x.armor_immunity != 0:
		return false
	return true


# Exercise the actual attack -> reward -> wrap path, including repeated slots.
func carriers(db: Dictionary, p: int) -> bool:
	for key in Rules.POOLS:
		var g := fixture(db, p, "SP01")
		var a: Dictionary = g.sides[p]
		a.hand.clear()
		g._spawn(p, key, 0)
		var x: Dictionary = a.row[0]
		x.tired = false
		var y: Dictionary = g.sides[1 - p].row[1]
		y.hp = 500
		var pool: Array = db.cards[key].get("book", Rules.POOLS[key])
		for i in 6:
			a.energy = 10
			x.tired = false # isolate finite-book slots from the one-attack-per-turn contract
			if not g.act("attack", 0, 1):
				return false
			if a.energy != 10 - x.attack_cost:
				return false
			if i < 5:
				if a.hand[i] != pool[i] or a.origins[i].uid != x.uid:
					return false
			elif a.hand.size() != 5 or int(x.next_card) != 5:
				return false
	return true


func triggers(db: Dictionary, p: int) -> bool:
	var g := fixture(db, p, "L03")
	var x: Dictionary = g.sides[p].row[0]
	var y: Dictionary = g.sides[1 - p].row[0]
	x.suit = "B"
	x.tired = false
	y.shield = true
	if not g.act("play") or not g.act("attack") or x.hp != 10 or y.shield:
		return false
	x.tired = false # second hit in this fixture isolates repeatable life-steal trigger
	if not g.act("attack") or x.hp != 11:
		return false
	g = fixture(db, p, "L04")
	x = g.sides[p].row[0]
	y = g.sides[1 - p].row[0]
	x.suit = "I"
	if not g.act("play"):
		return false
	var oracle := RandomNumberGenerator.new()
	oracle.state = g.rng.state
	for i in 64:
		y.hp = 40
		y.ice = false
		g.strike(x)
		if y.ice != (oracle.randf() < .1):
			return false
	g = fixture(db, p, "Ghost Thief")
	x = g.sides[p].row[0]
	if not g.act("play"):
		return false
	for i in 5:
		g.act("end")
		g.act("end")
		if x.hp != mini(14, 11 + i):
			return false
	g = fixture(db, p, "Infant Scholar")
	x = g.sides[p].row[0]
	if not g.act("play"):
		return false
	g._hit(x, 3)
	if x.hp != 7:
		return false
	g._hit(x, 3, true)
	if x.hp != 5:
		return false
	g = fixture(db, p, "Maize Arrow")
	x = g.sides[p].row[0]
	y = g.sides[1 - p].row[0]
	x.tired = false
	y.armor = 3
	y.key = "I03"
	if not g.act("play") or not g.act("attack") or y.hp != 36:
		return false
	g = fixture(db, p, "Blue Comet")
	y = g.sides[1 - p].row[0]
	y.shield = true
	if not g.act("play") or y.hp != 36 or y.shield:
		return false
	g = fixture(db, p, "Portal To Nowhere")
	if not g.act("play") or not g.sides[p].hand.is_empty():
		return false
	g.act("end")
	if not g.act("attack") or g.sides[1 - p].row[0].hp != 36:
		return false
	g = fixture(db, p, "SP05")
	y = g.sides[1 - p].row[0]
	if not g.act("play"):
		return false
	for i in 4:
		g.act("end")
		if y.hp != maxi(34, 36 - i):
			return false
		g.act("end")
	return true


func run(db: Dictionary) -> bool:
	BOOK.install(db)
	var slot_count := 0
	for creature in BOOK.BOOK:
		var slots: Array = db.cards[creature].get("book", [])
		if slots.size() != 5:
			push_error("Card book must have five slots: " + creature)
			return false
		for spell in slots:
			slot_count += 1
			if not EXPECT.has(spell) or not BOOK.SPELLS.has(spell):
				push_error("Card slot has no semantic test: %s:%s" % [creature, spell])
				return false
	if slot_count != 100:
		push_error("Expected exactly 100 card slots, got %d" % slot_count)
		return false
	for k in db.cards:
		if not db.cards[k].hp and k not in EXPECT:
			return false
	for p in 2:
		for k in EXPECT:
			if not verify(db, p, k):
				push_error("Effect audit failed: %s side %d" % [k, p])
				return false
		if not boundaries(db, p) or not triggers(db, p) or not carriers(db, p):
			push_error("Trigger/threshold/carrier audit failed side %d" % p)
			return false
	print("EFFECTS_OK ", EXPECT.size(), " x 2")
	return true
