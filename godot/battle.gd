# gdlint: disable=max-returns
extends RefCounted
## Campaign duel. No nodes, input, timers or animation dependencies.
const Book = preload("res://grimoire.gd")
const AlphaRules = preload("res://alpha_combat_rules.gd")
const SPELL_SHIFT = {"SP01": 0, "SP05": -1, "SP07": -1, "SP10": -2, "SP12": -1, "F01": 1, "F04": -1}
const EARTH = ["L01", "L02", "L03", "L04"]
const SPECIALS = [
	["F01", "F05", "F06", "F04", "F03"],
	["F02", "F06", "F05", "F03", "F01"],
	["F05", "F04", "F03", "F01", "F06"]
]

const POOLS = {
	"C01": ["SP03", "SP06", "SP02", "L01", "SP01"],
	"C02": ["SP03", "SP06", "L01", "SP03", "SP09"],
	"C03": ["SP01", "L01", "SP03", "SP11", "SP12"],
	"C04": ["L01", "SP03", "SP02", "SP11", "SP06"],
	"C05": ["SP06", "SP02", "L01", "SP06", "SP11"],
	"C06": ["SP09", "SP03", "L01", "SP11", "SP01"],
	"S01": ["SP06", "SP02", "L02", "SP01", "SP11"],
	"S02": ["L02", "SP06", "SP06", "SP02", "SP08"],
	"S03": ["SP01", "L02", "SP06", "SP12", "SP02"],
	"S04": ["SP02", "SP11", "L02", "SP02", "SP06"],
	"S05": ["SP11", "L02", "SP01", "SP06", "SP02"],
	"B01": ["SP05", "SP07", "L03", "SP05", "SP12"],
	"B02": ["SP07", "SP02", "SP08", "L03", "SP06"],
	"B03": ["L03", "SP07", "SP11", "SP07", "SP01"],
	"B04": ["SP12", "L03", "SP05", "SP01", "SP08"],
	"B05": ["SP05", "SP07", "SP04", "L03", "SP10"],
	"I01": ["SP04", "L04", "SP01", "SP06", "SP12"],
	"I02": ["SP01", "SP04", "SP12", "L04", "SP01"],
	"I03": ["SP06", "L04", "SP11", "SP04", "SP10"],
	"I04": ["SP04", "SP12", "L04", "SP01", "SP02"],
	"I05": ["SP10", "SP04", "SP04", "L04", "SP07"],
	"N01": ["SP02", "SP06", "SP01", "SP11", "SP08"],
	"N02": ["SP01", "SP12", "SP01", "SP07", "SP04"],
	"N03": ["SP12", "SP10", "SP11", "SP06", "SP01"]
}
var data: Dictionary
var sides: Array = []
var active := 0
var round_limit := 0
var turn := 0
var traits := [0, 0, 0, 0]
var winner := -1
var chapter := 0
var hero := 0
var phase := 1
var rush := false
var specialty := ""
var extra := false
var serial := 0
var card_serial := 0
var rng := RandomNumberGenerator.new()
var last_card := ""
var last_action := "deploy"
var last_side := 0
var impact := -1
var last_lane := 0


