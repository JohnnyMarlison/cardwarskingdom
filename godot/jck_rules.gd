# gdlint: disable=max-file-lines,max-returns,max-line-length,const-naming-style
extends RefCounted
## Jebus Card Kingdom — правила боя (GDD v0.3), headless-ядро.
## API совместим с battle.gd (act/bot/frame/spell_damage/defender_for/cheap/_spawn,
## winner = -1, sides[*] c row/hand/energy/meter, Book/SPELL_SHIFT/EARTH/roster/
## magic_for как статические) — для переиспользования UI (hub.gd).
## Эталон корректности: tests/test_jck_engine.py (pytest, GDD §13).

const AlphaRules = preload("res://alpha_combat_rules.gd")
const START_ENERGY := AlphaRules.STARTING_ACTION_POINTS # Experimental Alpha profile
const MAX_ENERGY := AlphaRules.MAX_ACTION_POINTS
const FIELD_SLOTS := AlphaRules.ACTIVE_BATTLE_SLOTS
const COMMIT_LIMIT := AlphaRules.STRATEGIC_ARMY_CAP
const MAX_HAND_SIZE := AlphaRules.MAX_HAND_SIZE # experimental support/personal spell cap
const METER_FLOP := AlphaRules.FLOP_THRESHOLD
const POISON_DURATION := 3     # старая игра
const COUNTER_BUDGET := 1      # H25
# Чат 17.12: флоп-метр и F-карты отключены из билда (структура — заглушки).
# Чат 19.12: «Флюп»-эффекты существ ВКЛЮЧЕНЫ («карта играет как написана»,
# §14#1 — включение после билда): срабатывание — первая атака за ход.
const FLUP_ENABLED := true     # «Флюп»-эффекты существ
const FLOP_ENABLED := true     # флоп-метр и выдача F-карт (аудит: включены)
const SHIELD_SPAWN := ["S02", "C05"]
const F_CARDS := ["F01", "F02", "F03", "F04", "F05", "F06"]
# Explicit registry: unknown support cards must never spend energy as no-ops.
const BASE_SPELLS := [
	"SP01", "SP02", "SP03", "SP04", "SP05", "SP06", "SP07", "SP08",
	"SP09", "SP10", "SP11", "SP12", "F01", "F02", "F03", "F04", "F05", "F06"
]
const LAND_KEYS := ["L01", "L02", "L03", "L04"]
const EARTH := ["L01", "L02", "L03", "L04"]     # имя из battle.gd (UI)
const Book = preload("res://grimoire.gd")       # данные карт: имена/цели/книга
const SPELL_SHIFT := {
	"SP01": 0, "SP05": -1, "SP07": -1, "SP10": -2, "SP12": -1, "F01": 1, "F04": -1
}
const TAUNT := ["C05", "I03"]
const PIERCE_TAUNT := ["B04", "I02"]
const NO_COUNTER_OUT := ["I02"]
const RUSH := ["S03", "I04", "B04", "C02"]  # C02: «рывок в пустую дорожку» →
	# рывок без линий (чат 19.12, §14#2)
const NO_ATTACK := ["I03"]
const COUNTER_CAPABLE := ["S01"]
const POISON_ON_HIT := ["B01"]
const SPELL_DAMAGE := {
	"SP01": 3, "SP05": 2, "SP07": 2, "SP12": 2, "F01": 4, "F04": 2, "SP10": 1
}
const SPELL_HEAL := {"SP02": 4, "SP07": 2, "SP11": 3, "F03": 5}
const FLAT_ABILITY := {"N03": 2, "C03": 2}
const CRIT := {"N02": [12, 2]}
const VAMP := {"B03": 2}
const SPECIAL_QUEUE := [0, 1]
const SPECIALS := [
	["F01", "F05", "F06", "F04", "F03"],
	["F02", "F06", "F05", "F03", "F01"],
	["F05", "F04", "F03", "F01", "F06"],
]
# Книжные заклинания с вражеской целью линии (battle.gd HOSTILE).
const BOOK_HOSTILE := [
	"Ghost of Maize",
	"Magic Ring",
	"Illusory Anchor",
	"Cripple Seeds",
	"Hoe of Ro",
]

const POOLS := {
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
	"N03": ["SP12", "SP10", "SP11", "SP06", "SP01"],
}

var data: Dictionary = {}
var cards: Dictionary = {}
var sides: Array = []
var active := 0
var winner := -1
var turn := 0
var chapter := 0
var hero := 0
var phase := 1
var rush := false
var round_limit := 0      # совместимость: journey.gd (встречи на карте)
var traits := [0, 0, 0, 0]  # реликты маршрута [сила, hp, магия, энергия] — journey.gd
var hero_atk := 0  # player hero attack/defense modifiers (P01)
var hero_def := 0
var enemy_traits := [0, 0, 0, 0]
var enemy_hero_atk := 0
var enemy_hero_def := 0
var rng := RandomNumberGenerator.new()
var serial := 0
var card_serial := 0
var last_action := "end"
var last_card := ""
var last_side := 0
var last_lane := 0
var impact := -1
var started := false
# Песочница (чат 19.12): трейс всех игровых процессов. Выключено по
# умолчанию — обычные матчи и UI ничего не пишут; включает sandbox_check.
var tracing := false
var events: Array = []
var _uid: Dictionary = {}


func _emit(ev: String, data: Dictionary) -> void:
	if tracing:
		var rec: Dictionary = {"e": ev}
		for k in data:
			rec[k] = data[k]
		events.append(rec)


