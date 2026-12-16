# gdlint: disable=max-returns
extends RefCounted
## Tutorial duel. No nodes, input, timers or animation dependencies.
const LINK = {"N": "SP01", "S": "SP06", "C": "SP03", "B": "SP07", "I": "SP04"}
var data: Dictionary
var sides: Array = []
var active := 0
var turn := 0
var pressure := 0
var winner := -1
var skill_used := false
var extra := false
var serial := 0
var rng := RandomNumberGenerator.new()
var last_action := "deploy"
var last_side := 0
var last_lane := 0


func _init(content: Dictionary, initial_seed: int) -> void:
	data = content
	rng.seed = initial_seed
	for p in 2:
		var side := {
			"hp": int(data.hp[p]),
			"deck": data.decks[p].duplicate(),
			"discard": [],
			"hand": [],
			"row": [null, null, null, null],
			"energy": 0,
			"meter": 0,
			"heal": 2
		}
		sides.append(side)
		shuffle_deck(side.deck)
		for n in 4:
			draw_card(side)
		if not side.hand.any(cheap):
			for j in side.deck.size():
				if cheap(side.deck[j]):
					var swap: String = side.hand[0]
					side.hand[0] = side.deck[j]
					side.deck[j] = swap
					break


func shuffle_deck(deck: Array) -> void:
	for n in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, n)
		var tmp: String = deck[j]
		deck[j] = deck[n]
		deck[n] = tmp


func draw_card(side: Dictionary) -> void:
	if side.deck.is_empty():
		side.deck = side.discard
		side.discard = []
		shuffle_deck(side.deck)
	if not side.deck.is_empty():
		side.hand.append(side.deck.pop_back())


func cheap(key: String) -> bool:
	return data.cards[key].hp > 0 and data.cards[key].cost <= 3


func power(u: Dictionary) -> int:
	return u.atk + u.temp + int(u.lane == 0 and u.suit == "C")


func spawn(p: int, key: String, lane: int) -> void:
	var c: Dictionary = data.cards[key]
	var hp := int(c.hp) + int(key[0] == "S" and lane == 1)
	serial += 1
	sides[p].row[lane] = {
		"side": p,
		"lane": lane,
		"key": key,
		"uid": serial,
		"name": c.name,
		"suit": key[0],
		"atk": int(c.atk),
		"temp": 0,
		"hp": hp,
		"cap": hp,
		"tired": key not in ["S03", "I04"],
		"shield": key == "S02",
		"poison": 0,
		"ice": false,
		"linked": true,
		"growth": 0
	}


func breach() -> void:
	if pressure < 2:
		pressure += 1
		var victim: Dictionary = sides[1 - active]
		victim.hp = maxi(0, victim.hp - 1)


func clean() -> void:
	for p in 2:
		var side: Dictionary = sides[p]
		for lane in 4:
			var u = side.row[lane]
			if u and u.hp <= 0:
				side.discard.append(u.key)
				side.row[lane] = null
				if p != active:
					breach()
		if side.hp <= 0:
			winner = 1 - p


func hit(u: Dictionary, damage: int) -> void:
	if u.shield:
		u.shield = false
	else:
		u.hp -= damage


func begin() -> void:
	var a: Dictionary = sides[active]
	if active == 0:
		turn += 1
	pressure = 0
	extra = false
	a.energy = mini(10, turn)
	draw_card(a)
	for u in a.row:
		if not u:
			continue
		u.tired = u.ice
		u.ice = false
		if u.poison > 0:
			hit(u, 1)
			u.poison -= 1
	clean()
	if a.row.count(null) == 4:
		for pile in [a.deck, a.discard]:
			for i in pile.size():
				var c: Dictionary = data.cards[pile[i]]
				if c.hp > 0 and c.cost <= a.energy:
					a.hand.append(pile.pop_at(i))
					return


func heal_hero(amount: int) -> void:
	var a: Dictionary = sides[active]
	var gain := mini(amount, mini(a.heal, int(data.hp[active]) - a.hp))
	a.hp += gain
	a.heal -= gain