func _init(
	content: Dictionary, initial_seed: int, level: int = 0, player: int = 0, deck: Array = []
) -> void:
	chapter = level
	hero = player
	data = content.duplicate()
	data.opponent = content.stages[level][0]
	data.decks = [
		content.profiles[player].deck if deck.is_empty() else deck,
		Array(content.stages[level][4].split(" "))
	]
	var factions := {}
	for key in data.decks[0]:
		var suit: String = data.factions[key]
		if suit in "CSBI":
			factions[suit] = true
	if factions.size() == 1:
		specialty = factions.keys()[0]
	rng.seed = initial_seed
	for p in 2:
		var battle_row := []
		for slot in AlphaRules.ACTIVE_BATTLE_SLOTS:
			battle_row.append(null)
		var side := {
			"index": p,
			"flop": SPECIALS[player if p == 0 else [2, 1, 0, 2, 2, 0, 1, 1][level]].duplicate(),
			"roster": roster(data.cards, data.decks[p]),
			"support": [],
			"support_discard": [],
			"used": [],
			"discard": [],
			"hand": [],
			"row": battle_row,
			"energy": 4,
			"opening": 0,
			"origins": {},
			"card_instances": {},
			"meter": 0,
		}
		for key in data.decks[p]:
			if not data.cards[key].hp and not key.begins_with("F"):
				side.support.append(key)
		while side.support.size() < AlphaRules.STARTING_HAND_SIZE:
			var filler_index: int = side.support.size() % AlphaRules.STARTING_SUPPORT_FALLBACK.size()
			side.support.append(AlphaRules.STARTING_SUPPORT_FALLBACK[filler_index])
		sides.append(side)
		side.hand = side.roster.duplicate()
		if p == 1:
			_shuffle_deck(side.hand)
		_shuffle_deck(side.support)
		for n in AlphaRules.STARTING_HAND_SIZE:
			_support(side)


func _shuffle_deck(deck: Array) -> void:
	for n in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, n)
		var tmp: String = deck[j]
		deck[j] = deck[n]
		deck[n] = tmp


func hand_spell_count(side: Dictionary) -> int:
	var count := 0
	for key in side.hand:
		if data.cards.has(key) and int(data.cards[key].get("hp", 0)) <= 0:
			count += 1
	return count


func _support(side: Dictionary) -> void:
	if hand_spell_count(side) >= AlphaRules.MAX_HAND_SIZE:
		return
	if side.support.is_empty() and not side.support_discard.is_empty():
		side.support = side.support_discard.duplicate()
		side.support_discard.clear()
		_shuffle_deck(side.support)
	if not side.support.is_empty():
		var card_id: String = String(side.support.pop_back())
		var magic_value := 3
		for caster in units(int(side.index)):
			magic_value = maxi(magic_value, Book.magic(caster))
		card_serial += 1
		var instance_id := "support:%d" % card_serial
		var index: int = side.hand.size()
		side.hand.append(card_id)
		side.origins[index] = {
			"key": "", "magic": magic_value, "uid": -1, "instance_id": instance_id,
			"source_slot": -1
		}
		side.card_instances[instance_id] = {
			"instance_id": instance_id, "definition_id": card_id,
			"source_creature_id": "", "owner_id": int(side.index),
			"current_cost": int(data.cards[card_id].cost), "current_zone": "HAND",
			"temporary_modifiers": {}
		}


static func roster(cards: Dictionary, deck: Array) -> Array:
	var team := []
	var starter := ""
	for key in deck:
		if not cards[key].hp:
			continue
		if cards[key].cost <= 3 and starter == "":
			starter = key
		if team.size() < AlphaRules.STRATEGIC_ARMY_CAP:
			team.append(key)
	if starter != "" and starter not in team:
		if team.size() < AlphaRules.STRATEGIC_ARMY_CAP:
			team.append(starter)
		elif not team.is_empty():
			team[team.size() - 1] = starter
	return team


func _reward(u: Dictionary) -> void:
	var side: Dictionary = sides[u.side]
	if hand_spell_count(side) >= AlphaRules.MAX_HAND_SIZE:
		return # keep this finite slot available; never silently discard it
	var pool: Array = data.cards[u.key].get("book", POOLS.get(u.key, []))
	if int(u.next_card) >= pool.size():
		return
	var slot_index := int(u.next_card)
	var card_id: String = String(pool[slot_index])
	var instance_id := "book:%d:%d" % [int(u.uid), slot_index]
	side.origins[side.hand.size()] = {
		"key": u.key, "magic": Book.magic(u), "uid": u.uid,
		"instance_id": instance_id, "source_slot": slot_index
	}
	side.hand.append(card_id)
	if not side.card_instances.has(instance_id):
		side.card_instances[instance_id] = {
			"instance_id": instance_id, "definition_id": card_id,
			"source_creature_id": String(u.key), "owner_id": int(u.side),
			"current_cost": int(data.cards[card_id].cost), "current_zone": "HAND",
			"temporary_modifiers": {}
		}
	u.next_card = slot_index + 1