func _init(content: Dictionary, initial_seed: int = 0, _level: int = 0, _player: int = 0, _deck: Array = []) -> void:
	data = content
	cards = content.get("cards", {})
	if not data.has("factions"):
		var factions := {}
		for k in cards:
			factions[k] = String(k)[0]
		data["factions"] = factions
	chapter = _level
	hero = _player
	var stages: Array = data.get("stages", [])
	if stages.size() > _level:
		data["opponent"] = String(stages[_level][0])
	elif not data.has("opponent"):
		data["opponent"] = "Соперник"
	# колоды сторон как в battle.gd: игрока — deck или профиль, соперника — этап
	var decks: Array = [[], []]
	if _deck.size() > 0:
		decks[0] = _deck
	else:
		var profiles: Array = data.get("profiles", [])
		if profiles.size() > _player:
			decks[0] = profiles[_player].get("deck", [])
	if stages.size() > _level:
		decks[1] = Array(String(stages[_level][4]).split(" "))
	rng.seed = initial_seed
	for p in 2:
		sides.append(_new_side(p))
	# Experimental Alpha: reserve creatures plus a five-card opening support hand.
	for p in 2:
		var squad: Array = _suit_squad("C" if p == 0 else "S")
		var pool: Array = _support_keys()
		if decks[p].size() > 0:
			squad = _roster(decks[p])
			pool = []
			for k in decks[p]:
				if not _is_creature(k) and not F_CARDS.has(k):
					pool.append(k)
		# Profile decks may contain fewer support cards than the experimental
		# opening/draw size. Explicit fallback cards fill only that shortfall.
		var fallback_index := 0
		while pool.size() < AlphaRules.STARTING_HAND_SIZE + AlphaRules.TURN_START_DRAW:
			pool.append(
				AlphaRules.STARTING_SUPPORT_FALLBACK[
					fallback_index % AlphaRules.STARTING_SUPPORT_FALLBACK.size()
				]
			)
			fallback_index += 1
		_shuffle(pool)
		var side: Dictionary = sides[p]
		side.hand = squad.duplicate()
		if p == 1:
			_shuffle(side.hand)
		side.roster = squad  # как в battle.gd: checks.gd roads читает side.roster
		side.support.clear()
		for key in pool:
			side.support.append(_create_card_instance(side, String(key), "SUPPORT", "DECK"))
		for i in AlphaRules.STARTING_HAND_SIZE:
			var instance_id: String = String(side.support.pop_front())
			var card_id: String = String(side.card_instances[instance_id].definition_id)
			var hand_index: int = side.hand.size()
			side.hand.append(card_id)
			_register_hand_card(side, hand_index, card_id, "SUPPORT", -1, "", -1, 0, instance_id)
	_begin_turn(0)


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


# --------------------------------------------------------------- конструкторы

func _new_side(p: int) -> Dictionary:
	return {
		"index": p,
		"hand": [],
		"row": [null, null, null, null],
		"discard": [],
		"lands": [null, null, null, null],
		"meter": 0,
		"flop": SPECIALS[SPECIAL_QUEUE[p]].duplicate(),
		"roster": [],
		"support": [],
		"support_discard": [],
		"used": [],
		"origins": {},
		"card_instances": {},
		"energy": START_ENERGY,
		"turns": 0,
		"extra": false,
		"attacked": false,
		"counter": COUNTER_BUDGET,
		"deployed": false,
		"deployed_this_turn": false,
		"commit": COMMIT_LIMIT,
	}


func _is_creature(key: String) -> bool:
	return int(cards[key].get("hp", 0)) > 0


func _support_keys() -> Array:
	var out: Array = []
	for k in cards:
		if not _is_creature(k) and k not in F_CARDS and k not in LAND_KEYS:
			out.append(k)
	for k in LAND_KEYS:
		if cards.has(k):
			out.append(k)
	out.sort()
	return out


func _roster(deck: Array) -> Array:
	# Обёртка над статическим roster() (вызывается и из проверок как g._roster).
	return roster(cards, deck)


static func roster(db: Dictionary, deck: Array) -> Array:
	# Alpha army cap: roster may include reserves beyond the four battle lanes.
	var team: Array = []
	var starter := ""
	for key in deck:
		if not db.get(key, {}).get("hp", 0):
			continue
		if int(db[key].get("cost", 9)) <= 3 and starter == "":
			starter = key
		if not team.has(key) and team.size() < COMMIT_LIMIT:
			team.append(key)
	if starter != "" and not team.has(starter) and team.size() > 0:
		if team.size() < COMMIT_LIMIT:
			team.append(starter)
		else:
			team[COMMIT_LIMIT - 1] = starter
	return team


func _suit_squad(suit: String) -> Array:
	var deck: Array = []
	for k in cards:
		if String(k).begins_with(suit) and _is_creature(k):
			deck.append(k)
	deck.sort()
	return _roster(deck)


# --------------------------------------------------------------- утилиты

func units(p: int) -> Array:
	var out: Array = []
	for u in sides[p].row:
		if u:
			out.append(u)
	return out


func unit_at(p: int, lane: int) -> Variant:
	if lane < 0 or lane >= FIELD_SLOTS:
		return null
	return sides[p].row[lane]


func power(u: Dictionary) -> int:
	var atk: int = int(u.atk) + int(u.temp) - int(int(u.get("weak", 0)) > 0)
	var strength: int = int(traits[0] if int(u.side) == 0 else enemy_traits[0])
	atk += strength
	if int(u.land) == 0 and u.suit == "C":
		atk += 1
	return maxi(0, atk)


static func magic_for(key: String, c: Dictionary) -> int:
	return 4 if key in ["I05", "S04", "B05", "N03", "I01"] else (3 if int(c.cost) >= 2 else 2)


static func price(u: Dictionary) -> int:
	# Experimental Alpha profile: Slow +1 AP, Haste -1 AP, minimum 1.
	# Shared by UI, validation, and bot planning through this helper.
	return maxi(
		1,
		int(u.get("attack_cost", 0))
		+ int(int(u.get("slow", 0)) > 0)
		- int(int(u.get("haste", 0)) > 0)
	)


func attack_cost(u: Dictionary) -> int:
	# API name used by jck_duel for visible price hints and drag validation.
	return price(u)


func play_cost(p: int, index: int) -> int:
	if p not in range(2) or index < 0 or index >= sides[p].hand.size():
		return 2147483647
	var key: String = String(sides[p].hand[index])
	if _is_creature(key) and not started and not bool(sides[p].deployed):
		return 0
	return int(cards[key].cost)


func cheap(key: String) -> bool:
	return _is_creature(key) and int(cards[key].cost) <= 3


func spell_damage(_key: String, _index: int = -1, _owner: int = -1) -> int:
	return int(SPELL_DAMAGE.get(_key, 0))


func defender_for(u: Dictionary, lane: int = -1) -> Variant:
	var foes := units(1 - int(u.side))
	if lane >= 0:
		return unit_at(1 - int(u.side), lane)
	if foes.is_empty():
		return null
	return foes[0]


func living_count(p: int) -> int:
	var n := units(p).size()
	for k in sides[p].hand:
		if _is_creature(k):
			n += 1
	return n


# --------------------------------------------------------------- ход

