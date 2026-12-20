extends "res://overland.gd"
## Four instanced meshes for the entire panorama, including the skyline.
const LOTS = [
	Vector2(-6.8, 3.1), Vector2(5.8, 3.6), Vector2(-6, -1.4), Vector2(6.8, -1.8), Vector2(.2, 1.25)
]
# Чат 20.12: отдельное место «Зала строительства» — слева между центральным
# жилищем и «Конюшнями»: центр занял бы хулл «Кузни», а передний ряд —
# дорожку к левому жилищу. Хулл hulls[6] после пяти жилищ.
const HALL := Vector2(-3.75, 0.6)
const WALL = ["dca856", "ffd0b1", "67654a", "483c64"]
const TILE = ["b94b28", "d23873", "385344", "282049"]
const LIGHT = ["ffcc54", "fff7dc", "ffd560", "77f6ff"]
const FLOOR = ["769346", "d67b99", "224946", "36304f"]
const HOMES = [
	["Конюшни", "Тройная псарня", "Стрельбище", "Кольцевая нора", "Кузня великана"],
	["Звонница глаза", "Мятная спираль", "Пекарня", "Ванильная часовня", "Зефирный дворец"],
	["Конный форт", "Полевая кухня", "Святилище рога", "Дом бинтов", "Колючий двор"],
	["Логово ультрапса", "Книжная башня", "Лунный тир", "Переплётная", "Обсерватория"]
]
var realm := 0
var hulls: Array = []
var moving: Array = []
var meshes: Array = []
var clock := 0.0
var interval := 0.0


func _project(first: Array) -> void:
	var cloud := PackedVector2Array()
	for kind in 4:
		for i in range(first[kind], batches[kind].size()):
			var t: Transform3D = batches[kind][i][0]
			for x in [-.5, .5]:
				for y in [-.5, .5]:
					for z in [-.5, .5]:
						var w: float = 0. if kind == 1 and y > 0 else x
						cloud.append(
							camera.unproject_position(t * Vector3(w, y if kind == 0 else y * 2, z))
						)
	hulls.append(Geometry2D.convex_hull(cloud))


func _ornament(j: int, h: float) -> void:
	var light: String = LIGHT[realm]
	var roof: String = TILE[realm]
	match realm * 5 + j:
		0, 10:
			for d in [-1, 1]:
				part(3, BARK, d * 1.25, 1.1, .95, .14, 2.2, .14)
				for n in 4:
					part(0, light if n % 2 else roof, d * 1.25, 1.9 + n * .2, .95, .22, .2, .22)
			for n in 5:
				part(0, roof, n * .54 - 1.08, h + .15, 0, .38, .48, 2.4)
		1, 15:
			for n in range(3 if realm == 0 else 2):
				var x: float = (n - 1) * .83 if realm == 0 else n - .5
				part(3, roof, x, .87, 1, .77, 1.25, .77)
				part(1, light, x, 1.73, 1, .99, .69, .99)
				part(0, "201927", x, .68, 1.37, .43, .78, .1)
		2, 17:
			for d in [-1, 1]:
				for n in 3:
					part(
						2,
						light if n % 2 else "b93138",
						d * 1.14,
						1.31,
						1.1 + n * .06,
						.79 - n * .28,
						.79 - n * .28,
						.15
					)
		3, 6:
			for i in 20:
				var a := i * TAU / 20
				part(
					2,
					light if i % 2 else roof,
					.75 * cos(a),
					1.15 + .75 * sin(a),
					1.09,
					.32,
					.33,
					.36
				)
		4, 7, 11, 18:
			for n in range(1 + j % 3):
				var x := 1.09 - n * .38
				part(0, BARK, x, h, -.43, .32, 2.74, .41)
				part(0, light, x, h + 1.34, -.43, .43, .17, .51)
				for i in 3:
					_motion(2, "bcb3a7", Vector3(x, h + 1.49, -.43), Vector3.ONE * .29, 1, i * 2.1)
		5, 12:
			for n in 3:
				part(
					2,
					[roof, IVORY, "241328"][n],
					0,
					h,
					1.08 + n * .12,
					1.25 - .42 * n,
					1.25 - .42 * n,
					.3
				)
			for d in [-1, 1]:
				part(1, IVORY, d * .98, h + .39, .8, .49, 1.2, .5)
		8, 19:
			for n in 18:
				var a := n * TAU / 18
				part(2, light, .84 * cos(a), h + 1.12 + .84 * sin(a), .71, .31, .31, .22)
		9, 16:
			for d in [-1, 1]:
				part(3, WALL[realm], d * 1.19, 1.69, 0, .83, 2.88, .83)
				_crown(d * 1.19, 3.1, 0, 1.21)
		13:
			for n in 7:
				part(
					0,
					IVORY if n % 2 else BARK,
					0,
					h + n * .17,
					0,
					2.41 - n * .18,
					.19,
					2.23 - n * .15
				)
		14:
			for d in [-1, 1]:
				part(3, "528834", d * 1.15, 1.35, .79, .48, 2.39, .48)
				part(2, "e43742", d * 1.15, 2.58, .79, .46, .48, .46)
				for n in 4:
					part(1, IVORY, d * (1.35 + n * .04), 1 + n * .32, .79, .14, .31, .15)


