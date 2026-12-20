# gdlint: disable=max-returns
extends RefCounted
const NAMES = {
	"C01": "Кукурузный цербер",
	"C06": "Кукурузный голем",
	"C02": "Кукурузный всадник",
	"C04": "Кукурузный стрелок",
	"C03": "Кукурузный змей",
	"I02": "Эльф-стрелок",
	"I01": "Томизука",
	"I03": "Книжный броневик",
	"I05": "Древний чародей",
	"I04": "Ультрапёс"
}
const FRONTIER = {
	"S01": "Мятный змей",
	"S02": "Милашка Пай",
	"S03": "Крылатый глаз",
	"S04": "Ванильный ангел",
	"S05": "Король Пух",
	"B01": "Песчаный рог",
	"B02": "Сержант Сэндвич",
	"B03": "Кактус-громила",
	"B04": "Песчаный рыцарь",
	"B05": "Пляжная мумия"
}
const BOOK = {
	"C06": ["Primal Rage", "Cornish Rage", "Cornlands", "Cripple Seeds", "Ghost of Maize"],
	# Alpha 0.1.0 experiment: the C01 runtime kit carries the Corn Ronin
	# reference set; this does not assert that legacy C01 is the same creature.
	"C01": ["Lucky Penny", "Husker Garrison", "Corn Parthanon", "Commendation", "Homefield Advantage"],
	"C02": ["Underdogs", "Frenzy Ring", "Frenzy Ring", "Genie's Wish", "BFFs"],
	"C04": ["Maize Arrow", "Legion of Pops", "Ring of Damage", "Cornlands", "Gang Up"],
	# Alpha 0.1.0 experiment: preserve legacy runtime keys while exposing the
	# Cornataur reference kit on the provisional C03 test mapping.
	"C03": ["Field Dressing", "Yolked Potion", "Ghost of Maize", "Camp Kernel", "Royal Revelry"],
	"I02":
	["Wizard Rawk", "Abraca Amadeus", "Cave of Solitude", "Glowing Green Shot", "Crystal Skin"],
	"I01": ["Abraca Amadeus", "Portal To Nowhere", "Cave of Solitude", "Blue Comet", "Wizard Rawk"],
	"I03": ["Elf Blood", "Illusory Anchor", "Arcane Shield", "Blood Transfusion", "Magic Ring"],
	"I05": ["Abraca Amadeus", "Infant Scholar", "Ghost Thief", "School House", "Elven Bullying"],
	"I04": ["Abraca Amadeus", "Crystal Skin", "Ghost Thief", "Wizard Rawk", "Blue Eye Ring"],
	# Four-faction lineups. Shared card effects are reused, but each creature
	# receives a curated five-slot tactical package rather than a generic pool.
	"S01": ["Crystal Skin", "Cornish Rage", "Genie's Wish", "Ghost Thief", "Blood Transfusion"],
	"S02": ["Cave of Solitude", "Elf Blood", "Arcane Shield", "Magic Ring", "Portal To Nowhere"],
	"S03": ["Frenzy Ring", "Blue Comet", "Wizard Rawk", "Illusory Anchor", "Glowing Green Shot"],
	"S04": ["Ghost Thief", "Blood Transfusion", "Cave of Solitude", "School House", "Crystal Skin"],
	"S05": ["Homefield Advantage", "Elven Bullying", "Blue Eye Ring", "Magic Ring", "Infant Scholar"],
	"B01": ["Toxic Toughness", "Hoe of Ro", "Brazenness", "Underdogs", "Lost Kung Fu Manual"],
	"B02": ["Ring of Damage", "Genie's Wish", "Cornish Rage", "Ghost of Maize", "Frenzy Ring"],
	"B03": ["Toxic Toughness", "Brazenness", "Primal Rage", "Legion of Pops", "Lucky Penny"],
	"B04": ["Maize Arrow", "Gang Up", "Homefield Advantage", "Genie's Wish", "Underdogs"],
	"B05": ["Illusory Anchor", "Cripple Seeds", "Hoe of Ro", "Ghost of Maize", "Magic Ring"]
}
const HOSTILE = ["Cripple Seeds", "Ghost of Maize", "Hoe of Ro", "Illusory Anchor", "Magic Ring"]
const SPELLS = {
	"Primal Rage": [5, "+250% атаки и меткость до конца хода"],
	"Cornish Rage": [1, "Контрудар до следующего хода"],
	"Cornlands": [4, "Кукурузная земля: +1 атаки кукурузным"],
	"Cripple Seeds": [0, "Замедление на 2 хода, снять землю"],
	"Ghost of Maize": [2, "Снять щит, броню, меткость и контрудар; броня защищена иммунитетом"],
	# Experimental Alpha semantics for previously BLOCKED Corn Lab cards.
	"Field Dressing": [2, "Лечение 25% макс. HP; снять яд и блок карт источника"],
	"Yolked Potion": [3, "Fortitude и Haste на 2 хода"],
	"Camp Kernel": [3, "Всем союзникам Fortitude на 2 хода и меткость на 1 атаку"],
	"Royal Revelry": [
		2, "Одному союзнику: Defense Up и Haste на 2 хода; иммунитет брони при активном щите"
	],
	"Husker Garrison": [2, "Иммунитет к снятию брони на 2 хода"],
	"Corn Parthanon": [1, "Всем союзникам +75% атаки до конца хода"],
	"Commendation": [2, "Fortitude на 2 хода; Haste, если союзник выставлен в этом ходу"],
	"Toxic Toughness": [1, "+150% атаки и яд при ударе"],
	"Frenzy Ring": [1, "Ускорение на 3 хода"],
	"Brazenness": [2, "Ускорение на 2 хода, +100% атаки, потеря 25% HP"],
	"Lucky Penny": [3, "+100% атаки, взять карту"],
	"Lost Kung Fu Manual": [2, "+100% атаки"],
	"Underdogs": [2, "+50% атаки за каждого врага"],
	"Genie's Wish": [2, "Контрудар и +50% атаки"],
	"BFFs": [1, "+50% атаки, ещё +100% после призыва"],
	"Maize Arrow": [1, "Меткость: игнорировать броню"],
	"Legion of Pops": [2, "+50% атаки за союзника на поле"],
	"Ring of Damage": [2, "Меткость и броня на 2 хода, потеря 10% HP"],
	"Gang Up": [1, "Меткость, после призыва всем +100% атаки"],
	"Hoe of Ro": [2, "Урон 10% HP, броня на 3 хода, снять землю"],
	"Homefield Advantage": [2, "Всем меткость и ускорение на 2 хода"],
	"Wizard Rawk": [1, "+1 энергии за союзника, кроме первого хода"],
	"Abraca Amadeus": [4, "Магический удар союзника"],
	"Cave of Solitude": [2, "Броня и +15% магии на 2 хода"],
	"Glowing Green Shot": [5, "Защита на 2 хода и магический удар"],
	"Crystal Skin": [2, "Щит"],
	"Portal To Nowhere": [3, "Магический ответный удар; со щитом взять карту"],
	"Blue Comet": [8, "Двойной магический удар"],
	"Elf Blood": [5, "Щит и магический удар"],
	"Illusory Anchor": [2, "Замедление, −1 к атаке и магии на 2 хода"],
	"Arcane Shield": [2, "Щит, снять землю"],
	"Blood Transfusion": [2, "Взять 2 карты, при HP ниже 40% получить щит"],
	"Magic Ring": [2, "Снять щит и снизить атаку на 2 хода"],
	"Infant Scholar": [1, "Магическая броня на 2 хода"],
	"Ghost Thief": [1, "Взять карту, регенерация на 4 хода"],
	"School House": [2, "Защита на 5 ходов, +1 энергии и карта"],
	"Elven Bullying": [4, "Магический удар, второй удар, если враг один"],
	"Blue Eye Ring": [5, "Взять карту и магический удар"]
}