func _begin_turn(p: int) -> void:
	# Лимит раундов встречи на карте (journey: round_limit=100) — как в battle.gd:
	# по истечении лимита побеждает соперник.
	if p == 0 and int(round_limit) > 0 and turn >= int(round_limit):
		winner = 1
		_emit("win", {"side": 1, "reason": "round_limit"})
		return
	var side: Dictionary = sides[p]
	if int(side.turns) > 0:
		for draw_index in AlphaRules.TURN_START_DRAW:
			_support_draw(side)
	side.energy = mini(
		MAX_ENERGY,
		START_ENERGY
		+ int(side.turns) * AlphaRules.ACTION_POINT_GROWTH
		+ int(traits[3] if p == 0 else enemy_traits[3])
	)
	side.turns = int(side.turns) + 1
	side.counter = COUNTER_BUDGET
	side.attacked = false
	side.deployed_this_turn = false
	if p == 0:
		turn += 1
	_emit("turn", {"side": p, "energy": side.energy, "turn": turn})
	for u in units(p):
		if u.ice:
			u.tired = true
			u.ice = false
		else:
			u.tired = false
		# Книжные флаги (чат батча): реген/замедление/ускорение + спад длительностей.
		Book.tick(u)
		_aura_regen(u)


func _aura_regen(u: Dictionary) -> void:
	var land = sides[int(u.side)].lands[int(u.lane)]
	if (land == "L02" and u.suit == "S") or (land == "L01" and u.key == "C04"):
		_heal(u, 1)


func _end_turn() -> bool:
	if winner != -1:
		return false
	var a := active
	var side: Dictionary = sides[a]
	# эффекты конца хода: яд, наложенный этой стороной (O02)
	for p in 2:
		for u in units(p).duplicate():
			if int(u.poison) > 0 and u.poison_owner == a:
				_damage(u, 1, "direct")
				u.poison = int(u.poison) - 1
	for u in units(a):
		u.temp = 0
		Book.finish(u)  # спад weak/silence/focus (книжные статусы, чат батча)
	side.extra = false
	_clean()
	active = 1 - a
	_begin_turn(active)
	last_action = "end"
	last_side = a
	last_lane = 0
	last_card = ""
	return true


# --------------------------------------------------------------- урон

func _damage(
	target: Dictionary, amount: int, kind: String = "physical", aimed: bool = false
) -> int:
	if target.shield:
		target.shield = false
		# .get: юнит-тесты (P01/F05) дают синтетический словарь без uid/key.
		_emit(
			"absorb",
			{
				"side": int(target.get("side", -1)),
				"uid": int(target.get("uid", -1)),
				"key": String(target.get("key", "")),
			}
		)
		return 0
	var dealt := amount
	var attacker_side: int = 1 - int(target.side)
	var attack_modifier: int = hero_atk if attacker_side == 0 else enemy_hero_atk
	if attack_modifier != 0:
		dealt = dealt * (100 + attack_modifier) / 100
	if kind == "physical" and not aimed:
		# Книжная меткость (чат батча): игнорирует броню цели.
		dealt = dealt * (100 - int(target.get("def", 0))) / 100
	var defense_modifier: int = hero_def if int(target.side) == 0 else enemy_hero_def
	if defense_modifier != 0:
		dealt = dealt * (100 - defense_modifier) / 100
	# Броня/мудрость (battle.gd _hit): −1 урона, меткость игнорирует.
	var protected_hit: bool = (
		int(target.get("armor", 0)) > 0
		or int(target.get("fortitude", 0)) > 0
		or (kind == "magical" and int(target.get("wisdom", 0)) > 0)
	)
	if protected_hit and not aimed:
		dealt -= 1
	dealt = maxi(0, dealt)
	target.hp = int(target.hp) - dealt
	_emit(
		"damage",
		{
			"side": int(target.get("side", -1)),
			"uid": int(target.get("uid", -1)),
			"key": String(target.get("key", "")),
			"amount": dealt,
			"hp": int(target.hp),
		}
	)
	return dealt


func _heal(target: Dictionary, amount: int) -> int:
	var before: int = int(target.hp)
	target.hp = mini(int(target.cap), int(target.hp) + amount)
	var healed := int(target.hp) - before
	_emit(
		"heal",
		{
			"side": int(target.get("side", -1)),
			"uid": int(target.get("uid", -1)),
			"key": String(target.get("key", "")),
			"amount": healed,
			"hp": int(target.hp),
		}
	)
	return healed


func _clean() -> void:
	for p in 2:
		var side: Dictionary = sides[p]
		for lane in FIELD_SLOTS:
			var u = side.row[lane]
			if u and int(u.hp) <= 0:
				side.row[lane] = null
				side.discard.append(u.key)
				_emit("death", {"side": p, "key": String(u.key), "lane": lane, "uid": int(u.uid)})
				_uid.erase(int(u.uid))
	_check_win()


func _check_win() -> void:
	if not started:
		return
	for p in 2:
		if living_count(p) == 0 and winner == -1:
			winner = 1 - p
			_emit("win", {"side": winner})
			return


# --------------------------------------------------------------- атака

func _valid_targets(att: Dictionary) -> Array:
	var foes := units(1 - int(att.side))
	var taunts: Array = []
	for u in foes:
		if u.key in TAUNT:
			taunts.append(u)
	if not taunts.is_empty() and att.key not in PIERCE_TAUNT:
		return taunts
	return foes


func _strike(att: Dictionary, tgt: Dictionary, safe: bool) -> void:
	var raw := power(att)
	var crit := false
	if att.key in CRIT and not tgt.shield:
		var cr: Array = CRIT[att.key]
		if rng.randf() * 100.0 < float(cr[0]):
			raw *= int(cr[1])
			crit = true
	impact = int(tgt.lane)
	var dealt := _damage(tgt, raw, "physical", int(att.get("aim", 0)) > 0)
	_emit(
		"strike",
		{"att": int(att.uid), "tgt": int(tgt.uid), "dmg": dealt, "crit": crit, "raw": raw}
	)
	if (
		not safe
		and att.key not in NO_COUNTER_OUT
		and int(tgt.hp) > 0
		and not tgt.ice
		and tgt.key in COUNTER_CAPABLE
		and int(sides[int(tgt.side)].counter) > 0
	):
		sides[int(tgt.side)].counter = int(sides[int(tgt.side)].counter) - 1
		var c_raw := 1 if tgt.key == "S01" else power(tgt)
		_damage(att, c_raw, "physical")
	# Книжные контр/отражение/яд (чат батча, battle.gd strike).
	if not safe and att.key != "I02" and int(tgt.hp) > 0 and int(tgt.get("counter", 0)) > 0:
		_damage(att, power(tgt), "physical")
	if not safe and att.key != "I02" and int(tgt.hp) > 0 and int(tgt.get("reflect", 0)) > 0:
		_damage(att, Book.magic(tgt), "magical")
	if int(tgt.hp) > 0:
		if att.key in POISON_ON_HIT or int(att.get("toxic", 0)) > 0:
			tgt.poison = POISON_DURATION
			tgt.poison_owner = int(att.side)
		var land = sides[int(att.side)].lands[int(att.lane)]
		if land == "L04" and att.suit == "I" and rng.randf() * 100.0 < 10.0:
			tgt.ice = true
	if int(att.hp) > 0 and dealt > 0:
		var drain: int = int(VAMP.get(att.key, 0))
		if att.suit == "B" and sides[int(att.side)].lands[int(att.lane)] == "L03":
			drain += 1
		if drain > 0:
			_heal(att, drain)
	_clean()