func _motion(kind: int, hue: String, pos: Vector3, dims: Vector3, mode: int, phase: float) -> void:
	part(kind, hue, pos.x, pos.y, pos.z, dims.x, dims.y, dims.z)
	moving.append([kind, batches[kind].size() - 1, batches[kind].back()[0], mode, phase])


func _quarters(tier: int) -> void:
	for j in 14:
		var x: float = (j % 7 - 3) * 1.13 + (.27 if j >= 7 else 0.)
		var z := 4.72 + 1.25 * floorf(j / 7.)
		var h := .48 + .22 * cos(j * 1.8)
		if absf(x) < .94:
			continue
		part(0, WALL[realm], x, h * .5, z, .84, h, .91)
		part(1, TILE[realm], x, h + .24, z, 1.21, .63, 1.19)
		part(0, LIGHT[realm], x, h * .55, z + .46, .22, .16, .04)
	for n in tier:
		var x := -3.76 + n * 3.82
		var z := -1.22 if n != 1 else -2.14
		part(0, WALL[realm], x, .72, z, 1.55, 1.33, 1.25)
		for i in 5:
			part(
				0,
				LIGHT[realm] if i % 2 else TILE[realm],
				x + (i - 2) * .36,
				1.49,
				z,
				.36,
				.24,
				1.62
			)
		for j in n:
			part(1, TILE[realm], x + j * .55 - .22, 2., z, .83, .98, .83)
	for d in [-1, 1]:
		part(3, BARK, d * 3.14, 1.89, -4.5, .08, 3.78, .08)
		for i in 7:
			_motion(
				0,
				TILE[realm] if i != 3 else LIGHT[realm],
				Vector3(d * 3.14 + .075 + i * .14, 3.36, -4.5),
				Vector3(.15, .67, .075),
				0,
				i * .59
			)
		for i in 13:
			_motion(
				1,
				"769647",
				Vector3(d * (4.31 + .13 * i), .37, 5.37 + .26 * sin(i)),
				Vector3(.18, .68, .19),
				2,
				i * .62
			)
		for j in 5:
			_motion(
				2,
				LIGHT[realm],
				Vector3(d * 2.8, 1.31, -1.86 + j * .93),
				Vector3.ONE * .145,
				3,
				j * 2.
			)
			if realm == 2:
				_motion(
					2,
					"599e95",
					Vector3(d * 4, .016, 4.1 + j * .37),
					Vector3(.88, .023, .071),
					4,
					j * 1.26
				)