func _remove(side: Dictionary, index: int) -> void:
	if side.origins.has(index):
		var instance_id: String = String(side.origins[index].get("instance_id", ""))
		if side.card_instances.has(instance_id):
			side.card_instances[instance_id].current_zone = "DISCARD"
	side.hand.remove_at(index)
	var remaining := {}
	for i in side.origins:
		if i != index:
			remaining[i - int(i > index)] = side.origins[i]
	side.origins = remaining


func cheap(key: String) -> bool:
	return data.cards[key].hp > 0 and data.cards[key].cost <= 3


func attack_cost(u: Dictionary) -> int:
	# Experimental Alpha 0.1.0 rule: Slow +1 AP, Haste -1 AP, floor at 1.
	return maxi(1, int(u.attack_cost) + int(u.get("slow", 0) > 0) - int(u.get("haste", 0) > 0))


func _source_card_blocked(side: Dictionary, index: int) -> bool:
	if not side.origins.has(index):
		return false
	var source_uid: int = int(side.origins[index].get("uid", -1))
	if source_uid < 0:
		return false
	for owner in sides:
		for unit in owner.row:
			if unit and int(unit.uid) == source_uid:
				return int(unit.get("silence", 0)) > 0 or int(unit.get("block_card", 0)) > 0
	return false # dead source: its already-drawn card remains playable


func power(u: Dictionary) -> int:
	return (
		maxi(1, u.atk - int(u.get("weak", 0) > 0))
		+ (int(traits[0]) if not u.side else 0)
		+ u.temp
		+ int(u.land == 0 and u.suit == "C")
	)


static func magic_for(key: String, c: Dictionary) -> int:
	return 4 if key in ["I05", "S04", "B05", "N03", "I01"] else (3 if c.cost >= 2 else 2)


func _spawn(p: int, key: String, lane: int) -> void:
	var c: Dictionary = data.cards[key]
	var hp := int(c.hp) + (2 * int(traits[1]) if p == 0 else 0)
	if p == 1:
		hp += [0, -3, 0, 1, 0, 1, -2, -1][chapter]
	serial += 1
	sides[p].row[lane] = {
		"side": p,
		"lane": lane,
		"key": key,
		"uid": serial,
		"name": c.name,
		"expedition": c.has("book"),
		"suit": key[0],
		"atk": int(c.atk),
		"attack_cost": int(c.cost),
		"magic": magic_for(key, c) + (int(traits[2]) if not p else 0),
		"temp": 0,
		"hp": hp,
		"cap": hp,
		"tired": key not in ["S03", "I04", "B04"],
		"shield": key in ["S02", "C05"],
		"poison": 0,
		"ice": false,
		"haste": 0,
		"slow": 0,
		"silence": 0,
		"armor": 0,
		"fortitude": 0,
		"armor_immunity": 0,
		"block_card": 0,
		"next_card": 0,
		"growth": 0,
		"land": -1,
		"bonus": 0
	}

	_terrain(lane)
	if rush and (p == 1 or key[0] == specialty):
		sides[p].row[lane].tired = false
		rush = false


func _terrain(lane: int) -> void:
	for a in sides:
		var u = a.row[lane]
		if not u:
			continue
		var bonus := int((u.land == 1 and u.suit == "S") or (u.land == 0 and u.key == "C04"))
		u.cap += bonus - u.bonus
		u.hp = mini(u.cap, u.hp + maxi(0, bonus - u.bonus))
		u.bonus = bonus