func _attack(index: int, lane: int) -> bool:
	if winner != -1:
		return false
	var side: Dictionary = sides[active]
	var att = unit_at(active, index)
	var tgt = unit_at(1 - active, lane)
	if att == null or tgt == null:
		return false
	if int(tgt.hp) <= 0:
		return false
	if att.tired or att.key in NO_ATTACK:
		return false
	if tgt not in _valid_targets(att):
		return false
	# Experimental Alpha pricing: Slow +1, Haste -1, floor 1; shared with UI/AI.
	var cost: int = price(att)
	if cost > int(side.energy):
		return false
	side.energy = int(side.energy) - cost
	# Each basic attack consumes the unit's action; bonus strikes resolve internally.
	var first: bool = not side.attacked
	side.attacked = true
	if first and FLUP_ENABLED:
		_flup(att, tgt)  # «Флюп» — включён чатом 19.12 (§14#1)
	_strike(att, tgt, false)
	att.tired = true # Experimental Alpha: one basic attack per creature turn.
	# Each successful basic attack awards the next finite personal-book slot.
	_draw_r01(att)
	_clean()
	return true


func hand_spell_count(side: Dictionary) -> int:
	var count := 0
	for key in side.hand:
		if cards.has(key) and not _is_creature(key):
			count += 1
	return count


func _create_card_instance(side: Dictionary, card: String, kind: String, zone: String) -> String:
	card_serial += 1
	var instance_id := "%s:%d" % [kind.to_lower(), card_serial]
	side.card_instances[instance_id] = {
		"instance_id": instance_id, "definition_id": card,
		"source_creature_id": "", "owner_id": int(side.index),
		"current_cost": int(cards[card].cost), "current_zone": zone,
		"temporary_modifiers": {}
	}
	return instance_id


func _register_hand_card(
	side: Dictionary, hand_index: int, card: String, kind: String,
	source_uid: int = -1, source_key: String = "", source_slot: int = -1,
	source_magic: int = 0, existing_instance_id: String = ""
) -> String:
	var instance_id := existing_instance_id
	if instance_id.is_empty():
		instance_id = _create_card_instance(side, card, kind, "HAND")
	var instance: Dictionary = side.card_instances[instance_id]
	instance.current_zone = "HAND"
	instance.source_creature_id = source_key
	side.origins[hand_index] = {
		"instance_id": instance_id, "source_uid": source_uid, "source_slot": source_slot,
		"source_key": source_key, "key": source_key,
		"magic": source_magic, "uid": source_uid, "kind": kind
	}
	return instance_id


func _add_hand_card(
	side: Dictionary, card: String, kind: String,
	source_uid: int = -1, source_key: String = "", source_slot: int = -1,
	source_magic: int = 0, existing_instance_id: String = ""
) -> int:
	var index: int = side.hand.size()
	side.hand.append(card)
	_register_hand_card(
		side, index, card, kind, source_uid, source_key, source_slot, source_magic,
		existing_instance_id
	)
	return index


func _support_draw(side: Dictionary) -> bool:
	if hand_spell_count(side) >= MAX_HAND_SIZE:
		return false
	if side.support.is_empty() and not side.support_discard.is_empty():
		side.support = side.support_discard.duplicate()
		side.support_discard.clear()
		for instance_id in side.support:
			side.card_instances[instance_id].current_zone = "DECK"
		_shuffle(side.support)
	if side.support.is_empty():
		return false
	var instance_id: String = String(side.support.pop_front())
	var card: String = String(side.card_instances[instance_id].definition_id)
	_add_hand_card(side, card, "SUPPORT", -1, "", -1, 0, instance_id)
	return true


func _draw_r01(u: Dictionary) -> void:
	if not POOLS.has(u.key):
		return
	# Experimental Alpha: each personal book slot is finite. Cards retain a
	# per-instance source and zone so Silence/Block Card can gate the right book.
	var pool: Array = data.cards.get(u.key, {}).get("book", POOLS[u.key])
	var slot: int = int(u.next_card)
	var side: Dictionary = sides[int(u.side)]
	if slot >= pool.size() or hand_spell_count(side) >= MAX_HAND_SIZE:
		return
	var card: String = String(pool[slot])
	_add_hand_card(side, card, "PERSONAL", int(u.uid), String(u.key), slot, Book.magic(u))
	u.next_card = slot + 1


func _source_card_blocked(side: Dictionary, index: int) -> bool:
	if not side.origins.has(index):
		return false
	var source_uid: int = int(side.origins[index].get("source_uid", -1))
	if source_uid < 0:
		return false
	for owner in sides:
		for unit in owner.row:
			if unit and int(unit.uid) == source_uid:
				return int(unit.get("silence", 0)) > 0 or int(unit.get("block_card", 0)) > 0
	return false # already-drawn personal cards remain playable after source death


func _remove_hand_card(side: Dictionary, index: int) -> void:
	if side.origins.has(index):
		var origin: Dictionary = side.origins[index]
		var instance_id: String = String(origin.get("instance_id", ""))
		if side.card_instances.has(instance_id):
			side.card_instances[instance_id].current_zone = "DISCARD"
		if origin.get("kind", "") == "SUPPORT":
			side.support_discard.append(instance_id)
	side.hand.remove_at(index)
	var remaining := {}
	for old_index in side.origins:
		if int(old_index) != index:
			remaining[int(old_index) - int(int(old_index) > index)] = side.origins[old_index]
	side.origins = remaining