func _process(dt: float) -> void:
	if meshes.is_empty() or not get_parent().is_visible_in_tree():
		return
	interval += dt
	if interval < 1. / 24:
		return
	clock += interval
	interval = 0
	for item in moving:
		var t: Transform3D = item[2]
		var wave := sin(clock * 2.7 + float(item[4]))
		match item[3]:
			0:
				t.origin.z += .16 * wave
			1:
				var rise := fmod(clock * 1.8 + float(item[4]), TAU) / TAU
				t.origin += Vector3(.43 * rise, 1.65 * rise, 0)
				t.basis = t.basis.scaled(Vector3.ONE * (1.01 - rise))
			2:
				t.basis = Basis(Vector3.BACK, wave * .27) * t.basis
			3:
				t.origin.y += wave * .23
			4:
				t.origin.x += wave * .31
		meshes[item[0]].set_instance_transform(item[1], t)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func build(level: int, faction: int = 0, tier: int = 0) -> void:
	realm = faction
	_lighting(Vector2(872, 384))
	camera.size = 9.6
	camera.position = Vector3(0, 13, 23)
	camera.look_at(Vector3(0, 1.42, 0))
	camera.environment.background_color = Color(["8bbcd8", "ffc6cc", "69948b", "292146"][realm])
	camera.environment.ambient_light_energy = .39 if realm >= 2 else .52
	part(0, FLOOR[realm], 0, -.2, 1, 25, .38, 19)
	_horizon()
	_paths()
	_quarters(tier)
	origin = Vector3(-.65, 0, -4.55)
	# Чат батча-10: хулл главного здания (hulls[0]) — кликабельный «Форт»
	# на карте города; жилища идут следом (hulls[1..5]).
	var keep_first: Array = batches.map(func(group): return group.size())
	_keep(level)
	_project(keep_first)
	for j in 5:
		var p: Vector2 = LOTS[j]
		origin = Vector3(p.x, 0, p.y)
		var first := batches.map(func(group): return group.size())
		_deck()
		if j < level + 2:
			_lodge(j)
		else:
			for i in 6:
				part(0, BARK, (i % 3 - 1) * .86, .54, -.72 if i < 3 else .72, .14, .92, .14)
			for i in 4:
				part(3, WALL[realm], -.52 + i * .29, .46, .12, .23, .44, .23)
		_project(first)
	# Чат 20.12: визуальное жилище Зала строительства — после пяти жилищ,
	# чтобы хулл замка (hulls[0]) и жилищ (hulls[1..5]) сохранили порядок.
	origin = Vector3(HALL.x, 0, HALL.y)
	var hall_first: Array = batches.map(func(group): return group.size())
	_deck()
	_hall()
	_project(hall_first)
	origin = Vector3.ZERO
	_flush()
	for child in get_children():
		if child is MultiMeshInstance3D:
			meshes.append(child.multimesh)


