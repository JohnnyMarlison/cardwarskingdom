# gdlint: disable=max-returns,max-file-lines
extends RefCounted
const Audit = preload("res://effect_audit.gd")
const Rules = preload("res://battle.gd")
const Save = preload("res://campaign.gd")


func matches(db: Dictionary, n: int, start_seed := 0, deck: Array = [], caption := "") -> bool:
	var viable := true
	for level in range(7 if start_seed else 0, 8):
		var rounds := 0
		var totals := []
		for h in 3:
			var wins := 0
			for seed_value in n:
				var g := Rules.new(db, seed_value + start_seed, level, h, deck)
				g._shuffle_deck(g.sides[0].hand)
				for i in g.sides[0].hand.size():
					if g.act("play", i, 0):
						break
				for step in 800:
					if g.winner != -1:
						break
					g.bot()
				if g.winner == -1:
					push_error(
						(
							"Unresolved level %s hero %s seed %s turn %s"
							% [level, h, seed_value, g.turn]
						)
					)
					return false
				rounds += g.turn
				wins += int(g.winner == 0)
			totals.append(wins)
		print(
			"BALANCE ",
			caption,
			" ",
			level + 1,
			" rounds ",
			snappedf(float(rounds) / (3 * n), 0.01),
			" wins ",
			totals,
			" n ",
			n
		)
		if deck.is_empty() and n >= 50 and totals.min() == 0:
			viable = false
	return viable


func cards(db: Dictionary) -> bool:
	for key in db.cards:
		var g := Rules.new(db, 55, 7)
		var a: Dictionary = g.sides[0]
		a.hand = ["C02"]
		if not g.act("play", 0, 0):
			return false
		a.hand = [key]
		a.energy = 10
		g.sides[1].row[0] = g.sides[1].row[2]
		g.sides[1].row[2] = null
		if not g.act("play", 0, 1 if db.cards[key].hp else 0):
			push_error("Unhandled card " + key)
			return false
		if db.cards[key].hp and a.row[1].attack_cost != db.cards[key].cost:
			return false
		if a.energy != 10 - db.cards[key].cost:
			return false
	return true


func profile(db: Dictionary) -> bool:
	var path := "user://check-profile.json"
	var model := Save.new(db, path)
	for h in 3:
		model.start(h)
		if not model.valid_deck(model.p.deck, model.p.owned):
			return false
		for i in 8:
			if model.finish(i, true, 20).is_empty():
				return false
			model = Save.new(db, path)
			if model.p.stage != i + 1 or model.p.hero != h:
				return false
		var initial: int = model.p.owned.get("C04", 0)
		var gold: int = model.p.gold
		model.pack()
		if model.p.gold != gold - 250:
			return false
		var count: int = model.p.owned.S02
		model.craft(1)
		if model.p.owned.S02 != count + 1:
			return false

		model.trade("C04", "gold")

		model.trade("C04", "gold")
		model.trade("C04", "salvage")
		if model.p.owned.C04 != initial + 1 and model.p.owned.C04 != initial + 2 or model.dirty:
			return false
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	return true


func walkthrough(db: Dictionary) -> bool:
	# Drive the real model from a new profile, without granting wins or editing stage.
	var file := "user://check-walk.json"
	for h in 3:
		var save := Save.new(db, file)
		save.start(h)
		for level in 8:
			for trial in 100:
				var g := Rules.new(db, trial, save.p.stage, h, save.p.deck)
				g._shuffle_deck(g.sides[0].hand)
				for i in g.sides[0].hand.size():
					if g.act("play", i, 0):
						break
				for step in 800:
					if g.winner != -1:
						break
					g.bot()
				if g.winner == -1:
					push_error("Stall %d %d %d turn %d" % [level, h, trial, g.turn])
					return false
				save.finish(level, g.winner == 0, g.turn)
				if save.dirty:
					return false
				save = Save.new(db, file)
				if save.p.stage == level + 1:
					break
			if save.p.stage != level + 1 or save.p.wins != level + 1:
				push_error("Stage locked %d hero %d" % [level, h])
				return false
		var backup := Save.new(db, file)
		if not backup.load_copy(file + ".bak") or backup.p.stage != 7:
			return false
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(file + suffix)
	print("CAMPAIGN_OK 3 x 8")
	return true


func extended(db: Dictionary) -> bool:
	if not matches(db, 300, 100, [], "CONTROL"):
		return false
	for id in db.samples:
		var deck: Array = db.samples[id]
		if not matches(db, 100, 100, deck, id):
			return false
	return true


func lands(db: Dictionary) -> bool:
	var g := Rules.new(db, 137)
	for side in g.sides:
		if side.roster.size() > 5 or not side.roster.any(g.cheap):
			return false
		for k in side.support:
			if db.cards[k].hp:
				return false
	var a: Dictionary = g.sides[0]
	g.turn = 3
	a.energy = 5
	g._spawn(0, "C02", 1)
	g._spawn(1, "C02", 1)
	var u: Dictionary = a.row[1]
	a.hand = ["L01", "L02"]
	if u.land != -1 or g.act("play", 0, 0) or a.energy != 5:
		return false
	if not g.act("play", 0, 1) or g.power(u) != u.atk + 1 or g.sides[1].row[1].land != -1:
		return false
	if not g.act("play", 0, 1) or g.power(u) != u.atk or a.used != ["L01"]:
		return false
	u.hp = 0
	g._clean()
	return a.used == ["L01", "L02"] and a.discard == ["C02"]