func _flup(att: Dictionary, tgt: Dictionary) -> void:
	var k: String = att.key
	_emit("flup", {"side": int(att.side), "key": k, "tgt": int(tgt.uid)})
	# Чат 19.12 (убрать из версии): цели только живые — паритет с jck/engine.py
	# (раньше по мёртвым летели урон/лечение/заморозка — «призраки в промахе»).
	var allies: Array = []
	var foes: Array = []
	for u in units(int(att.side)):
		if int(u.hp) > 0:
			allies.append(u)
	for u in units(1 - int(att.side)):
		if int(u.hp) > 0:
			foes.append(u)
	match k:
		"C01":
			var others: Array = []
			for u in allies:
				if int(u.uid) != int(att.uid):
					others.append(u)
			if others.is_empty():
				others = allies
			var buff: Dictionary = others[0]
			for u in others:
				if power(u) < power(buff):
					buff = u
			_buff_atk(buff, 1)
		"C02":
			# Рывок C02 — не флюп-на-атаку: не устает в ход призыва (RUSH,
			# jck_rules:744; probe в balance_probe). Здесь корректный noop.
			pass
		"C03":
			if int(tgt.hp) > 0 and tgt.shield:
				tgt.shield = false
			if int(tgt.hp) > 0:
				_damage(tgt, int(FLAT_ABILITY["C03"]), "direct")
				_clean()
		"C06":
			for u in allies:
				if u.suit == "C":
					_buff_atk(u, 2)  # текст: «+2 ATK всем кукурузным»
		"B02", "N02":
			_draw_r01(att)
		"N01":
			sides[int(att.side)].energy = mini(MAX_ENERGY, int(sides[int(att.side)].energy) + 1)
			_draw_r01(att)  # чат 19.12: прокрут колоды (N-архетип)
		"B05":
			if int(tgt.hp) > 0:
				tgt.poison = POISON_DURATION
				tgt.poison_owner = int(att.side)
		"I01":
			if int(tgt.hp) > 0:
				tgt.ice = true
		"I05":
			for u in foes:
				u.ice = true
		"N03":
			for u in foes:
				_damage(u, int(FLAT_ABILITY["N03"]), "direct")
			_clean()
		"S01":
			_heal(att, 2)
		"S04":
			var s4others: Array = []
			for u in allies:
				if int(u.uid) != int(att.uid):
					s4others.append(u)
			if s4others.is_empty():
				s4others = allies
			var s4heal: Dictionary = s4others[0]
			for u in s4others:
				if int(u.hp) - int(u.cap) < int(s4heal.hp) - int(s4heal.cap):
					s4heal = u
			_heal(s4heal, 4)  # чат 19.12: лечение4 (S-архетип)
		"S05":
			for u in allies:
				_buff_atk(u, 1)
				_heal(u, 1)  # чат 19.12 (раунд3): лечение1 — баланс зеркала S–S
		_:
			pass


func _buff_atk(u: Dictionary, n: int) -> void:
	u.atk = mini(int(u.get("base_atk", u.atk)) + 4, int(u.atk) + n)


# --------------------------------------------------------------- карты

func _advance_meter(side: Dictionary, key: String) -> void:
	if not FLOP_ENABLED:
		return                      # флоп-метр отключён из билда (чат 17.12)
	if key in F_CARDS:
		return
	side.meter = int(side.meter) + 1
	if int(side.meter) >= METER_FLOP and hand_spell_count(side) < MAX_HAND_SIZE:
		side.meter = 0
		var reward: String = side.flop.pop_front()
		_add_hand_card(side, reward, "FLOP")
		side.flop.append(reward)


func _play(index: int, lane: int) -> bool:
	if winner != -1:
		return false
	var side: Dictionary = sides[active]
	if index < 0 or index >= side.hand.size():
		return false
	var key: String = side.hand[index]
	if _source_card_blocked(side, index):
		return false
	var cost: int = play_cost(active, index)
	if cost > int(side.energy):
		return false
	if _is_creature(key):
		# K37: активные + сброшенные < лимита отряда (вместимость7, чат 17.12)
		if units(active).size() + side.discard.size() >= int(side.commit):
			return false
		if lane < 0 or lane >= FIELD_SLOTS or side.row[lane] != null:
			return false
	elif key in LAND_KEYS:
		if lane < 0 or lane >= FIELD_SLOTS:
			return false
	else:
		if not _validate_spell(key, lane):
			return false
	# --- мутации только после полной проверки (O05)
	side.energy = int(side.energy) - cost
	_remove_hand_card(side, index)
	if _is_creature(key):
		_spawn(active, key, lane)
		side.deployed = true
		side.deployed_this_turn = true
		if not started and sides[0].deployed and sides[1].deployed:
			started = true
	elif key in LAND_KEYS:
		side.lands[lane] = key
		_sync_lands()
	else:
		_apply_spell(key, lane)
	_advance_meter(side, key)
	_clean()
	var kind := "spell"
	if _is_creature(key):
		kind = "creature"
	elif key in LAND_KEYS:
		kind = "land"
	_emit("play", {"side": active, "key": key, "lane": lane, "kind": kind, "energy": int(side.energy)})
	last_action = "play"
	last_card = key
	last_side = active
	last_lane = lane
	return true


func _sync_lands() -> void:
	for p in 2:
		for lane in FIELD_SLOTS:
			var u = sides[p].row[lane]
			if u:
				var land = sides[p].lands[lane]
				u.land = LAND_KEYS.find(land) if land else -1


func _spawn(p: int, key: String, lane: int) -> void:
	var c: Dictionary = cards[key]
	serial += 1
	var u := {
		"side": p,
		"lane": lane,
		"key": key,
		"uid": serial,
		"name": c.get("name", key),
		"suit": String(key)[0],
		"atk": int(c.atk),
		"base_atk": int(c.atk),
		"attack_cost": int(c.cost),
		"magic": magic_for(key, c) + int(traits[2] if p == 0 else enemy_traits[2]),
		"temp": 0,
		"hp": int(c.hp) + 2 * int(traits[1] if p == 0 else enemy_traits[1]),
		"cap": int(c.hp) + 2 * int(traits[1] if p == 0 else enemy_traits[1]),
		"def": int(c.get("def", 0)),
		"tired": key not in RUSH,
		"shield": key in SHIELD_SPAWN,
		"poison": 0,
		"poison_owner": null,
		"ice": false,
		# Книжные статусы (чат батча): спадают через Book.tick/Book.finish.
		"haste": 0,
		"slow": 0,
		"regen": 0,
		"armor": 0,
		"aim": 0,
		"counter": 0,
		"toxic": 0,
		"reflect": 0,
		"wisdom": 0,
		"fortitude": 0,
		"armor_immunity": 0,
		"block_card": 0,
		"weak": 0,
		"silence": 0,
		"focus": 0,
		"next_card": 0,
		"growth": 0,
		"land": -1,
		"bonus": 0,
	}
	sides[p].row[lane] = u
	_uid[serial] = u
	_emit("summon", {"side": p, "key": key, "lane": lane, "uid": serial})
	_sync_lands()
	_aura_regen(u)