func units(p: int) -> Array:
	return sides[p].row.filter(func(u): return u != null)


func _boom() -> void:
	for u in units(active):
		if u.suit == "C":
			u.temp += 3


func _release_land(u: Dictionary) -> void:
	if u.land >= 0:
		sides[u.side].used.append(EARTH[u.land])
		u.land = -1


func _has_unit_reserve(p: int) -> bool:
	for key in sides[p].hand:
		if data.cards.has(key) and int(data.cards[key].get("hp", 0)) > 0:
			return true
	return false


func _clean() -> void:
	for p in 2:
		var side: Dictionary = sides[p]
		for lane in AlphaRules.ACTIVE_BATTLE_SLOTS:
			var u = side.row[lane]
			if u and u.hp <= 0:
				_release_land(u)
				side.discard.append(u.key)
				side.row[lane] = null
	if turn > 0:
		for p in [active, 1 - active]:
			if units(p).is_empty() and not _has_unit_reserve(p):
				winner = 1 - p
				return


func _hit(u: Dictionary, damage: int, magical := false, aimed := false) -> void:
	if u.shield:
		u.shield = false
	else:
		var protected_hit: bool = (
			int(u.get("armor", 0)) > 0
			or int(u.get("fortitude", 0)) > 0
			or (magical and u.get("wisdom", 0) > 0)
		)
		u.hp -= maxi(1, damage - int(protected_hit and not aimed))


func _begin() -> void:
	var a: Dictionary = sides[active]
	if active == 0:
		if round_limit > 0 and turn >= round_limit:
			winner = 1
			return
		turn += 1

	extra = false
	a.energy = mini(
		AlphaRules.MAX_ACTION_POINTS,
		AlphaRules.STARTING_ACTION_POINTS + (turn - 1) * AlphaRules.ACTION_POINT_GROWTH
		+ (int(traits[3]) if not active else 0)
	)
	a.opening = 0
	if turn > 1:
		for draw_index in AlphaRules.TURN_START_DRAW:
			_support(a)
	for u in a.row:
		if not u:
			continue
		u.tired = u.ice
		Book.tick(u)
		u.ice = false
		if u.poison > 0:
			_hit(u, 1)
			u.poison -= 1
	_clean()
	if winner != -1:
		return
	if active == 0:
		rush = specialty != "" and turn % 2 == 0
	else:
		# The Ice King’s once-per-turn rush left two starter heroes at 0/100 wins.
		var period := int([0, 0, 0, 2, 2, 4, 4, 2][chapter])
		rush = period > 0 and turn % period == 0
		if chapter == 7:
			var next := 1 + int(turn >= 4) + int(turn >= 7)
			if next > phase:
				phase = next
		if turn % (2 if phase >= 2 else 3) == 0:
			if chapter >= 6:
				for ally in units(active):
					if ally.suit == "C":
						ally.temp = 1
						break
			var targets := units(0)
			if chapter == 4 and targets.size():
				targets[rng.randi_range(0, targets.size() - 1)].ice = true
	if chapter == 5 and active == 1 and turn % 2 == 0:
		_support(a)


func defender_for(u: Dictionary, lane: int = -1):
	var row: Array = sides[1 - active].row
	if lane >= 0:
		return row[lane]
	if row[u.lane] and row[u.lane].hp > 0:
		return row[u.lane]
	for foe in row:
		if foe and foe.hp > 0:
			return foe
	return null