func targeting(db: Dictionary) -> bool:
	var g := Rules.new(db, 42)
	var a: Dictionary = g.sides[0]
	g._spawn(0, "C02", 0)
	g._spawn(0, "S04", 1)
	g._spawn(1, "C05", 0)
	g._spawn(1, "S01", 3)
	g._begin()
	if a.energy != 4 or g.act("attack", 0, 2):
		return false
	if not g.act("attack", 0, 3) or g.impact != 3 or g.last_lane != 0:
		return false
	if a.energy != 2 or a.row[1].tired:
		return false
	g.act("end")
	if g.sides[1].energy != 4:
		return false
	g.act("end")
	if a.energy != 5:
		return false
	g._spawn(1, "C06", 2)
	var victim: Dictionary = g.sides[1].row[2]
	var before: int = victim.hp
	a.hand = ["SP01"]
	if not g.act("play", 0, 2) or victim.hp != before - 4 or a.energy != 3:
		return false
	g.turn = 15
	g._begin()
	return a.energy == 10


func cycles(db: Dictionary) -> bool:
	for side in 2:
		if not Audit.new().carriers(db, side):
			return false
	for k in db.cards:
		if not db.cards[k].hp:
			continue
		if not Rules.POOLS.has(k) or Rules.POOLS[k].size() != 5:
			return false
		for id in Rules.POOLS[k]:
			if not db.cards.has(id) or db.cards[id].hp:
				return false
	var g := Rules.new(db, 42)
	var a: Dictionary = g.sides[0]
	g.turn = 8
	a.energy = 10
	a.hand = []
	g._spawn(0, "S03", 0)
	g._spawn(0, "B05", 1)
	for i in [1, 2]:
		g._spawn(1, "C06", i)
		g.sides[1].row[i].hp = 50
	for i in 6:
		if not g.act("attack" if i % 2 else "drag", 0, 1 if i < 3 else 2):
			return false
		if a.hand[i] != Rules.POOLS.S03[i % 5] or a.row[0].tired:
			return false
	if g.spell_damage("SP01", 0) != 2 or not g.act("play", 0, 2):
		return false
	if a.energy != 2 or a.origins[4].key != "S03":
		return false
	if g.act("attack", 0, 0) or a.hand.size() != 5 or a.energy != 2:
		return false
	return (
		g.act("attack", 0, 1)
		and g.act("attack", 0, 1)
		and a.energy == 0
		and not g.act("attack", 0, 1)
	)


func elimination(db: Dictionary) -> bool:
	for h in 3:
		var g := Rules.new(db, 55, 0, h)
		var a: Dictionary = g.sides[0]
		g._spawn(0, "C02", 0)
		g._spawn(1, "C01", 3)
		g._begin()
		if a.has("hp") or g.act("attack", 0, 0) or a.energy != 4:
			return false
		for id in Rules.SPECIALS[h]:
			a.hand = ["SP02", "SP02", "SP06", "SP02", "SP11"]
			a.energy = 10
			for i in 5:
				if a.meter != i or not g.act("play", 0, 0):
					return false
			if a.hand != [id] or a.meter != 0:
				return false

			g._clean()
			if g.winner != -1:
				return false
		a.hand = ["F05"]
		a.energy = 2
		if not g.act("play", 0, 0) or a.meter != 0:
			return false
		g.sides[1].row[3].hp = 1
		if not g.act("attack", 0, 3) or g.winner != 0 or g.act("end"):
			return false
	for key in ["SP01", "F04"]:
		var duel := Rules.new(db, 1)
		duel._spawn(0, "C01", 0)
		duel._spawn(1, "C01", 0)
		duel._begin()
		duel.sides[1].row[0].hp = 1
		duel.sides[0].hand = [key, "C01"]
		if not duel.act("play", 0, 0) or duel.winner != 0:
			return false
	var poison := Rules.new(db, 1)
	poison._spawn(0, "C01", 0)
	poison._spawn(1, "C01", 0)
	poison.sides[0].row[0].hp = 1
	poison.sides[0].row[0].poison = 1
	poison._begin()
	return poison.winner == 1


func budget(db: Dictionary) -> bool:
	for level in 8:
		var g := Rules.new(db, 42, level)
		if not g.act("play", g.sides[0].hand.find("C02"), 0):
			return false
		for step in 18:
			var side: Dictionary = g.sides[g.active]
			var paid: int = g.units(g.active)[0].attack_cost if step < 2 else 0
			if side.energy != mini(10, 4 + floori(step / 2.0)) - paid:
				return false
			var count: int = g.units(g.active).size() + side.discard.size()
			for k in side.hand:
				count += int(db.cards[k].hp > 0)
			if count != side.roster.size() or count > 5:
				return false
			if not g.act("end"):
				return false
	var ai := Rules.new(db, 4, 2)
	ai._spawn(0, "C02", 0)
	ai._spawn(1, "C02", 0)
	ai.turn = 3
	ai.active = 1
	ai._begin()
	ai.sides[1].hand = []
	ai.bot()
	if ai.last_action != "attack" or ai.sides[1].hand != ["SP03"]:
		return false
	ai.bot()
	return ai.last_action == "play" and ai.last_card == "SP03" and ai.sides[1].meter == 1