func _validate_spell(key: String, lane: int) -> bool:
	if key not in BASE_SPELLS and key not in Book.SPELLS:
		return false
	var mine = unit_at(active, lane)
	var foe = unit_at(1 - active, lane)
	var need_enemy := key in ["SP01", "SP04", "SP05", "SP07", "F01"]
	var need_ally := key in ["SP02", "SP03", "SP06", "SP08", "SP11"]
	if need_enemy:
		return foe != null and int(foe.hp) > 0 and (key != "SP03" or foe.suit == "C")
	if need_ally:
		return mine != null and int(mine.hp) > 0 and (key != "SP03" or mine.suit == "C")
	if key == "SP09":
		if int(sides[active].extra) != 0:
			return false
		for u in units(active):
			if u.suit == "C":
				return true
		return false
	if key in ["SP10", "F04", "SP12"]:
		return not units(1 - active).is_empty()
	if key in ["F03", "F05"]:
		return not units(active).is_empty()
	if key == "F02":
		for u in units(active):
			if u.suit == "C":
				return true
		return false
	if key == "F06":
		if bool(sides[active].extra):
			return false
		return not units(active).is_empty()
	# Книжные заклинания (личная книга, чат батча: применяются при сыгровке).
	if key in BOOK_HOSTILE:
		return foe != null and int(foe.hp) > 0
	if key in Book.SPELLS:
		if key == "Wizard Rawk":
			return int(turn) != 1  # «кроме первого хода» (battle.gd cast)
		return mine != null and int(mine.hp) > 0
	return true