static func install(db: Dictionary) -> void:
	for key in FRONTIER:
		db.cards[key].name = FRONTIER[key]
	for key in BOOK:
		var card_name: String = String(
			NAMES.get(key, FRONTIER.get(key, db.cards[key].get("name", key)))
		)
		db.cards[key].name = card_name
		db.cards[key].book = BOOK[key]
		for spell in BOOK[key]:
			var spec: Array = SPELLS[spell]
			db.cards[spell] = {
				"hp": 0,
				"atk": 0,
				"cost": spec[0],
				"name": spell,
				"text": spec[1],
				"rarity": "Личная карта",
				"realm": key[0]
			}
			db.factions[spell] = key[0]


static func tick(u: Dictionary) -> void:
	if u.get("regen", 0) > 0:
		u.hp = mini(u.cap, u.hp + 1)
	# Slow/Haste affect attack cost; they are not hard action locks.
	for flag in [
		"haste", "slow", "regen", "armor", "fortitude", "armor_immunity",
		"block_card", "counter", "aim", "toxic", "reflect", "wisdom"
	]:
		if u.get(flag, 0) > 0:
			u[flag] -= 1


static func finish(u: Dictionary) -> void:
	for flag in ["weak", "silence", "focus"]:
		if u.get(flag, 0) > 0:
			u[flag] -= 1


static func magic(u: Dictionary) -> int:
	var value: int = u.magic
	if u.get("focus", 0) > 0:
		value = ceili(value * 1.15)
	return maxi(1, value - int(u.get("silence", 0) > 0))