func strike(u: Dictionary, safe: bool = false, lane: int = -1) -> void:
	var target = defender_for(u, lane)
	impact = target.lane if target else u.lane
	var damage := 1
	if target:
		if target.hp <= 0:
			return
		var before: int = target.hp
		var critical: bool = u.key == "N02" and not target.shield and rng.randf() < 0.12
		_hit(
			target,
			(
				maxi(1, power(u) - int(target.key == "I03" and not u.get("aim", 0)))
				* (2 if critical else 1)
			),
			false,
			u.get("aim", 0) > 0
		)
		damage = before - maxi(0, target.hp)
		if not safe and u.key != "I02" and target.key == "S01" and target.hp > 0 and not target.ice:
			_hit(u, 1)
		if not safe and u.key != "I02" and target.hp > 0 and target.get("counter", 0):
			_hit(u, power(target))
		if not safe and u.key != "I02" and target.hp > 0 and target.get("reflect", 0):
			_hit(u, Book.magic(target), true)
		if u.key == "B01" or u.get("toxic", 0):
			target.poison = 3
		if u.suit == "I" and u.land == 3 and rng.randf() < 0.1:
			target.ice = true
		if u.hp > 0 and damage > 0:
			var drain := (
				int(u.key == "B03") * 2
				+ int(u.suit == "B" and u.land == 2)
				+ int(active == 1 and chapter == 3)
			)
			u.hp = mini(u.cap, u.hp + drain)


func _grow(u: Dictionary, amount: int) -> void:
	var n := mini(amount, 6 - u.growth)
	u.hp += n
	u.cap += n
	u.growth += n


func _buff(u: Dictionary, n: int) -> void:
	u.atk = mini(int(data.cards[u.key].atk) + 4, u.atk + n)


func spell_damage(key: String, index: int = -1, owner: int = -1) -> int:
	var side: int = active if owner < 0 else owner
	if (
		sides[side].origins.has(index)
		and int(sides[side].origins[index].get("uid", -1)) >= 0
	):
		return maxi(1, sides[side].origins[index].magic + SPELL_SHIFT[key])
	var best := 0
	for caster in units(side):
		best = maxi(best, Book.magic(caster))
	return maxi(1, (best if best else 3) + int(SPELL_SHIFT[key]))


func _cast(key: String, x, y, lane: int, index: int) -> bool:
	if key in Book.SPELLS:
		return Book.cast(self, key, x, y)
	if key in ["SP01", "SP04", "SP07", "SP05", "F01"] and not y:
		return false
	if key in ["SP02", "SP03", "SP06", "SP08", "SP11"] and not x:
		return false
	match key:
		"SP01":
			_hit(y, spell_damage(key, index), true)
		"SP02":
			x.hp = mini(x.cap, x.hp + 4)
		"SP03":
			if x.suit != "C":
				return false
			x.atk = maxi(
				x.atk,
				mini(int(data.cards[x.key].atk) + (2 if x.attack_cost == 1 else 4), x.atk + 2)
			)
		"SP04":
			y.ice = true
		"SP06":
			x.shield = true
		"SP07":
			_hit(y, spell_damage(key, index), true)
			var allies := units(active)
			allies.sort_custom(func(l, r): return l.hp - l.cap < r.hp - r.cap)
			allies[0].hp = mini(allies[0].cap, allies[0].hp + 2)
		"F01":
			_hit(y, spell_damage(key, index), true)
		"L01", "L02", "L03", "L04":
			if not x or x.land == EARTH.find(key):
				return false
			_release_land(x)
			x.land = EARTH.find(key)
			_terrain(lane)
		"SP05":
			_hit(y, spell_damage(key, index), true)
			y.poison = 3
		"SP08":
			x.poison = 0
			x.ice = false
			x.hp = mini(x.cap, x.hp + 2)
		"SP11":
			_grow(x, 3)
		"SP12":
			var options := units(1 - active)
			if options.is_empty():
				return false
			_hit(options[rng.randi_range(0, options.size() - 1)], spell_damage(key, index), true)
		"F02":
			_boom()
		"SP10", "F04":
			for u in units(1 - active):
				_hit(u, spell_damage(key, index), true)
				if key == "SP10":
					u.ice = true
		"F03", "F05":
			for u in units(active):
				if key == "F03":
					u.hp = mini(u.cap, u.hp + 5)
				else:
					u.shield = true
		"SP09", "F06":
			if extra or (key == "SP09" and not units(active).any(func(v): return v.suit == "C")):
				return false
			extra = true
			for u in sides[active].row:
				if u and (key == "F06" or u.suit == "C"):
					strike(u, key == "F06")
		_:
			return false
	return true