func _apply_spell(key: String, lane: int) -> void:
	var side: Dictionary = sides[active]
	var mine = unit_at(active, lane)
	var foe = unit_at(1 - active, lane)
	match key:
		"SP01", "F01":
			_damage(foe, int(SPELL_DAMAGE[key]), "direct")
		"SP05":
			_damage(foe, int(SPELL_DAMAGE[key]), "direct")
			if int(foe.hp) > 0:
				foe.poison = POISON_DURATION
				foe.poison_owner = active
		"SP07":
			_damage(foe, int(SPELL_DAMAGE[key]), "direct")
			var wounded: Array = []
			for u in units(active):
				if int(u.hp) < int(u.cap):
					wounded.append(u)
			if not wounded.is_empty():
				var best: Dictionary = wounded[0]
				for u in wounded:
					if int(u.hp) - int(u.cap) < int(best.hp) - int(best.cap):
						best = u
				_heal(best, int(SPELL_HEAL["SP07"]))
		"SP12":
			var foes := units(1 - active)
			_damage(foes[rng.randi_range(0, foes.size() - 1)], int(SPELL_DAMAGE["SP12"]), "direct")
		"SP02":
			_heal(mine, int(SPELL_HEAL["SP02"]))
		"SP11":
			_heal(mine, int(SPELL_HEAL["SP11"]))
		"SP04":
			foe.ice = true
		"SP06":
			mine.shield = true
		"SP08":
			side.row[lane] = null
			_uid.erase(int(mine.uid))
			side.hand.append(mine.key)
			_sync_lands()
		"SP03":
			var cap: int = int(mine.base_atk) + (2 if int(mine.attack_cost) == 1 else 4)
			mine.atk = mini(cap, int(mine.atk) + 2)
		"SP09":
			side.extra = true
			for u in units(active):
				if int(u.hp) > 0 and winner == -1 and u.suit == "C":
					var t = _auto_target(u)
					if t:
						_strike(u, t, false)
		"F06":
			side.extra = true
			for u in units(active):
				if int(u.hp) > 0 and winner == -1:
					var t = _auto_target(u)
					if t:
						_strike(u, t, true)
		"F02":
			for u in units(active):
				if u.suit == "C":
					u.temp = int(u.temp) + 3
		"F03":
			for u in units(active):
				_heal(u, int(SPELL_HEAL["F03"]))
		"F05":
			for u in units(active):
				u.shield = true
		"SP10":
			for u in units(1 - active):
				_damage(u, int(SPELL_DAMAGE["SP10"]), "direct")
				if int(u.hp) > 0:
					u.ice = true
		"F04":
			for u in units(1 - active):
				_damage(u, int(SPELL_DAMAGE["F04"]), "direct")
		# --- Книжные заклинания (личная книга; чат батча: статусы карт
		# срабатывают при сыгровке — семантика Card Wars Kingdom Revised,
		# в референсе эффекты существ/карт активируются OnDeploy).
		# Experimental Alpha interpretations for the seven previously BLOCKED
		# Corn Lab cards; catalog wording remains the reference authority.
		"Field Dressing":
			_heal(mine, ceili(int(mine.cap) * 0.25))
			mine.poison = 0
			mine.block_card = 0
		"Yolked Potion":
			mine.fortitude = maxi(int(mine.get("fortitude", 0)), 2)
			mine.haste = maxi(int(mine.get("haste", 0)), 2)
			mine.tired = false
		"Camp Kernel":
			for u in units(active):
				u.fortitude = maxi(int(u.get("fortitude", 0)), 2)
				u.aim = maxi(int(u.get("aim", 0)), 1)
		"Royal Revelry":
			var had_shield: bool = bool(mine.shield)
			mine.armor = maxi(int(mine.get("armor", 0)), 2)
			mine.haste = maxi(int(mine.get("haste", 0)), 2)
			mine.tired = false
			if had_shield:
				mine.armor_immunity = maxi(int(mine.get("armor_immunity", 0)), 2)
		"Husker Garrison":
			mine.armor_immunity = maxi(int(mine.get("armor_immunity", 0)), 2)
		"Corn Parthanon":
			for u in units(active):
				u.temp = int(u.temp) + ceili(int(u.atk) * 0.75)
		"Commendation":
			mine.fortitude = maxi(int(mine.get("fortitude", 0)), 2)
			if bool(side.deployed_this_turn):
				mine.haste = maxi(int(mine.get("haste", 0)), 2)
				mine.tired = false
		"Ghost of Maize":
			foe.shield = false
			if int(foe.get("armor_immunity", 0)) <= 0:
				foe.armor = 0
			foe.aim = 0
			foe.counter = 0
		"Magic Ring":
			foe.shield = false
			foe.weak = 2
		"Illusory Anchor":
			foe.slow = 2
			foe.weak = 2
			foe.silence = 2
		"Cripple Seeds":
			foe.slow = 2
			_release_land(1 - active, lane)
		"Hoe of Ro":
			foe.hp = int(foe.hp) - ceili(int(foe.cap) * 0.1)
			foe.armor = 3
			_release_land(1 - active, lane)
		"Cornlands":
			side.lands[lane] = "L01"
			_sync_lands()
		"Primal Rage":
			mine.aim = maxi(int(mine.get("aim", 0)), 1)
			_book_buff(mine, 250)
		"Cornish Rage":
			mine.counter = 1
		"Toxic Toughness":
			mine.toxic = 1
			_book_buff(mine, 150)
		"Frenzy Ring":
			mine.tired = false
			mine.haste = maxi(int(mine.get("haste", 0)), 3)
		"Brazenness":
			mine.tired = false
			mine.haste = maxi(int(mine.get("haste", 0)), 2)
			_book_buff(mine, 100)
			mine.hp = int(mine.hp) - ceili(int(mine.cap) * 0.25)
		"Lucky Penny":
			_book_buff(mine, 100)
			_draw_r01(mine)
		"Lost Kung Fu Manual":
			_book_buff(mine, 100)
		"Underdogs":
			_book_buff(mine, 50 * units(1 - active).size())
		"Genie's Wish":
			_book_buff(mine, 50)
			mine.counter = 1
		"BFFs":
			_book_buff(mine, 150 if bool(side.deployed_this_turn) else 50)
		"Maize Arrow":
			mine.aim = maxi(int(mine.get("aim", 0)), 1)
		"Legion of Pops":
			_book_buff(mine, 50 * units(active).size())
		"Ring of Damage":
			mine.aim = maxi(int(mine.get("aim", 0)), 2)
			mine.armor = maxi(int(mine.get("armor", 0)), 2)
			mine.hp = int(mine.hp) - ceili(int(mine.cap) * 0.1)
		"Gang Up":
			mine.aim = maxi(int(mine.get("aim", 0)), 1)
			if bool(side.deployed_this_turn):
				for u in units(active):
					u.temp = int(u.temp) + int(u.atk)
		"Homefield Advantage":
			for u in units(active):
				u.aim = maxi(int(u.get("aim", 0)), 2)
				u.haste = maxi(int(u.get("haste", 0)), 2)
				u.tired = false
		"Wizard Rawk":
			side.energy = mini(MAX_ENERGY, int(side.energy) + units(active).size())
		"Abraca Amadeus":
			_book_hit(mine)
		"Cave of Solitude":
			mine.armor = maxi(int(mine.get("armor", 0)), 2)
			mine.focus = 2
		"Glowing Green Shot":
			mine.armor = maxi(int(mine.get("armor", 0)), 2)
			_book_hit(mine)
		"Crystal Skin":
			mine.shield = true
		"Portal To Nowhere":
			mine.reflect = 1
			if mine.shield:
				_draw_r01(mine)
		"Blue Comet":
			_book_hit(mine)
			_book_hit(mine)
		"Elf Blood":
			mine.shield = true
			_book_hit(mine)
		"Arcane Shield":
			mine.shield = true
			_release_land(active, lane)
		"Blood Transfusion":
			_draw_r01(mine)
			_draw_r01(mine)
			if int(mine.hp) * 5 < int(mine.cap) * 2:
				mine.shield = true
		"Infant Scholar":
			mine.wisdom = 2
		"Ghost Thief":
			_draw_r01(mine)
			mine.regen = 4
		"School House":
			mine.armor = maxi(int(mine.get("armor", 0)), 5)
			side.energy = int(side.energy) + 1
			_draw_r01(mine)
		"Elven Bullying":
			var n_hits: int = 2 if units(1 - active).size() == 1 else 1
			for hit_i in n_hits:
				_book_hit(mine)
		"Blue Eye Ring":
			_draw_r01(mine)
			_book_hit(mine)
		_:
			pass


func _book_buff(u: Dictionary, percent: int) -> void:
	# battle.gd cast: x.temp += ceil(atk * percent / 100).
	u.temp = int(u.temp) + ceili(int(u.atk) * percent / 100.0)


func _book_hit(u: Dictionary) -> void:
	# Магический удар книжного заклинания (battle.gd hits → defender_for).
	var t = _auto_target(u)
	if t:
		_damage(t, Book.magic(u), "magical")


func _release_land(p: int, lane: int) -> void:
	# battle.gd _release_land: снять землю с линии (Cripple Seeds/Hoe of Ro/Arcane Shield).
	sides[p].lands[lane] = null
	_sync_lands()


func _auto_target(att: Dictionary) -> Variant:
	var targets := _valid_targets(att)
	if targets.is_empty():
		return null
	var atk_pow := power(att)
	var best: Dictionary = targets[0]
	var best_score := 999999
	for t in targets:
		var killable := 0 if (not t.shield and atk_pow >= int(t.hp)) else 1
		var score: int = killable * 10000 + int(t.hp) * 10 - power(t)
		if score < best_score:
			best_score = score
			best = t
	return best


# --------------------------------------------------------------- акты UI

func act(kind: String, index: int = 0, lane: int = 0) -> bool:
	var p := active
	var ok := false
	match kind:
		"play":
			ok = _play(index, lane)
		"end":
			ok = _end_turn()
		"attack", "drag":
			ok = _attack(index, lane)
		"flip":
			ok = false  # T03: отдельного действия «способность» нет
		_:
			ok = false
	if ok:
		last_action = kind
		last_side = p
		if kind in ["attack", "drag"]:
			last_lane = index
			var u = unit_at(p, index)
			last_card = String(u.key) if u else ""
		elif kind == "end":
			last_lane = 0
			last_card = ""
	return ok