func _horizon() -> void:
	for j in 23:
		var x := j - 11.0
		var h := 2.25 + 1.35 * sin(j * 1.3) + .56 * cos(j * .54)
		part(
			2 if realm < 2 else 1,
			["63804a", "b65685", "345851", "494268"][realm],
			x,
			.28,
			-7.6,
			3,
			h * 1.8,
			3
		)
	for d in [-1, 1]:
		for j in 8:
			var x: float = d * (8.9 + .73 * cos(j * 1.71))
			var z := j * 1.43 - 5.5
			var h := 2.1 + sin(j * 2.34) + (.84 if realm == 2 else 0.)
			if realm == 3:
				part(1, "605986", x, h * .5, z, 1.46, h, 1.38)
				part(1, "74bdd4", x, h * .91, z, .38, h * .22, .37)
			elif realm == 1:
				part(3, "fff6df", x, h * .5, z, .17, h, .17)
				for i in 4:
					part(
						2,
						"fe719d" if i % 2 == 0 else "fff2db",
						x,
						h,
						z + i * .09,
						1.45 - i * .33,
						1.45 - i * .33,
						.41
					)
			else:
				part(3, BARK, x, h * .5, z, .44, h, .44)
				part(1, "60422d", x, .47, z, 1.14, 1.6, 1.12)
				for i in 3:
					part(
						2,
						"275241" if realm == 2 else "789735",
						x + .52 * (i - 1),
						h + .52 * (i % 2),
						z,
						1.83,
						1.42,
						1.81
					)
				if realm == 2:
					for i in 5:
						part(
							3,
							"426537",
							x + .34 * (i - 2),
							h - .64,
							z + .53,
							.087,
							1.8 + .66 * sin(i + j),
							.09
						)
	for j in 85:
		var x := sin(j * 13.86) * 10.2
		var z := cos(j * 4.76) * 5.9 + 1.5
		if absf(x) < 1.3:
			continue
		match realm:
			0:
				part(1, "49712c", x, .29, z, .24, .76, .27)
				part(2, "ffba2f", x, .66, z, .18, .44, .17)
			1:
				part(3, "b94068", x, .13, z, .43, .26, .43)
				part(2, "fff4dc", x, .28, z, .49, .2, .49)
				part(2, "ed294b", x, .4, z, .115, .14, .12)
			2:
				part(3, "52773e", x, .012, z, .61, .035, .48)
				if j % 3 == 0:
					part(2, "ff98ae", x, .107, z, .19, .16, .2)
				else:
					part(2, "539488", x, .004, z + .28, .82, .016, .065)
			3:
				part(1, "7063a0", x, .19, z, .34, .56, .31)
				part(1, "8fe1ef", x + .13, .146, z, .18, .34, .15)


func _paths() -> void:
	for p in LOTS:
		var n := ceili(absf(p.x) / .33)
		for j in n:
			var x: float = p.x * j / n
			part(0, BARK if realm == 2 else WALL[realm], x, .105, p.y, .31, .18, .93)
			if j % 4 == 0:
				part(3, STEEL, x, .245, p.y - .43, .117, .51, .116)
	for j in 38:
		part(0, "966542" if realm == 2 else WALL[realm], 0, .12, -4.6 + j * .34, 1.39, .21, .315)
		if j % 5 == 0:
			for d in [-1, 1]:
				part(3, BARK, .67 * d, .39, -4.6 + j * .34, .12, .76, .12)
				part(2, LIGHT[realm], .67 * d, .81, -4.6 + j * .34, .18, .28, .18)


func _keep(level: int) -> void:
	if realm == 2:
		for j in 6:
			var w := 6.4 - j * .86
			part(0, "666348", 0, .32 + j * .64, 0, w, .65, w * .52)
			part(0, "3f493a", 0, .61 + j * .64, 0, w + .18, .127, w * .52 + .1)
			for d in [-1, 1]:
				part(0, LIGHT[2], d * w * .37, .32 + j * .64, w * .26, .18, .19, .07)
		for j in 11:
			part(0, "9b8757", 0, .14 + j * .184, 2.61 - j * .173, 1.59, .28 + j * .368, .215)
		part(0, "271e21", 0, 2.53, .966, 1.03, 1.34, .21)
	else:
		part(0, WALL[realm], 0, 1.21, 0, 5, 2.43, 1.65)
		for i in 11:
			part(0, TILE[realm], (i - 5) * .456, 2.54, 0, .31, .39, 1.74)
		for i in [-1, 0, 1]:
			var h := 2.43 + .15 * level + (.64 if i == 0 else 0.)
			var x: float = i * 2.21
			part(3, WALL[realm], x, h * .5, 0, 1.66, h, 1.66)
			_crown(x, h, 0, 1.96)
		part(0, BARK, 0, .89, .91, 1.32, 1.79, .18)
		for j in 7:
			part(0, "8a5938", (j - 3) * .17, .84, 1.02, .144, 1.67, .09)
	for d in [-1, 1]:
		for j in 5:
			part(0, TILE[realm], d * (3.17 + j * .46), .58, 0, .48, 1.15, .56)
			part(0, WALL[realm], d * (3.17 + j * .46), 1.19, 0, .26, .34, .59)