func _play(index: int, lane: int) -> bool:
	var a: Dictionary = sides[active]
	if index >= a.hand.size():
		return false
	var key: String = a.hand[index]
	var c: Dictionary = data.cards[key]
	if turn == 0:
		if not c.hp or not cheap(key) or a.row[lane] != null:
			return false
		_spawn(0, key, lane)
		a.deployed = true
		_remove(a, index)
		var foe: Dictionary = sides[1]
		for i in foe.hand.size():
			if cheap(foe.hand[i]):
				_spawn(1, foe.hand[i], (lane + 2) % AlphaRules.ACTIVE_BATTLE_SLOTS)
				foe.deployed = true
				_remove(foe, i)
				break
		_begin()
		return true
	if c.cost > a.energy:
		return false
	var is_personal_card: bool = a.origins.has(index) and int(a.origins[index].get("uid", -1)) >= 0
	if _source_card_blocked(a, index):
		return false
	if c.hp > 0:
		if a.row[lane] or units(active).size() + a.discard.size() >= AlphaRules.STRATEGIC_ARMY_CAP:
			return false
		_spawn(active, key, lane)
		a.deployed = true
	else:
		if not _cast(key, a.row[lane], sides[1 - active].row[lane], lane, index):
			return false
		if key not in EARTH and key != "Cornlands":
			a.used.append(key)
		if not is_personal_card and not key.begins_with("F"):
			a.support_discard.append(key)
	if key not in ["F01", "F02", "F03", "F04", "F05", "F06"]:
		a.meter += 1
		if a.meter >= AlphaRules.FLOP_THRESHOLD and hand_spell_count(a) < AlphaRules.MAX_HAND_SIZE:
			a.meter = 0
			var reward: String = a.flop.pop_front()
			a.hand.append(reward)
			a.flop.append(reward)
	a.energy -= int(c.cost)
	_remove(a, index)
	return true


func _activate(u: Dictionary, lane: int) -> bool:
	var a: Dictionary = sides[active]
	match u.key:
		"C01", "S04":
			if not a.row[lane]:
				return false
			var ally: Dictionary = a.row[lane]
			if u.key == "C01":
				_buff(ally, 1)
			else:
				ally.hp = mini(ally.cap, ally.hp + 3)
		"C03":
			var enemy = sides[1 - active].row[lane]
			if not enemy:
				return false
			enemy.shield = false
			_hit(enemy, 2)
		"C06":
			for ally in units(active):
				if ally.suit == "C":
					_buff(ally, 1)
		"B05", "I01":
			var target = sides[1 - active].row[lane]
			if not target:
				return false
			if u.key == "B05":
				target.poison = 3
			else:
				target.ice = true
		"I05", "N03":
			for foe in units(1 - active):
				if u.key == "I05":
					foe.ice = true
				else:
					_hit(foe, 2)
		"C02":
			if a.row[lane]:
				return false
			a.row[u.lane] = null
			a.row[lane] = u
			u.lane = lane
			_terrain(lane)
		"N02", "B02":
			_reward(u)
		"N01":
			_reward(u)
		"S01", "S05":
			for ally in a.row:
				if not ally or (u.key == "S01" and ally.uid != u.uid):
					continue
				var n := mini(6 - ally.growth, 2 if u.key == "S01" else 1)
				ally.growth += n
				ally.hp += n
				ally.cap += n
				if u.key == "S05":
					ally.atk = mini(int(data.cards[ally.key].atk) + 4, ally.atk + 1)
		_:
			return false
	return true