func strike(u: Dictionary, safe: bool = false) -> void:
	var target = sides[1 - active].row[u.lane]
	var damage := 1
	if target:
		var before: int = target.hp
		var critical: bool = u.key == "N02" and not target.shield and rng.randf() < 0.12
		hit(target, power(u) * (2 if critical else 1))
		damage = before - maxi(0, target.hp)
		if not safe and target.key == "S01" and target.hp > 0 and not target.ice:
			hit(u, 1)
		if u.key == "B01":
			target.poison = 3
		if u.suit == "I" and u.lane == 3 and rng.randf() < 0.1:
			target.ice = true
	else:
		breach()
	heal_hero((damage if u.key == "B03" else 0) + int(u.suit == "B" and u.lane == 2))


func cast(key: String, x, y) -> bool:
	if key in ["SP01", "SP04", "SP07", "F01"] and not y:
		return false
	if key in ["SP02", "SP03", "SP06"] and not x:
		return false
	match key:
		"SP01":
			hit(y, 3)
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
			hit(y, 2)
			heal_hero(2)
		"F01":
			hit(y, 4)
		"F06":
			if extra:
				return false
			extra = true
			for u in sides[active].row:
				if u:
					strike(u, true)
		_:
			return false
	return true


func play(index: int, lane: int) -> bool:
	var a: Dictionary = sides[active]
	if index >= a.hand.size():
		return false
	var key: String = a.hand[index]
	var c: Dictionary = data.cards[key]
	if turn == 0:
		if not cheap(key):
			return false
		spawn(0, key, lane)
		a.hand.remove_at(index)
		var foe: Dictionary = sides[1]
		for i in foe.hand.size():
			if cheap(foe.hand[i]):
				spawn(1, foe.hand.pop_at(i), (lane + 2) % 4)
				break
		begin()
		return true
	if c.cost > a.energy:
		return false
	if c.hp > 0:
		if a.row[lane]:
			return false
		spawn(active, key, lane)
	else:
		if not cast(key, a.row[lane], sides[1 - active].row[lane]):
			return false
		a.discard.append(key)
		if key.begins_with("SP"):
			a.meter += 1
			if a.meter == 5:
				a.meter = 0
				# The introductory opponent never uses hero cards.
				if active == 0:
					a.hand.append(["F01", "F06"][rng.randi_range(0, 1)])
	a.energy -= int(c.cost)
	a.hand.remove_at(index)
	return true


func activate(u: Dictionary, lane: int) -> bool:
	var a: Dictionary = sides[active]
	match u.key:
		"C02":
			if a.row[lane]:
				return false
			a.row[u.lane] = null
			a.row[lane] = u
			u.lane = lane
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
	match kind:
		"play":
			if not play(index, lane):
				return false
		"end":
			for u in a.row:
				if u:
					u.temp = 0
			active = 1 - active
			begin()
		"hero":
			if active != 0 or skill_used or not a.row[lane]:
				return false
			a.row[lane].temp += 2
			skill_used = true
		"attack", "drag", "flip":
			if index >= 4 or not a.row[index] or a.row[index].tired:
				return false
			var u: Dictionary = a.row[index]
			if kind == "flip":
				if not activate(u, lane):
					return false
			else:
				if index != lane:
					return false
				strike(u)
				if kind == "drag" and u.linked:
					a.hand.append(LINK[u.suit])
					u.linked = false
			u.tired = true
		_:
			return false
	last_side = p
	last_lane = lane
	last_action = kind
	clean()
	return true


func bot() -> void:
	var a: Dictionary = sides[active]
	var order := range(a.hand.size())
	order.sort_custom(func(i, j): return data.cards[a.hand[i]].cost > data.cards[a.hand[j]].cost)
	for i in order:
		for j in 4:
			if act("play", i, j):
				return
	if active == 0 or turn > 1:
		for j in 4:
			if act("drag" if active == 0 else "attack", j, j):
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
		"action": last_action,
		"lane": last_lane,
		"turn": turn,
		"hp": [sides[0].hp, sides[1].hp],
		"units": units
	}