func _crown(x: float, y: float, z: float, w: float) -> void:
	part(3, LIGHT[realm], x, y, z, w, .14, w)
	match realm:
		0:
			part(1, "ad4827", x, y + .53, z, w * 1.2, 1.18, w * 1.2)
			part(2, "ffbd35", x, y + 1.19, z, .43, .76, .45)
		1:
			for j in 3:
				part(
					2,
					"fff3db" if j % 2 else "ff7ca4",
					x,
					y + .26 + j * .33,
					z,
					w - j * .42,
					.77,
					w - j * .42
				)
			part(2, "c91e53", x, y + 1.28, z, .42, .46, .42)
		2:
			for j in 3:
				part(
					1,
					"4e663a" if j % 2 else "394631",
					x,
					y + .36 + j * .29,
					z,
					w * 1.41 - j * .49,
					.83,
					w * 1.41 - j * .49
				)
		3:
			for j in [-1, 0, 1]:
				part(1, "372658", x + j * .53, y + .66, z, .92, 2.27 if j == 0 else 1.4, .92)
			part(2, LIGHT[realm], x, y + 1.88, z, .23, .41, .23)


func _deck() -> void:
	for j in 10:
		part(0, "8b603c", (j - 4.5) * .29, .23, 0, .27, .13, 2.42)
	for d in [-1, 1]:
		for e in [-1, 1]:
			part(3, BARK, d * 1.32, .35, e * 1.07, .17, .74, .17)


func _lodge(j: int) -> void:
	var h := 1.27 + j * .117
	part(0, WALL[realm], 0, .29 + h * .5, 0, 2.15, h, 1.82)
	for d in [-1, 1]:
		for k in 3:
			part(0, BARK, d * (.34 + .35 * k), .28 + h * .5, .932, .073, h, .099)
		part(0, LIGHT[realm], d * .69, .37 + h * .59, .997, .42, .49, .069)
		part(0, BARK, d * .69, .37 + h * .59, 1.04, .043, .49, .036)
		part(0, BARK, d * .69, .37 + h * .59, 1.04, .44, .048, .036)
	for y in [.35, h + .24]:
		part(0, TILE[realm], 0, y, 0, 2.31, .19, 2.03)
	part(0, BARK, 0, .81, .963, .596, 1.05, .13)
	part(2, LIGHT[realm], .16, .78, 1.043, .085, .085, .085)
	if j not in [0, 3]:
		_crown(0, h + .32, 0, 2.49)
	else:
		part(0, TILE[realm], 0, h + .33, 0, 2.47, .17, 2.37)
	_ornament(j, h + .35)


func _hall() -> void:
	# Чат 20.12: Зал строительства — визуальное жилище на панораме замка:
	# шире и выше жилищ, с венцом и стягом, чтобы читаться как общественный
	# зал, а не как ещё одно жилище существ.
	var h := 1.62
	part(0, WALL[realm], 0, .29 + h * .5, 0, 2.34, h, 1.92)
	for d in [-1, 1]:
		part(0, BARK, d * .82, .29 + h * .5, .97, .08, h, .1)
		part(0, LIGHT[realm], d * .82, .47 + h * .55, 1.03, .4, .48, .06)
	for y in [.35, h + .24]:
		part(0, TILE[realm], 0, y, 0, 2.5, .19, 2.14)
	part(0, BARK, 0, .84, .98, .66, 1.16, .13)
	part(2, LIGHT[realm], .19, .82, 1.06, .09, .09, .09)
	_crown(0, h + .32, 0, 2.66)
	part(3, BARK, 0, h + .96, 0, .07, 1.12, .07)
	part(0, LIGHT[realm], .3, h + 1.32, 0, .55, .4, .05)
