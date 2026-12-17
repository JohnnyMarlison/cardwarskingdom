# gdlint: disable=max-returns
extends RefCounted
## Campaign duel. No nodes, input, timers or animation dependencies.
const SPELL_SHIFT = {"SP01": 0, "SP05": -1, "SP07": -1, "SP10": -2, "SP12": -1, "F01": 1, "F04": -1}
const EARTH = ["L01", "L02", "L03", "L04"]
const SPECIALS = [["F01", "F06"], ["F02", "F04"], ["F03", "F05"]]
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
var turn := 0
var pressure := 0
var winner := -1
var skill_used := false
var cooldown := 0
var chapter := 0
var hero := 0
var forts := [0, 0]
var phase := 1
var rush := false
var specialty := ""
var extra := false
var serial := 0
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
	data.hp = content.balance[level].slice(0, 2)
	# Cross-lane focus fire accelerates mid-campaign eliminations.
	if level in [2, 3, 4, 5]:
		var delta: Vector2i = {
			2: Vector2i(1, 1), 3: Vector2i(4, 0), 4: Vector2i(1, 2), 5: Vector2i(1, 1)
		}[level]
		data.hp[0] += delta.x
		data.hp[1] += delta.y
	# Offset the final opponent’s extra support draws without reducing minimum rounds.
	if level == 7:
		data.hp[0] += 4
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
	if chapter >= 5:
		forts.fill(6)
	rng.seed = initial_seed
	for p in 2:
		var side := {
			"hp": int(data.hp[p]),
			"deck": [],
			"support": [],
			"used": [],
			"discard": [],
			"hand": [],
			"row": [null, null, null, null],
			"energy": 0,
			"origins": {},
			"meter": 0,
			"heal": 2
		}
		# Independent draw and discard piles. Keep stable command indices across both trays.
		for key in data.decks[p]:
			if data.cards[key].hp:
				side.deck.append(key)
			else:
				side.support.append(key)
		sides.append(side)
		_shuffle_deck(side.support)
		_shuffle_deck(side.deck)
		for n in 4:
			_creature(side)
		if not side.hand.any(cheap):
			for j in side.deck.size():
				if cheap(side.deck[j]):
					var swap: String = side.hand[0]
					side.hand[0] = side.deck[j]
					side.deck[j] = swap
					break
		for n in 3:
			_support(side)


func _shuffle_deck(deck: Array) -> void:
	for n in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, n)
		var tmp: String = deck[j]
		deck[j] = deck[n]
		deck[n] = tmp


func _support(side: Dictionary) -> void:
	if not side.support.is_empty():
		side.hand.append(side.support.pop_back())


func draw_card(side: Dictionary) -> void:
	_creature(side)


func _reward(u: Dictionary) -> void:
	var side: Dictionary = sides[u.side]
	side.origins[side.hand.size()] = {"key": u.key, "magic": u.magic, "uid": u.uid}
	side.hand.append(POOLS[u.key][u.next_card])
	u.next_card = (u.next_card + 1) % 5


func _remove(side: Dictionary, index: int) -> void:
	side.hand.remove_at(index)
	var remaining := {}
	for i in side.origins:
		if i != index:
			remaining[i - int(i > index)] = side.origins[i]
	side.origins = remaining


func _creature(side: Dictionary) -> void:
	if side.deck.is_empty():
		side.deck = side.discard
		side.discard = []
		_shuffle_deck(side.deck)
	if not side.deck.is_empty():
		side.hand.append(side.deck.pop_back())


func cheap(key: String) -> bool:
	return data.cards[key].hp > 0 and data.cards[key].cost <= 3


func power(u: Dictionary) -> int:
	return u.atk + u.temp + int(u.land == 0 and u.suit == "C")


static func magic_for(key: String, c: Dictionary) -> int:
	return 4 if key in ["I05", "S04", "B05", "N03", "I01"] else (3 if c.cost >= 3 else 2)