func roads(db: Dictionary) -> bool:
	# Флак-контроль: весь прогон детерминирован (диагностика стадий).
	seed(42)
	var trip := preload("res://journey.gd").new()
	trip.file = ""
	trip.start(0)
	trip.state.skills = []  # checks: без стартовых навыков
	trip.state.pos = trip.MID
	trip.state.wood = 10
	trip.build(0, true)
	trip.build(0)
	if trip.income(0) != 250 or trip.state.levels[0] != 0:
		print("DIAG roads FAIL stage=1")
		return false
	trip.rest()
	trip.build(0, true)
	if trip.district(0) != 1 or trip.state.gold != 10000:
		print("DIAG roads FAIL stage=2")
		return false
	trip.build(0)
	trip.hire(2, 0)
	trip.hire(2, 0)
	if trip.state.gold != 9650 or trip.state.garrison[0] != [trip.ARMY[0][2]]:
		print("DIAG roads FAIL stage=3")
		return false
	trip.state.pos = trip.BASE[0]
	trip.station(trip.ARMY[0][2])
	if trip.state.army.size() != 3:
		print("DIAG roads FAIL stage=4")
		return false
	for q in 4:
		trip.start(q, (q + 1) % 3, 7)
		trip.state.skills = []  # checks: без стартовых навыков
		trip.state.moves = 800  # без endur-бонуса старта для ассерта ходов
		var s := trip.state
		if s.seen.size() != 37 or trip.GATE[q] in s.seen:
			print("DIAG roads FAIL stage=5")
			return false
		var recruit: String = s.army[0]
		trip.station(recruit)
		if recruit in s.army or recruit not in s.garrison[q]:
			print("DIAG roads FAIL stage=6")
			return false
		trip.station(recruit)
		if s.army.size() != 2 or not s.garrison[q].is_empty():
			print("DIAG roads FAIL stage=7")
			return false
		if not valid_cross(trip):
			print("DIAG roads FAIL stage=8")
			return false
		# Чат батча: соперник случайный из пула фракций (не родная земля).
		var bot_bad: bool = s.bot not in trip.BASE or s.bot == trip.BASE[q]
		if bot_bad or trip.GATE[q] not in trip.route(s.pos, trip.MID):
			print("DIAG roads FAIL stage=9")
			return false
		if s.hero != (q + 1) % 3 or s.traits[s.start_relic] != 1:
			print("DIAG roads FAIL stage=10")
			return false
		s.pos = trip.MID
		trip.build((q + 2) % 4)
		if s.gold != 10000:
			print("DIAG roads FAIL stage=11")
			return false
		trip.build(q)
		trip.build(q)
		if s.pos != trip.MID or s.gold != 9800 or s.moves != 800:
			print("DIAG roads FAIL stage=12")
			return false
		s.pos = trip.BASE[q]
		if s.levels[q] != 1:
			print("DIAG roads FAIL stage=13")
			return false
		trip.hire(2)
		trip.pending = trip.GATE[q]
		var battle = trip.encounter(db)
		if q == 0 and not books(battle.data):
			print("DIAG roads FAIL stage=14")
			return false
		if battle.sides[0].roster.size() != 3:
			print("DIAG roads FAIL stage=15")
			return false
		trip.resolve(false, [trip.ARMY[q][2]])
		# M07: охрана сохраняет урон между заходами (§9, ответы-M07)
		trip.pending = trip.GATE[q]
		var guard_key: String = trip.state.guards[trip.GATE[q]][0]
		trip.resolve(false, [], [guard_key])
		if trip.state.guards[trip.GATE[q]].has(guard_key):
			print("DIAG roads FAIL stage=16")
			return false
		trip.pending = trip.GATE[q]
		var rest: Array = trip.state.guards[trip.GATE[q]].duplicate()
		trip.resolve(false, [], rest)
		if trip.state.guards.has(trip.GATE[q]):
			print("DIAG roads FAIL stage=17")
			return false
		# §9 «может отменить» (чат 18.12): отмена снимает pending и возвращает шаг
		trip.state.moves = 500
		trip.pending = trip.GATE[q]
		trip.state["pending_cost"] = 100
		trip.cancel()
		if trip.pending != -1 or trip.state.moves != 600 or trip.state.pending_cost != 0:
			print("DIAG roads FAIL stage=18")
			return false
		trip.hire(2)
		if s.army.size() != 2:
			print("DIAG roads FAIL stage=19")
			return false
		s.day = 8
		trip.grow()  # H19: понедельник = прирост запаса (чат 18.12)
		trip.hire(2)
		if s.army.size() != 3:
			print("DIAG roads FAIL stage=20")
			return false
		s.gold = 3000  # H11: новый герой стоит 2500 (чат 18.12)
		trip.select((s.hero + 1) % 3)
		if not s.army.is_empty():
			print("DIAG roads FAIL stage=21")
			return false
		trip.select((q + 1) % 3)
		if s.army.size() != 3:
			print("DIAG roads FAIL stage=22")
			return false
	# Шаг «стратегия» (чат 18.12): дорога, объекты §14.22, опыт P01, MQ03.
	var t2 := trip  # тот же файл, повторный preload запрещён gdlint
	t2.file = ""
	t2.start(0)
	t2.state.skills = []  # checks: без стартовых навыков
	var st: Dictionary = t2.state
	var a: int = st.pos
	var b: int = -1
	for cand in [a + 1, a - 1, a + t2.W, a - t2.W]:
		if (
			cand >= 0
			and cand < t2.W * t2.W
			and cand not in st.guards
			and cand != st.bot
			and t2.route(a, cand).size() == 1
		):
			b = cand
			break
	if b < 0:
		print("DIAG roads FAIL stage=23")
		return false
	# дорога: шаг вдвое дешевле (H08/MQ05); контроль — полная цена
	st.seen[b] = true
	st.roads[b] = true
	st.moves = 1000
	var half: int = (141 if t2.cell(b).distance_squared_to(t2.cell(a)) == 2 else 100) / 2
	t2.move(b)
	if st.moves != 1000 - half or st.pos != b:
		print("DIAG roads FAIL stage=24")
		return false
	st.roads.erase(b)
	st.roads.erase(a)
	st.moves = 1000
	var full: int = 141 if t2.cell(a).distance_squared_to(t2.cell(b)) == 2 else 100
	t2.move(a)
	if st.moves != 1000 - full or st.pos != a:
		print("DIAG roads FAIL stage=25")
		return false
	# объекты §14.22: башня/лагерь авто, арена — выбор, библиотека — уровень
	var oid: int = 100
	var base_atk: int = int(st.get("atk", 0))
	var base_def: int = int(st.get("def", 0))
	st.sites[oid] = 13
	st.taken.erase(oid)
	t2.arrive(oid)
	if int(st.get("def", 0)) != base_def + 1 or oid not in st.taken:
		print("DIAG roads FAIL stage=26")
		return false
	st.sites[oid] = 12
	st.taken.erase(oid)
	st["arena_pending"] = -1
	t2.arrive(oid)
	if int(st.get("arena_pending", -1)) != oid:
		print("DIAG roads FAIL stage=27")
		return false
	t2.apply_arena(0)
	if int(st.get("atk", 0)) != base_atk + 2 or int(st.get("arena_pending", -1)) != -1:
		print("DIAG roads FAIL stage=28")
		return false
	st.xp = 0
	st.sites[oid] = 14
	st.taken.erase(oid)
	t2.arrive(oid)
	if oid in st.taken or int(st.get("atk", 0)) != base_atk + 2:
		print("DIAG roads FAIL stage=29")
		return false
	st.xp = 1100
	t2.arrive(oid)
	if int(st.get("atk", 0)) != base_atk + 4 or int(st.get("def", 0)) != base_def + 3:
		print("DIAG roads FAIL stage=30")
		return false
	st.sites[oid] = 16
	st.taken.erase(oid)
	t2.arrive(oid)
	if int(st.get("atk", 0)) != base_atk + 5:
		print("DIAG roads FAIL stage=31")
		return false
	st.sites[oid] = 15
	st.taken.erase(oid)
	st.gold = 2000
	t2.arrive(oid)
	t2.apply_academy(0)
	if (
		int(st.gold) != 1000
		or int(st.get("atk", 0)) != base_atk + 6
		or int(st.get("def", 0)) != base_def + 2
	):
		print("DIAG roads FAIL stage=32")
		return false
	st.sites[oid] = 15
	st.taken.erase(oid)
	st.gold = 0
	t2.arrive(oid)
	t2.apply_academy(1)
	if int(st.get("academy_pending", -1)) != oid or int(st.gold) != 0:
		print("DIAG roads FAIL stage=33")
		return false
	# MQ03: после захвата замка найм со следующего дня
	var tid: int = st.towns[1]
	st.taken.erase(tid)
	st.pos = tid
	t2.arrive(tid)
	if int(st.get("hire_from", {}).get(tid, 0)) != st.day + 1:
		print("DIAG roads FAIL stage=34")
		return false
	var q1: int = st.towns.find(tid)
	if t2.recruit_status(q1, 0) != "Найм со следующего дня":
		print("DIAG roads FAIL stage=35")
		return false
	st.bot = -1
	st.gold = 500
	t2.rest()
	if t2.recruit_status(q1, 0) == "Найм со следующего дня":
		print("DIAG roads FAIL stage=36")
		return false
	# P01: опыт в матче, уровень 1+xp/100, за уровень +1 в одно из двух
	st.xp = 0
	st.atk = 0
	st.def = 0
	if t2.grant_xp(50) != 0 or int(st.xp) != 50 or int(st.atk) + int(st.def) != 0:
		print("DIAG roads FAIL stage=37")
		return false
	if t2.grant_xp(50) != 10 or int(st.xp) != 100 or int(st.atk) + int(st.def) != 1:
		print("DIAG roads FAIL stage=38")
		return false
	# H12 (кодекс-H12): встреча — обмен войсками и артефактами, без движения
	t2.file = ""
	t2.start(0)
	var sh: Dictionary = t2.state
	if t2.town() < 0:
		print("DIAG roads FAIL stage=39")
		return false
	sh.gold = 3000  # H11: новый герой стоит 2500 (чат 18.12)
	t2.select(1)
	if int(sh.hero) != 1 or 0 not in sh.party:
		print("DIAG roads FAIL stage=40")
		return false
	sh.party[0]["pos"] = 501
	sh.army = ["C01", "C02"]
	sh.party[0]["army"] = ["S01"]
	sh.traits = [1, 0, 0, 0]
	sh.party[0]["traits"] = [0, 0, 0, 0]
	var moves_h: int = int(sh.moves)
	sh.seen[501] = true
	t2.arrive(501)
	if int(sh.get("meet", -1)) != 0:
		print("DIAG roads FAIL stage=41")
		return false
	t2.exchange(true, 0)
	if sh.army != ["C02"] or sh.party[0]["army"] != ["S01", "C01"]:
		print("DIAG roads FAIL stage=42")
		return false
	if int(sh.moves) != moves_h:
		print("DIAG roads FAIL stage=43")
		return false
	t2.exchange_relic(0, true)
	if int(sh.traits[0]) != 0 or int(sh.party[0]["traits"][0]) != 1:
		print("DIAG roads FAIL stage=44")
		return false
	sh.party[0]["army"] = ["A", "B", "C", "D", "E", "F", "G"]
	t2.exchange(true, 0)
	if sh.army != ["C02"] or sh.party[0]["army"].size() != 7:
		print("DIAG roads FAIL stage=45")
		return false
	t2.meet_done()
	if int(sh.get("meet", -1)) != -1:
		print("DIAG roads FAIL stage=46")
		return false
	# H09 (чат 18.12): чужая зона — трудный грунт, наценка ×(1+0.5×доля
	# чужих); родная армия — база; дорога — всегда −50%.
	t2.file = ""
	t2.start(0)
	t2.state.skills = []  # checks: без стартовых навыков
	var gt: Dictionary = t2.state
	var z0_cell: int = -1
	var z1_cell: int = -1
	var road_cell: int = -1
	for i in t2.W * t2.W:
		if z0_cell < 0 and t2.zone(i) == 0 and i not in gt.roads:
			z0_cell = i
		if z1_cell < 0 and t2.zone(i) == 1 and i not in gt.roads:
			z1_cell = i
		if road_cell < 0 and i in gt.roads:
			road_cell = i
	if z0_cell < 0 or z1_cell < 0 or road_cell < 0:
		print("DIAG roads FAIL stage=47")
		return false
	gt.army = ["C01", "C02"]  # родные зоне0
	if t2.step_cost(z0_cell, z0_cell + 1) != 100:
		print("DIAG roads FAIL stage=48")
		return false
	if t2.step_cost(z1_cell, z1_cell + 1) != 150:
		print("DIAG roads FAIL stage=49")
		return false
	gt.army = ["C01", "S01"]  # в зоне1: C чужой, S родной → ×1.25
	if t2.step_cost(z1_cell, z1_cell + 1) != 125:
		print("DIAG roads FAIL stage=50")
		return false
	if t2.step_cost(road_cell, road_cell + 1) != 50:
		print("DIAG roads FAIL stage=51")
		return false
	# move() на практике: шаг100→150 в чужой зоне без дороги
	gt.army = ["C01", "C02"]
	var ta: int = -1
	var tb: int = -1
	for i in t2.W * t2.W:
		if ta >= 0:
			break
		if t2.zone(i) != 1 or i in gt.roads:
			continue
		for nb in [i + 1, i - 1, i + t2.W, i - t2.W]:
			if (
				nb >= 0
				and nb < t2.W * t2.W
				and t2.zone(nb) == 1
				and nb not in gt.roads
				and nb not in gt.guards
				and nb != gt.bot
				and t2.route(i, nb).size() == 1
			):
				ta = i
				tb = nb
				break
	if ta < 0:
		print("DIAG roads FAIL stage=52")
		return false
	gt.pos = ta
	gt.seen[ta] = true
	gt.seen[tb] = true
	gt.moves = 1000
	t2.move(tb)
	if gt.moves != 850 or gt.pos != tb:
		print("DIAG roads FAIL stage=53")
		return false
	gt.army = ["S01"]  # родная зоне1 — база100
	gt.moves = 1000
	t2.move(ta)
	if gt.moves != 900 or gt.pos != ta:
		print("DIAG roads FAIL stage=54")
		return false
	# H07 (кодекс-H07, G04, MQ02; чат 18.12): туман — стартовый радиус,
	# разведанное не забывается, движение только по разведанному; оценка
	# охраны на любой разведанной клетке («any_seen», E2E T03/T04).
	t2.start(0)
	t2.state.skills = []  # checks: без стартовых навыков
	var fs: Dictionary = t2.state
	if fs.seen.size() != 37:
		print("DIAG roads FAIL stage=55")
		return false
	var fog_seen: Dictionary = fs.seen.duplicate()
	var fog_unseen: int = -1
	for i in t2.W * t2.W:
		if i not in fs.seen:
			fog_unseen = i
			break
	if fog_unseen < 0:
		print("DIAG roads FAIL stage=56")
		return false
	fs.moves = 500
	t2.move(fog_unseen)
	if fs.pos == fog_unseen or fs.moves != 500:
		print("DIAG roads FAIL stage=57")
		return false
	t2.reveal(fog_unseen)
	if fog_unseen not in fs.seen or fs.seen.size() <= 37:
		print("DIAG roads FAIL stage=58")
		return false
	for i in fog_seen:
		if i not in fs.seen:
			print("DIAG roads FAIL stage=59")
			return false
	# H11 (кодекс-H11, чат 18.12): стартовый герой бесплатен; новый — 2500
	# фиксированно; увольнение теряет армию/артефакты, последнего — нет.
	t2.start(0)
	var hs: Dictionary = t2.state
	if hs.party.size() != 1 or int(hs.gold) != 10000:
		print("DIAG roads FAIL stage=60")
		return false
	hs.gold = 3000
	t2.select(1)
	if hs.gold != 500 or 1 not in hs.party or hs.hero != 1:
		print("DIAG roads FAIL stage=61")
		return false
	hs.gold = 500
	t2.select(2)
	if 2 in hs.party or int(hs.gold) != 500:
		print("DIAG roads FAIL stage=62")
		return false
	hs.gold = 3000
	t2.select(2)
	if int(hs.gold) != 500 or 2 not in hs.party:
		print("DIAG roads FAIL stage=63")
		return false
	hs.party[2]["army"] = ["C01"]
	t2.dismiss(2)
	if hs.party.size() != 2 or 2 in hs.party or hs.hero != 0:
		print("DIAG roads FAIL stage=64")
		return false
	if hs.army.size() != 2:
		print("DIAG roads FAIL stage=65")
		return false
	t2.dismiss(1)
	if hs.party.size() != 1 or 1 in hs.party or hs.hero != 0:
		print("DIAG roads FAIL stage=66")
		return false
	t2.dismiss(0)
	if hs.party.size() != 1 or 0 not in hs.party:
		print("DIAG roads FAIL stage=67")
		return false
	# H19 (кодекс-H19, чат 18.12): прирост пополняет запас (+1 за жилище
	# в понедельник и сразу при постройке), найм списывает запас за 150,
	# непотраченный остаток переживает неделю.
	t2.start(0)
	var rw: Dictionary = t2.state
	var ka: String = t2.ARMY[0][0]
	var kc: String = t2.ARMY[0][2]
	if int(rw.get("reserve", {}).get(ka, 0)) != 1 or int(rw.reserve.get(kc, 0)) != 0:
		print("DIAG roads FAIL stage=68")
		return false
	rw.wood = 10
	t2.build(0)
	if rw.levels[0] != 1 or int(rw.reserve.get(kc, 0)) != 1:
		print("DIAG roads FAIL stage=69")
		return false
	var gold0: int = int(rw.gold)
	t2.hire(2, 0)
	if int(rw.reserve.get(kc, 0)) != 0 or int(rw.gold) != gold0 - 150:
		print("DIAG roads FAIL stage=70")
		return false
	rw.army.erase(kc)  # боец погиб — исчерпанный запас виден в палате
	if t2.recruit_status(0, 2) != "Нет запаса — пополнение в понедельник":
		print("DIAG roads FAIL stage=71")
		return false
	var before_week: int = t2.week()
	for i in 7:
		t2.rest()
	if t2.week() != before_week + 1:
		print("DIAG roads FAIL stage=72")
		return false
	if int(rw.reserve.get(ka, 0)) != 2 or int(rw.reserve.get(kc, 0)) != 1:
		print("DIAG roads FAIL stage=73")
		return false
	t2.hire(2, 0)
	if int(rw.reserve.get(kc, 0)) != 0 or int(rw.reserve.get(ka, 0)) != 2:
		print("DIAG roads FAIL stage=74")
		return false
	# MQ06/H21 (чат 18.12): банки существ — охрана 4–5 и награда двумя
	# бойцами фракции зоны (в отряд, иначе в гарнизон).
	t2.start(0)
	var bw: Dictionary = t2.state
	var banks: Array = []
	for id in bw.sites:
		if bw.sites[id] == 17:
			banks.append(id)
	if banks.size() != 8:
		print("DIAG roads FAIL stage=75")
		return false
	for id in banks:
		if id not in bw.guards or bw.guards[id].size() < 4:
			print("DIAG roads FAIL stage=76")
			return false
	var bank: int = banks[0]
	var before: int = bw.army.size()
	t2.arrive(bank)
	if bank not in bw.taken or bw.army.size() != before + 2:
		print("DIAG roads FAIL stage=77")
		return false
	if bw.army.back() != t2.ARMY[t2.zone(bank)][3]:
		print("DIAG roads FAIL stage=78")
		return false
	var bank2: int = banks[1]
	bw.army = ["C01", "C02", "C03", "C04", "C05", "S01", "S02"]
	t2.arrive(bank2)
	if bank2 not in bw.taken:
		print("DIAG roads FAIL stage=79")
		return false
	if bw.garrison.get(int(bw.home), []).size() != 2:
		print("DIAG roads FAIL stage=80")
		return false
	# P02/H38 (ответы-P02, кодекс-H38, чат 18.12): старт — два случайных
	# навыка из дефолтного пула, за уровень — выбор 1 из 2; эффекты навыков
	# проверяются на существующих механиках карты.
	seed(42)
	t2.file = ""
	t2.start(0)
	var sk: Dictionary = t2.state
	if sk.skills.size() != 2 or sk.skills[0] == sk.skills[1]:
		print("DIAG roads FAIL stage=81")
		return false
	for id in sk.skills:
		if id not in t2.SKILLS:
			print("DIAG roads FAIL stage=82")
			return false
	if int(sk.get("pending_levels", 0)) != 0 or not sk.get("level_offer", []).is_empty():
		print("DIAG roads FAIL stage=83")
		return false
	if t2.grant_xp(100) != 10:
		print("DIAG roads FAIL stage=84")
		return false
	if int(sk.get("pending_levels", 0)) != 1:
		print("DIAG roads FAIL stage=85")
		return false
	var off: Array = sk.level_offer
	if off.size() != 2 or off[0] == off[1]:
		print("DIAG roads FAIL stage=86")
		return false
	for id in off:
		if id not in t2.SKILLS or id in sk.skills:
			print("DIAG roads FAIL stage=87")
			return false
	if not t2.pick_skill(off[0]):
		print("DIAG roads FAIL stage=88")
		return false
	if sk.skills.size() != 3 or int(sk.get("pending_levels", 0)) != 0:
		print("DIAG roads FAIL stage=89")
		return false
	# эффекты пула: торговля +50, поиск пути −25% без дороги (дорога — как
	# была), выносливость +100, зоркость радиус4 → 57 клеток из центра.
	sk.skills = ["trade"]
	if t2.income(0) != 200:
		print("DIAG roads FAIL stage=90")
		return false
	sk.skills = ["path"]
	var pc0: int = -1
	var pr0: int = -1
	for i in t2.W * t2.W:
		if pc0 < 0 and t2.zone(i) == 0 and i not in sk.roads:
			pc0 = i
		if pr0 < 0 and i in sk.roads:
			pr0 = i
	if pc0 < 0 or pr0 < 0:
		print("DIAG roads FAIL stage=91")
		return false
	if t2.step_cost(pc0, pc0 + 1) != 75:
		print("DIAG roads FAIL stage=92")
		return false
	if t2.step_cost(pr0, pr0 + 1) != 50:
		print("DIAG roads FAIL stage=93")
		return false
	sk.skills = ["endur"]
	sk.bot = -1
	t2.rest()
	if int(sk.moves) != 900:
		print("DIAG roads FAIL stage=94")
		return false
	sk.skills = ["vision"]
	sk.seen = {}
	t2.reveal(t2.MID)
	if sk.seen.size() != 57:
		print("DIAG roads FAIL stage=95")
		return false
	# H20 (чат 17.12): внешние жилища — в каждой внешней зоне один объект18;
	# охрана 2–4 (нет, если замков фракции героя на карте больше двух), свой
	# пул +1 в неделю, наём на месте за150; городской прирост не трогает.
	t2.file = ""
	t2.start(0)
	t2.state.skills = []  # checks: без стартовых навыков
	var hx: Dictionary = t2.state
	var homes18: Array = []
	for id18 in hx.sites:
		if hx.sites[id18] == 18:
			homes18.append(int(id18))
	if homes18.size() != 4:
		print("DIAG roads FAIL stage=96")
		return false
	var zmask18 := 0
	for id18 in homes18:
		zmask18 |= 1 << t2.zone(id18)
	if zmask18 != 15:
		print("DIAG roads FAIL stage=97")
		return false
	var fc18 := 0
	for ti in hx.towns.size():
		if t2.faction(ti) == int(hx.home):
			fc18 += 1
	for id18 in homes18:
		if fc18 > 2:
			if id18 in hx.guards:
				print("DIAG roads FAIL stage=98")
				return false
		elif id18 not in hx.guards:
			print("DIAG roads FAIL stage=99")
			return false
		elif hx.guards[id18].size() < 2 or hx.guards[id18].size() > 4:
			print("DIAG roads FAIL stage=100")
			return false
	var h18: int = homes18[0]
	hx.guards.erase(h18)  # охрана побеждена — вход в жилище
	var city0: Dictionary = hx.get("reserve", {}).duplicate()
	t2.arrive(h18)
	if h18 not in hx.taken:
		print("DIAG roads FAIL stage=101")
		return false
	if int(hx.get("hire_from", {}).get(h18, -1)) != int(hx.day) + 1:
		print("DIAG roads FAIL stage=102")
		return false
	for k18 in city0:
		if int(hx.reserve.get(k18, -1)) != int(city0[k18]):
			print("DIAG roads FAIL stage=103")
			return false
	if t2.ext_status(h18).findn("следующего дня") < 0:
		print("DIAG roads FAIL stage=104")
		return false
	hx.bot = -1
	var w0: int = t2.week()
	for i18 in 7:
		t2.rest()
	if t2.week() <= w0:
		print("DIAG roads FAIL stage=105")
		return false
	var eu18: String = t2.ext_unit()
	if int(hx.get("ext_reserve", {}).get(h18, {}).get(eu18, 0)) != 1:
		print("DIAG roads FAIL stage=106")
		return false
	if int(hx.reserve.get(eu18, 0)) != 0:
		print("DIAG roads FAIL stage=107")
		return false
	if t2.ext_status(h18) != "":
		print("DIAG roads FAIL stage=108")
		return false
	var g18: int = int(hx.gold)
	var a18: int = hx.army.size()
	t2.ext_hire(h18)
	if hx.army.size() != a18 + 1 or hx.army[hx.army.size() - 1] != eu18:
		print("DIAG roads FAIL stage=109")
		return false
	if int(hx.gold) != g18 - 150:
		print("DIAG roads FAIL stage=110")
		return false
	if int(hx.get("ext_reserve", {}).get(h18, {}).get(eu18, 0)) != 0:
		print("DIAG roads FAIL stage=111")
		return false
	if t2.ext_status(h18).findn("Нет запаса") < 0:
		print("DIAG roads FAIL stage=112")
		return false
	# армия полна → боец идёт в гарнизон домашнего замка. Чат 19.12:
	# состав отряда без самого нанимаемого eu18 — иначе наём клал бы его
	# и в отряд, и в гарнизон (перенос после этого молча не работал).
	var fill18: Array = []
	for k18b in t2.ARMY[0] + t2.ARMY[1] + t2.ARMY[2] + t2.ARMY[3]:
		if k18b != eu18:
			fill18.append(k18b)
		if fill18.size() == 7:
			break
	hx.army = fill18
	hx.gold = 150
	var np18: Dictionary = {}
	np18[eu18] = 1
	hx.ext_reserve[h18] = np18
	if t2.ext_status(h18) != "":
		print("DIAG roads FAIL stage=113")
		return false
	t2.ext_hire(h18)
	var gar18: Array = hx.get("garrison", {}).get(int(hx.home), [])
	if gar18.size() != 1 or gar18[0] != eu18:
		print("DIAG roads FAIL stage=114")
		return false
	if int(hx.gold) != 0:
		print("DIAG roads FAIL stage=115")
		return false
	return true