func act(kind: String, index: int = 0, lane: int = 0) -> bool:
	if (
		winner != -1
		or index < 0
		or lane < 0
		or lane >= AlphaRules.ACTIVE_BATTLE_SLOTS
		or (turn == 0 and kind != "play")
	):
		return false
	var p := active
	var a: Dictionary = sides[p]
	var card_id := ""
	if kind == "play" and index < a.hand.size():
		card_id = a.hand[index]
	elif (
		kind in ["attack", "drag", "flip"]
		and index < AlphaRules.ACTIVE_BATTLE_SLOTS
		and a.row[index]
	):
		card_id = a.row[index].key
	match kind:
		"play":
			if not _play(index, lane):
				return false
		"end":
			a.deployed = false
			for u in a.row:
				if u:
					u.temp = 0
					Book.finish(u)
			active = 1 - active
			_begin()
		"attack", "drag", "flip":
			if index >= AlphaRules.ACTIVE_BATTLE_SLOTS or not a.row[index] or a.row[index].tired:
				return false
			var u: Dictionary = a.row[index]
			if kind == "flip":
				if not _activate(u, lane):
					return false
			else:
				if a.energy < attack_cost(u) or not sides[1 - p].row[lane]:
					return false
				a.energy -= attack_cost(u)
				var hit: bool = defender_for(u, lane) != null
				strike(u, false, lane)
				u.tired = true # one basic attack per creature turn; bonus effects call strike directly
				if hit:
					_reward(u)
			if kind == "flip":
				u.tired = true
		_:
			return false
	last_card = card_id
	last_side = p
	last_lane = index if kind in ["drag", "attack"] else lane
	last_action = kind
	_clean()
	return true


func _priority(key: String, j: int) -> int:
	var target = sides[1 - active].row[j]
	if active == 0 or chapter < 2:
		return int(not target)
	var card: Dictionary = data.cards[key]
	if card.hp:
		if not target:
			return 0
		if (rush or key in ["I04", "S03"]) and target.hp <= card.atk and not target.shield:
			return -2
		return 1 if power(target) >= card.hp else -1
	if key in ["SP02", "SP06", "SP03", "SP11"]:
		var ally = sides[active].row[j]
		if not ally:
			return 1
		return ally.hp - ally.cap if key == "SP02" else -ally.atk
	return -target.atk if target else 0


func _tactic(a: Dictionary, allies: Array, foes: Array) -> bool:
	var foe: Dictionary = foes[0]
	var ready: Dictionary = allies[0]
	var wounded: Dictionary = allies[0]
	for u in allies:
		if u.cap - u.hp > wounded.cap - wounded.hp:
			wounded = u
		if not u.tired and (ready.tired or power(u) > power(ready)):
			ready = u
	var best := 0
	var choice := [0, 0]
	for i in a.hand.size():
		var k: String = a.hand[i]
		var cost: int = data.cards[k].cost
		if cost > a.energy or data.cards[k].hp or _source_card_blocked(a, i):
			continue
		var lane: int = foe.lane
		var score := 0
		match k:
			"SP01", "SP05", "SP07", "F01":
				if not foe.shield:
					var damage := spell_damage(k, i)
					score = 100 if damage >= foe.hp else 42 + damage - cost
			"SP04":
				for enemy in foes:
					if not enemy.ice and power(enemy) >= 3:
						score = 52
						lane = enemy.lane
						break
			"SP10", "F04":
				score = 70 if foes.size() > 1 else 34
			"SP06", "F05":
				if not wounded.shield:
					score = 62 if wounded.hp * 2 <= wounded.cap else 36
					lane = wounded.lane
			"SP02", "SP08", "F03":
				if wounded.cap - wounded.hp >= 3 or (k == "SP08" and wounded.poison):
					score = 60
					lane = wounded.lane
			"SP03", "L01", "F02":
				if (
					ready.suit == "C"
					and not ready.tired
					and a.energy >= cost + attack_cost(ready)
					and (k != "L01" or ready.land != 0)
					and ready.atk < data.cards[ready.key].atk + (2 if ready.attack_cost == 1 else 4)
				):
					score = 64
					lane = ready.lane
			"F06", "SP09":
				if not extra and (k == "F06" or allies.any(func(u): return u.suit == "C")):
					score = 72
			"SP11":
				if wounded.growth < 6:
					score = 32
					lane = wounded.lane
			"SP12":
				score = 30
		if k in Book.SPELLS and (k != "Wizard Rawk" or turn > 1):
			score = 38
			if k not in Book.HOSTILE:
				lane = wounded.lane
		if score > best:
			best = score
			choice = [i, lane]
	return best > 0 and act("play", choice[0], choice[1])