func _spawn(p: int, key: String, lane: int) -> void:
	var c: Dictionary = data.cards[key]
	var hp := int(c.hp) + 2 * int(chapter == 2 and p == 1)
	serial += 1
	sides[p].row[lane] = {
		"side": p,
		"lane": lane,
		"key": key,
		"uid": serial,
		"name": c.name,
		"suit": key[0],
		"atk": int(c.atk),
		"attack_cost": ceili(c.cost / 2.0),
		"magic": magic_for(key, c),
		"temp": 0,
		"hp": hp,
		"cap": hp,
		"tired": key not in ["S03", "I04"],
		"shield": key == "S02",
		"poison": 0,
		"ice": false,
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
			u.temp = maxi(u.temp, 3)


func _breach() -> void:
	if pressure < 2:
		pressure += 1
		var victim: Dictionary = sides[1 - active]
		victim.hp = maxi(0, victim.hp - 1)


func _release_land(u: Dictionary) -> void:
	if u.land >= 0:
		sides[u.side].used.append(EARTH[u.land])
		u.land = -1


func _clean() -> void:
	for p in 2:
		var side: Dictionary = sides[p]
		for lane in 4:
			var u = side.row[lane]
			if u and u.hp <= 0:
				_release_land(u)
				side.discard.append(u.key)
				side.row[lane] = null
				if p != active:
					_breach()
		if side.hp <= 0:
			winner = 1 - p


func _hit(u: Dictionary, damage: int) -> void:
	if u.shield:
		u.shield = false
	else:
		u.hp -= damage


func _begin() -> void:
	var a: Dictionary = sides[active]
	if active == 0:
		turn += 1
	pressure = 0
	extra = false
	a.energy = mini(10, turn + 2)
	draw_card(a)
	for u in a.row:
		if not u:
			continue
		u.tired = u.ice
		u.ice = false
		if u.poison > 0:
			_hit(u, 1)
			u.poison -= 1
	_clean()
	_reinforce(a)
	if active == 0:
		cooldown = maxi(0, cooldown - 1)
		skill_used = cooldown > 0
		rush = (
			specialty != ""
			and (turn % 2 == 0 or units(0).is_empty() or (specialty == "B" and a.heal == 0))
		)
	else:
		var period := int(data.balance[chapter][2])
		rush = period > 0 and turn % period == 0
		if chapter == 7:
			var next := 1 + int(a.hp * 3 <= data.hp[1] * 2) + int(a.hp * 3 <= data.hp[1])
			if next > phase:
				phase = next
				draw_card(a)
			if phase == 3 and turn % 2 == 0:
				draw_card(a)
		if turn % (2 if phase >= 2 else 3) == 0:
			if chapter >= 6:
				_boom()
			var targets := units(0)
			if chapter == 4 and targets.size():
				targets[rng.randi_range(0, targets.size() - 1)].ice = true
	if chapter == 5:
		if rng.randi_range(0, 1):
			draw_card(a)
		else:
			a.energy = mini(10, a.energy + 1)


func _reinforce(a: Dictionary) -> void:
	if a.row.count(null) == 4:
		for pile in [a.deck, a.discard]:
			for i in pile.size():
				var c: Dictionary = data.cards[pile[i]]
				if c.hp > 0 and c.cost <= a.energy:
					a.hand.append(pile.pop_at(i))
					return


func _heal_hero(amount: int) -> void:
	var a: Dictionary = sides[active]
	var gain := mini(amount, mini(a.heal, int(data.hp[active]) - a.hp))
	a.hp += gain
	a.heal -= gain


func _siege(damage: int) -> void:
	forts[1 - active] = maxi(0, forts[1 - active] - damage)
	if forts[1 - active] == 0:
		_breach()


func defender_for(u: Dictionary, lane: int = -1):
	# Direct targeting takes precedence; guards still intercept open breaches.
	if lane >= 0 and sides[1 - active].row[lane]:
		return sides[1 - active].row[lane]
	var target = sides[1 - active].row[u.lane]
	if u.key not in ["B04", "I02"]:
		for defender in units(1 - active):
			if defender.hp > 0 and defender.key in ["C05", "I03"]:
				target = defender
				break
	return target


func strike(u: Dictionary, safe: bool = false, lane: int = -1) -> void:
	if u.key == "I03":
		return
	var target = defender_for(u, lane)
	impact = target.lane if target else u.lane
	var damage := 1
	if target:
		if target.hp <= 0:
			return
		var before: int = target.hp
		var critical: bool = u.key == "N02" and not target.shield and rng.randf() < 0.12
		_hit(target, maxi(1, power(u) - int(target.key == "I03")) * (2 if critical else 1))
		damage = before - maxi(0, target.hp)
		if not safe and u.key != "I02" and target.key == "S01" and target.hp > 0 and not target.ice:
			_hit(u, 1)
		if u.key == "B01":
			target.poison = 3
		if u.suit == "I" and u.land == 3 and rng.randf() < 0.1:
			target.ice = true
	elif u.lane == 3 and forts[1 - active] > 0:
		_siege(power(u))
		return
	else:
		_breach()
	_heal_hero(
		(
			(damage if u.key == "B03" else 0)
			+ int(u.suit == "B" and u.land == 2)
			+ int(active == 1 and chapter == 3)
		)
	)


func _grow(u: Dictionary, amount: int) -> void:
	var n := mini(amount, 6 - u.growth)
	u.hp += n
	u.cap += n
	u.growth += n


func _buff(u: Dictionary, n: int) -> void:
	u.atk = mini(int(data.cards[u.key].atk) + 4, u.atk + n)


func spell_damage(key: String, index: int = -1, owner: int = -1) -> int:
	var side: int = active if owner < 0 else owner
	if sides[side].origins.has(index):
		return maxi(1, sides[side].origins[index].magic + SPELL_SHIFT[key])
	var best := 0
	for caster in units(side):
		best = maxi(best, caster.magic)
	return maxi(1, (best if best else 3) + int(SPELL_SHIFT[key]))


func _cast(key: String, x, y, lane: int, index: int) -> bool:
	if key in ["SP01", "SP04", "SP07", "SP05", "F01"] and not y:
		return false
	if key in ["SP02", "SP03", "SP06", "SP08", "SP11"] and not x:
		return false
	match key:
		"SP01":
			_hit(y, spell_damage(key, index))
		"SP02":
			x.hp = mini(x.cap, x.hp + 4)
		"SP03":
			if x.suit != "C":
				return false
			x.atk = mini(int(data.cards[x.key].atk) + 4, x.atk + 2)
		"SP04":
			y.ice = true
		"SP06":
			x.shield = true
		"SP07":
			_hit(y, spell_damage(key, index))
			_heal_hero(2)
		"F01":
			_hit(y, spell_damage(key, index))
		"L01", "L02", "L03", "L04":
			if not x or x.land == EARTH.find(key):
				return false
			_release_land(x)
			x.land = EARTH.find(key)
			_terrain(lane)
		"SP05":
			_hit(y, spell_damage(key, index))
			y.poison = 3
		"SP08":
			_release_land(x)
			sides[active].hand.append(x.key)
			sides[active].row[lane] = null
		"SP11":
			_grow(x, 3)
		"SP12":
			var options := units(1 - active)
			if options.is_empty():
				return false
			_hit(options[rng.randi_range(0, options.size() - 1)], spell_damage(key, index))
		"F02":
			_boom()
		"SP10", "F04":
			for u in units(1 - active):
				_hit(u, spell_damage(key, index))
				if key == "SP10":
					u.ice = true
		"F03", "F05":
			for u in units(active):
				if key == "F03":
					u.hp = mini(u.cap, u.hp + 5)
				else:
					u.shield = true
		"SP09", "F06":
			if extra:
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
		if not cheap(key):
			return false
		_spawn(0, key, lane)
		_remove(a, index)
		var foe: Dictionary = sides[1]
		for i in foe.hand.size():
			if cheap(foe.hand[i]):
				_spawn(1, foe.hand[i], (lane + 2) % 4)
				_remove(foe, i)
				break
		_begin()
		return true
	if c.cost > a.energy:
		return false
	if c.hp > 0:
		if a.row[lane]:
			return false
		_spawn(active, key, lane)
	else:
		if not _cast(key, a.row[lane], sides[1 - active].row[lane], lane, index):
			return false
		if not key in EARTH:
			a.used.append(key)
		if key.begins_with("SP"):
			a.meter += 1
			if a.meter == 5:
				a.meter = 0
				a.hand.append(SPECIALS[hero if active == 0 else 1][rng.randi_range(0, 1)])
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
			if lane != 3 or not forts[1 - active]:
				return false
			_siege(3 * power(u))
		"C06":
			for ally in units(active):
				if ally.suit == "C":
					_buff(ally, 2)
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
			draw_card(a)
		"N01":
			a.energy = mini(10, a.energy + 1)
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
	if winner != -1 or index < 0 or lane < 0 or lane >= 4 or (turn == 0 and kind != "play"):
		return false
	var p := active
	var a: Dictionary = sides[p]
	var card_id := ""
	if kind == "play" and index < a.hand.size():
		card_id = a.hand[index]
	elif kind in ["attack", "drag", "flip"] and index < 4 and a.row[index]:
		card_id = a.row[index].key
	match kind:
		"play":
			if not _play(index, lane):
				return false
		"end":
			for u in a.row:
				if u:
					u.temp = 0
			active = 1 - active
			_begin()
		"hero":
			if active != 0 or skill_used:
				return false
			match hero:
				0:
					if not a.row[lane]:
						return false
					a.row[lane].temp += 2
				1:
					if not units(0).any(func(unit): return unit.suit == "C" and unit.temp < 3):
						return false
					_boom()
				2:
					if a.energy == 10:
						return false
					a.energy = mini(10, a.energy + 2)
			cooldown = 999 if hero == 0 else 3
			skill_used = true
		"attack", "drag", "flip":
			if index >= 4 or not a.row[index] or a.row[index].tired:
				return false
			var u: Dictionary = a.row[index]
			if kind == "flip":
				if not _activate(u, lane):
					return false
			else:
				if (
					u.key == "I03"
					or a.energy < u.attack_cost
					or (index != lane and not sides[1 - p].row[lane])
				):
					return false
				a.energy -= u.attack_cost
				var hit: bool = defender_for(u, lane) != null
				strike(u, false, lane)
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


func bot() -> void:
	var a: Dictionary = sides[active]
	var order := range(a.hand.size())
	order.sort_custom(func(i, j): return data.cards[a.hand[i]].cost > data.cards[a.hand[j]].cost)
	for i in order:
		var key: String = a.hand[i]
		if key == "SP08" or data.cards[key].cost > a.energy:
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
	if active and chapter >= 6:
		for j in 4:
			if a.row[j] and a.row[j].key == "C06" and act("flip", j, j):
				return
	if not (active and chapter == 0 and turn == 1):
		for j in 4:
			var attacker = a.row[j]
			if not attacker or attacker.tired or attacker.attack_cost > a.energy:
				continue
			var dest: int = j
			if sides[1 - active].row[j] or pressure >= 2:
				for foe in units(1 - active):
					if not foe.shield and foe.hp + int(foe.key == "I03") <= power(attacker):
						dest = foe.lane
						break
			if pressure >= 2 and not sides[1 - active].row[dest]:
				continue
			if act("attack" if active and chapter < 2 else "drag", j, dest):
				return
	act("end")


func frame() -> Dictionary:
	var units := []
	for side in sides:
		for u in side.row:
			if u:
				var view: Dictionary = u.duplicate()
				view.atk = power(u)
				units.append(view)
	return {
		"side": last_side,
		"forts": forts,
		"action": last_action,
		"lane": last_lane,
		"impact": impact if last_action in ["drag", "attack"] and impact >= 0 else last_lane,
		"turn": turn,
		"hp": [sides[0].hp, sides[1].hp],
		"units": units
	}
