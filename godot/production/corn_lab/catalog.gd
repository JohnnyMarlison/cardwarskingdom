# gdlint: disable=max-line-length
extends RefCounted
## Reference catalog only. This file never installs effects into game content.
## project = matching card name exists in JCK, NOT proof of original semantics.
const CREATURES := ["Archer Dan", "Husker Knight", "Cornataur", "Corn Ronin", "Husker Giant"]
const SLOTS := [
	["maize_arrow", "legion_of_pops", "ring_of_damage", "cornlands", "gang_up"],
	["underdogs", "frenzy_ring", "frenzy_ring", "genies_wish", "bffs"],
	["field_dressing", "yolked_potion", "ghost_of_maize", "camp_kernel", "royal_revelry"],
	["lucky_penny", "husker_garrison", "corn_parthanon", "commendation", "homefield_advantage"],
	["primal_rage", "cornish_rage", "cornlands", "cripple_seeds", "ghost_of_maize"]
]
## Reference effect text is separate from the project implementation and uncertainty.
const CARDS := {
	"maize_arrow": {"en":"Maize Arrow", "ru":"Кукурузная стрела", "cost":1, "reference":"Bull's-Eye.", "project":"JCK: aim 1; игнорирование брони.", "status":"PROJECT_DEFINED"},
	"legion_of_pops": {"en":"Legion of Pops", "ru":"Легион попкорна", "cost":2, "reference":"+50% атаки за каждого дружественного на поле.", "project":"JCK: +50% за каждого союзника, включая цель.", "status":"PROJECT_DEFINED"},
	"ring_of_damage": {"en":"Ring of Damage", "ru":"Кольцо урона", "cost":2, "reference":"Bull's-Eye и Fortitude на 2 хода; 10% Direct Damage.", "project":"JCK: aim 2, armor 2, потеря ceil(10% макс. HP); эквивалентность Fortitude не установлена.", "status":"REFERENCE_PARTIAL"},
	"cornlands": {"en":"Cornlands", "ru":"Кукурузные земли", "cost":4, "reference":"Ландшафт: Cornfield.", "project":"JCK: L01 на линии живого союзника, +1 к атаке кукурузного существа.", "status":"PROJECT_DEFINED", "type":"Ландшафт"},
	"gang_up": {"en":"Gang Up", "ru":"Совместная атака", "cost":1, "reference":"Bull's-Eye и условный Attack Up после выставления союзника.", "project":"JCK: aim 1; после призыва в этом ходу все союзники получают +100% базовой атаки.", "status":"REFERENCE_PARTIAL"},
	"underdogs": {"en":"Underdogs", "ru":"В меньшинстве", "cost":2, "reference":"+50% атаки за каждого врага на поле.", "project":"JCK: ceil(50% базовой атаки за врага).", "status":"PROJECT_DEFINED"},
	"frenzy_ring": {"en":"Frenzy Ring", "ru":"Кольцо неистовства", "cost":1, "reference":"Haste на 3 хода.", "project":"JCK: haste 3; конкретное значение статуса определено проектом.", "status":"PROJECT_DEFINED"},
	"genies_wish": {"en":"Genie's Wish", "ru":"Желание джинна", "cost":2, "reference":"Counterattack и +50% атаки.", "project":"JCK: counter 1 и +50% базовой атаки с округлением вверх.", "status":"PROJECT_DEFINED"},
	"bffs": {"en":"BFFs", "ru":"Лучшие друзья", "cost":1, "reference":"+50% атаки и ещё +100%, если существо выставлено в этом ходу.", "project":"JCK: +50% или +150% базовой атаки при deployed.", "status":"PROJECT_DEFINED"},
	"field_dressing": {"en":"Field Dressing", "ru":"Полевая перевязка", "cost":2, "reference":"Лечение 25% HP; снять Poison и Block Card.", "project":"Эффект в JCK не найден; округление и Block Card не подтверждены.", "status":"BLOCKED"},
	"yolked_potion": {"en":"Yolked Potion", "ru":"Желтковое зелье", "cost":3, "reference":"Fortitude и Haste на 2 хода.", "project":"Эффект в JCK не найден; семантика Fortitude не подтверждена.", "status":"BLOCKED"},
	"ghost_of_maize": {"en":"Ghost of Maize", "ru":"Призрак кукурузы", "cost":2, "reference":"Снять Resurrecting Armor, Flame Armor, Counterattack и Heroic.", "project":"JCK снимает shield, armor, aim и counter; это не доказанный эквивалент референса.", "status":"REFERENCE_PARTIAL"},
	"camp_kernel": {"en":"Camp Kernel", "ru":"Лагерь зёрен", "cost":3, "reference":"Массовый Fortitude на 2 хода и 1x Bull's-Eye.", "project":"Эффект в JCK не найден; область и статусы требуют уточнения.", "status":"BLOCKED"},
	"royal_revelry": {"en":"Royal Revelry", "ru":"Королевское пиршество", "cost":2, "reference":"Defense Up и Haste на 2 хода; условный Immunity Armor.", "project":"Эффект и условие Immunity Armor не установлены.", "status":"BLOCKED"},
	"lucky_penny": {"en":"Lucky Penny", "ru":"Счастливая монета", "cost":3, "reference":"+100% атаки и взять карту.", "project":"JCK: +100% базовой атаки; добор через _draw_r01.", "status":"PROJECT_DEFINED"},
	"husker_garrison": {"en":"Husker Garrison", "ru":"Кукурузный гарнизон", "cost":2, "reference":"Immunity Armor на 2 хода.", "project":"Эффект и семантика иммунитета не установлены.", "status":"BLOCKED"},
	"corn_parthanon": {"en":"Corn Parthanon", "ru":"Кукурузный храм", "cost":1, "reference":"Массовый +75% Attack Up.", "project":"Эффект в JCK не найден; область и округление не установлены.", "status":"BLOCKED"},
	"commendation": {"en":"Commendation", "ru":"Поощрение", "cost":2, "reference":"Fortitude 2 хода; Haste, если дружественное существо выставлено в этом ходу.", "project":"Эффект в JCK не найден; семантика статусов не подтверждена.", "status":"BLOCKED"},
	"homefield_advantage": {"en":"Homefield Advantage", "ru":"Преимущество родной земли", "cost":2, "reference":"Массовые Bull's-Eye и Haste на 2 хода.", "project":"JCK: всем союзникам aim 2 и haste 2, снять усталость.", "status":"PROJECT_DEFINED"},
	"primal_rage": {"en":"Primal Rage", "ru":"Первобытная ярость", "cost":5, "reference":"+250% Attack Up и Bull's-Eye.", "project":"JCK: aim 1 и +250% базовой атаки до конца хода.", "status":"PROJECT_DEFINED"},
	"cornish_rage": {"en":"Cornish Rage", "ru":"Кукурузная ярость", "cost":1, "reference":"Counterattack.", "project":"JCK: counter 1 до следующего хода.", "status":"PROJECT_DEFINED"},
	"cripple_seeds": {"en":"Cripple Seeds", "ru":"Сковывающие семена", "cost":0, "reference":"Slow на 2 хода и снять ландшафт.", "project":"JCK: slow 2 и снять землю вражеской линии.", "status":"PROJECT_DEFINED"}
}


static func art_path(id: String) -> String:
	if id in ["maize_arrow", "legion_of_pops", "ring_of_damage", "cornlands", "gang_up"]:
		return "res://production/archer_dan/cards/art/" + id + ".png"
	if id in ["underdogs", "frenzy_ring", "genies_wish", "bffs", "field_dressing", "yolked_potion", "ghost_of_maize", "camp_kernel", "royal_revelry", "lucky_penny"]:
		return "res://production/corn_lab/art/" + id + ".jpg"
	return ""