func valid_cross(trip) -> bool:
	var s: Dictionary = trip.state
	for q in 5:
		var kinds := []
		for id in s.sites:
			if trip.zone(id) == q:
				kinds.append(s.sites[id])
		if kinds.count(0) != (2 if q == 4 else 3):
			return false
		for kind in trip.MINES:
			var expected: int = trip.MINES.count(kind) if q != 4 else (4 if kind == 11 else 0)
			if kinds.count(kind) != expected:
				return false
		for kind in [12, 13, 14, 15, 16]:
			if kinds.count(kind) != (0 if q == 4 else 1):
				return false
		if kinds.count(17) != (0 if q == 4 else 2):
			return false
	for id in s.values:
		if id in trip.GATE:
			if s.values[id] != 45000:
				return false
			continue
		var valid := false
		for band in trip.CENTER if trip.zone(id) == 4 else trip.OUTER:
			if s.values[id] >= band[0] and s.values[id] <= band[1]:
				valid = true
		if not valid:
			return false
	return true


func books(db: Dictionary) -> bool:
	if not Audit.new().run(db):
		return false
	for key in Rules.Book.BOOK.keys() + Rules.Book.FRONTIER.keys():
		if not preload("res://paintings.gd").card_face(key, db.cards[key]):
			return false
		for detail in 2:
			if not preload("res://harvest.gd").load_parts(key, detail).has("spine"):
				return false
	for key in Rules.Book.BOOK:
		var g := Rules.new(db, 123)
		g._spawn(0, key, 0)
		var a: Dictionary = g.sides[0]
		for n in 6:
			g._reward(a.row[0])
			if a.hand.back() != Rules.Book.BOOK[key][n % 5]:
				return false
	for k in Rules.Book.SPELLS:
		var g := Rules.new(db, 123)
		g.turn = 2
		g._spawn(0, "C01", 0)
		g._spawn(1, "I01", 0)
		g.sides[0].energy = 10
		g.sides[0].hand = [k]
		if not g.act("play", 0, 0) or g.sides[0].meter != 1:
			return false
	return true