static func cast(g, k: String, x, y) -> bool:
	var side: Dictionary = g.sides[g.active]
	var allies: Array = g.units(g.active)
	if k not in SPELLS:
		return false
	if k in HOSTILE:
		if not y:
			return false
		match k:
			"Ghost of Maize":
				y.shield = false
				if int(y.get("armor_immunity", 0)) <= 0:
					y.armor = 0
				y.aim = 0
				y.counter = 0
			"Magic Ring":
				y.shield = false
				y.weak = 2
			"Illusory Anchor":
				y.slow = 2
				y.weak = 2
				y.silence = 2
			"Cripple Seeds":
				y.slow = 2
				g._release_land(y)
				g._terrain(y.lane)
			"Hoe of Ro":
				y.hp -= ceili(y.cap * .1)
				y.armor = 3
				g._release_land(y)
				g._terrain(y.lane)
		return true
	if not x:
		return false
	match k:
		"Field Dressing":
			x.hp = mini(int(x.cap), int(x.hp) + ceili(int(x.cap) * 0.25))
			x.poison = 0
			x.block_card = 0
			return true
		"Yolked Potion":
			x.fortitude = maxi(int(x.get("fortitude", 0)), 2)
			x.haste = maxi(int(x.get("haste", 0)), 2)
			x.tired = false
			return true
		"Camp Kernel":
			for ally in allies:
				ally.fortitude = maxi(int(ally.get("fortitude", 0)), 2)
				ally.aim = maxi(int(ally.get("aim", 0)), 1)
			return true
		"Royal Revelry":
			var had_shield := bool(x.shield)
			x.armor = maxi(int(x.get("armor", 0)), 2)
			x.haste = maxi(int(x.get("haste", 0)), 2)
			x.tired = false
			if had_shield:
				x.armor_immunity = maxi(int(x.get("armor_immunity", 0)), 2)
			return true
		"Husker Garrison":
			x.armor_immunity = maxi(int(x.get("armor_immunity", 0)), 2)
			return true
		"Corn Parthanon":
			for ally in allies:
				ally.temp = int(ally.temp) + ceili(int(ally.atk) * 0.75)
			return true
		"Commendation":
			x.fortitude = maxi(int(x.get("fortitude", 0)), 2)
			if bool(side.get("deployed", false)):
				x.haste = maxi(int(x.get("haste", 0)), 2)
				x.tired = false
			return true
	var percent := 0
	var draws := 0
	var hits := 0
	match k:
		"Cornlands":
			return g._cast("L01", x, y, x.lane, -1)
		"Primal Rage":
			percent = 250
			x.aim = maxi(x.get("aim", 0), 1)
		"Cornish Rage":
			x.counter = 1
		"Toxic Toughness":
			percent = 150
			x.toxic = 1
		"Frenzy Ring":
			x.tired = false
			x.haste = maxi(x.get("haste", 0), 3)
		"Brazenness":
			x.tired = false
			x.haste = maxi(x.get("haste", 0), 2)
			percent = 100
			x.hp -= ceili(x.cap * .25)
		"Lucky Penny":
			percent = 100
			draws = 1
		"Lost Kung Fu Manual":
			percent = 100
		"Underdogs":
			percent = 50 * g.units(1 - g.active).size()
		"Genie's Wish":
			percent = 50
			x.counter = 1
		"BFFs":
			percent = 150 if side.get("deployed", false) else 50
		"Maize Arrow":
			x.aim = maxi(x.get("aim", 0), 1)
		"Legion of Pops":
			percent = 50 * allies.size()
		"Ring of Damage":
			x.aim = maxi(x.get("aim", 0), 2)
			x.armor = maxi(x.get("armor", 0), 2)
			x.hp -= ceili(x.cap * .1)
		"Gang Up":
			x.aim = maxi(x.get("aim", 0), 1)
			if side.get("deployed", false):
				for u in allies:
					u.temp += u.atk
		"Homefield Advantage":
			for u in allies:
				u.aim = maxi(u.get("aim", 0), 2)
				u.haste = maxi(u.get("haste", 0), 2)
				u.tired = false
		"Wizard Rawk":
			if g.turn == 1:
				return false
			side.energy = mini(10 + int(SPELLS[k][0]), side.energy + allies.size())
		"Abraca Amadeus":
			hits = 1
		"Cave of Solitude":
			x.armor = maxi(x.get("armor", 0), 2)
			x.focus = 2
		"Glowing Green Shot":
			x.armor = maxi(x.get("armor", 0), 2)
			hits = 1
		"Crystal Skin":
			x.shield = true
		"Portal To Nowhere":
			x.reflect = 1
			draws = int(x.shield)
		"Blue Comet":
			hits = 2
		"Elf Blood":
			x.shield = true
			hits = 1
		"Arcane Shield":
			x.shield = true
			g._release_land(x)
			g._terrain(x.lane)
		"Blood Transfusion":
			draws = 2
			if x.hp * 5 < x.cap * 2:
				x.shield = true
		"Infant Scholar":
			x.wisdom = 2
		"Ghost Thief":
			draws = 1
			x.regen = 4
		"School House":
			x.armor = maxi(x.get("armor", 0), 5)
			side.energy += 1
			draws = 1
		"Elven Bullying":
			hits = 2 if g.units(1 - g.active).size() == 1 else 1
		"Blue Eye Ring":
			draws = 1
			hits = 1
	x.temp += ceili(x.atk * percent / 100.0)
	for n in draws:
		g._reward(x)
	for n in hits:
		var foe = g.defender_for(x)
		if foe:
			g._hit(foe, magic(x), true)
	return true