func bot() -> void:
	"""Один шаг ИИ (как battle.gd): вызывается таймером UI между действиями."""
	var a: Dictionary = sides[active]
	var allies := units(active)
	if allies.size() < 2:
		var best := -1
		var value := -1.0
		for i in a.hand.size():
			var c: Dictionary = cards[a.hand[i]]
			var deploy_cost: int = play_cost(active, i)
			if _is_creature(a.hand[i]) and deploy_cost <= int(a.energy):
				var score: float = (
					float(c.atk)
					+ float(c.hp) / 6.0
					- float(deploy_cost) * 0.5
				+ rng.randf_range(0.0, 2.5)
			)
				if score > value:
					best = i
					value = score
		if best >= 0 and act("play", best, _first_free_slot()):
			return
	if not (active == 1 and chapter == 0 and turn == 1):
		var foes := units(1 - active)
		if not foes.is_empty():
			foes.sort_custom(func(l, r): return int(l.hp) + int(int(l.shield)) * 4 < int(r.hp) + int(int(r.shield)) * 4)
			allies.sort_custom(func(l, r): return power(l) * price(r) > power(r) * price(l))
			for u in allies:
				var target = _auto_target(u)
				if (
					target != null and not target.shield
					and power(u) >= int(target.hp)
					and act("attack", int(u.lane), int(target.lane))
				):
					return
			if _tactic(a, allies, foes):
				return
			for u in allies:
				var target = _auto_target(u)
				if target != null and act("attack", int(u.lane), int(target.lane)):
					return
	var order := range(a.hand.size())
	order.sort_custom(func(i, j): return int(cards[a.hand[i]].cost) > int(cards[a.hand[j]].cost))
	for i in order:
		var key: String = a.hand[i]
		if (
			(_is_creature(key) and allies.size() >= 3)
			or key == "SP08"
			or play_cost(active, i) > int(a.energy)
		):
			continue
		var lanes := [0, 1, 2, 3]
		lanes.sort_custom(func(x, y): return _priority(key, x) < _priority(key, y))
		if key in LAND_KEYS:
			var suit := String("CSBI"[LAND_KEYS.find(key)])
			for slot in FIELD_SLOTS:
				if a.row[slot] and a.row[slot].suit == suit and a.lands[slot] == null:
					if act("play", i, slot):
						return
			continue
		for j in lanes:
			if act("play", i, j):
				return
	act("end")


func _first_free_slot() -> int:
	for lane in FIELD_SLOTS:
		if sides[active].row[lane] == null:
			return lane
	return -1


func _priority(key: String, j: int) -> int:
	var target = unit_at(1 - active, j)
	if active == 0 or chapter < 2:
		return int(target == null)
	var card: Dictionary = cards[key]
	if _is_creature(key):
		if target == null:
			return 0
		if (rush or key in ["I04", "S03"]) and int(target.hp) <= int(card.atk) and not target.shield:
			return -2
		return 1 if power(target) >= int(card.hp) else -1
	if key in ["SP02", "SP06", "SP03", "SP11"]:
		var ally = unit_at(active, j)
		if ally == null:
			return 1
		return int(ally.hp) - int(ally.cap) if key == "SP02" else -int(ally.atk)
	return -int(target.atk) if target else 0


func _tactic(a: Dictionary, allies: Array, foes: Array) -> bool:
	if allies.is_empty() or foes.is_empty():
		return false
	var foe: Dictionary = foes[0]
	var ready: Dictionary = allies[0]
	var wounded: Dictionary = allies[0]
	for u in allies:
		if int(u.cap) - int(u.hp) > int(wounded.cap) - int(wounded.hp):
			wounded = u
		if not u.tired and (ready.tired or power(u) > power(ready)):
			ready = u
	var best := 0
	var choice := [0, 0]
	for i in a.hand.size():
		var k: String = a.hand[i]
		var cost: int = int(cards[k].cost)
		if cost > int(a.energy) or _is_creature(k):
			continue
		var lane: int = int(foe.lane)
		var score := 0
		match k:
			"SP01", "SP05", "SP07", "F01":
				if not foe.shield:
					var damage: int = int(SPELL_DAMAGE.get(k, 0))
					score = 100 if damage >= int(foe.hp) else 42 + damage - cost
			"SP04":
				for enemy in foes:
					if not enemy.ice and power(enemy) >= 3:
						score = 52
						lane = int(enemy.lane)
						break
			"SP10", "F04":
				score = 70 if foes.size() > 1 else 34
			"SP06", "F05":
				if not wounded.shield:
					score = 62 if int(wounded.hp) * 2 <= int(wounded.cap) else 36
					lane = int(wounded.lane)
			"SP02", "F03":
				if int(wounded.cap) - int(wounded.hp) >= 3:
					score = 60
					lane = int(wounded.lane)
			"SP03", "L01", "F02":
				if (
					ready.suit == "C"
					and not ready.tired
					and int(a.energy) >= cost + price(ready)
					and (k != "L01" or int(ready.land) != 0)
					and int(ready.atk) < int(cards[ready.key].atk) + (2 if int(ready.attack_cost) == 1 else 4)
				):
					score = 64
					lane = int(ready.lane)
			"F06", "SP09":
				if not bool(a.extra) and (k == "F06" or _any_corn(allies)):
					score = 72
			"SP11":
				if int(wounded.growth) < 6:
					score = 32
					lane = int(wounded.lane)
			"SP12":
				score = 30
		if score == 0 and k in Book.SPELLS:
			var use_book_card := true
			if k in BOOK_HOSTILE:
				lane = int(foe.lane)
			elif k == "Wizard Rawk":
				lane = int(ready.lane)
				use_book_card = int(turn) != 1 and int(a.energy) < MAX_ENERGY
			else:
				lane = int(ready.lane)
			if use_book_card:
				score = 38
		if score > best:
			best = score
			choice = [i, lane]
	return best > 0 and act("play", choice[0], choice[1])


func _any_corn(allies: Array) -> bool:
	for u in allies:
		if u.suit == "C":
			return true
	return false


func frame() -> Dictionary:
	var views: Array = []
	for side in sides:
		for u in side.row:
			if u:
				var view: Dictionary = u.duplicate()
				view["atk"] = power(u)
				view["magic"] = magic_for(String(u.key), cards[u.key])
				views.append(view)
	return {
		"side": last_side,
		"action": last_action,
		"lane": last_lane,
		"impact": impact if last_action in ["drag", "attack"] and impact >= 0 else last_lane,
		"turn": turn,
		"meter": [int(sides[0].meter), int(sides[1].meter)],
		"units": views,
	}
