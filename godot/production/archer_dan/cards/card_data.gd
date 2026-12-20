extends RefCounted
## Display data only. The original JCK engine remains the authority on effects.
const CARDS := [
	{
		"id": "maize_arrow", "key": "Maize Arrow", "name": "Кукурузная стрела", "cost": 1,
		"type": "Заклинание", "text": "Меткость: атака игнорирует броню.",
		"reference": "Bull's-Eye. Значение статуса — правила проекта.",
	},
	{
		"id": "legion_of_pops", "key": "Legion of Pops", "name": "Легион попкорна", "cost": 2,
		"type": "Заклинание", "text": "+50% атаки за каждого союзника на поле.",
		"reference": "50% Attack Up for each friendly creature on the board.",
	},
	{
		"id": "ring_of_damage", "key": "Ring of Damage", "name": "Кольцо урона", "cost": 2,
		"type": "Заклинание", "text": "Меткость и броня на 2 хода; потеря 10% макс. HP.",
		"reference": "Bull's-Eye и Fortitude 2 хода; 10% Direct Damage.",
	},
	{
		"id": "cornlands", "key": "Cornlands", "name": "Кукурузные земли", "cost": 4,
		"type": "Ландшафт", "text": "Кукурузное поле: +1 к атаке кукурузного существа.",
		"reference": "Cornfield. Область и бонус — правила проекта.",
	},
	{
		"id": "gang_up", "key": "Gang Up", "name": "Совместная атака", "cost": 1,
		"type": "Заклинание", "text": "Меткость. После призыва в этом ходу всем союзникам +100% атаки.",
		"reference": "Bull's-Eye и условное Attack Up. Область — правила проекта.",
	},
]