func bot() -> void:
	var a: Dictionary = sides[active]
	var allies := units(active)
	if allies.size() < 2:
		var best := -1
		var value := -1.0
		for i in a.hand.size():
			var c: Dictionary = data.cards[a.hand[i]]
			if c.hp and c.cost <= a.energy:
				var score: float = (
					c.atk + float(c.hp) / 6.0 - c.cost * 0.5 + rng.randf_range(0, 2.5)
				)
				if score > value:
					best = i
					value = score
		if best >= 0 and act("play", best, a.row.find(null)):
			return
	if not (active and chapter == 0 and turn == 1):
		var foes := units(1 - active)
		if not foes.is_empty():
			foes.sort_custom(func(l, r): return l.hp + int(l.shield) * 4 < r.hp + int(r.shield) * 4)
			allies.sort_custom(func(l, r): return power(l) * attack_cost(r) > power(r) * attack_cost(l))
			for u in allies:
				if (
					not foes[0].shield
					and power(u) >= foes[0].hp + int(foes[0].key == "I03")
					and act("attack", u.lane, foes[0].lane)
				):
					return
			if _tactic(a, allies, foes):
				return
			for u in allies:
				if act("attack", u.lane, foes[0].lane):
					return
	var order := range(a.hand.size())
	order.sort_custom(func(i, j): return data.cards[a.hand[i]].cost > data.cards[a.hand[j]].cost)
	for i in order:
		var key: String = a.hand[i]
		if (
			(data.cards[key].hp and allies.size() >= 3)
			or key == "SP08"
			or data.cards[key].cost > a.energy
		):
			continue
		var lanes := [0, 1, 2, 3]
		lanes.sort_custom(func(x, y): return _priority(key, x) < _priority(key, y))
		for j in lanes:
			if key in EARTH and (not a.row[j] or a.row[j].suit != "CSBI"[EARTH.find(key)]):
				continue
			if active and chapter >= 2:
				var ally = a.row[j]
				var target = sides[0].row[j]
				if key == "SP02" and ally and ally.hp == ally.cap:
					continue
				if key == "SP06" and ally and ally.shield:
					continue
				if key == "SP04" and target and (target.ice or target.key == "I03"):
					continue
				if key in ["SP09", "F02"] and not units(1).any(func(u): return u.suit == "C"):
					continue
				if key == "SP10" and units(0).is_empty():
					continue
			if act("play", i, j):
				return
	if active and chapter >= 6 and turn % 3 == 0:
		for j in AlphaRules.ACTIVE_BATTLE_SLOTS:
			if a.row[j] and a.row[j].key == "C06" and act("flip", j, j):
				return
	act("end")


func frame() -> Dictionary:
	var units := []
	for side in sides:
		for u in side.row:
			if u:
				var view: Dictionary = u.duplicate()
				view.atk = power(u)
				view.magic = Book.magic(u)
				units.append(view)
	return {
		"side": last_side,
		"action": last_action,
		"lane": last_lane,
		"impact": impact if last_action in ["drag", "attack"] and impact >= 0 else last_lane,
		"turn": turn,
		"meter": [sides[0].meter, sides[1].meter],
		"units": units
	}
