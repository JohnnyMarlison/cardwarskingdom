extends "res://overland.gd"
## Four instanced meshes for the entire panorama, including the skyline.
const LOTS = [
	Vector2(-6.8, 3.1), Vector2(5.8, 3.6), Vector2(-6, -1.4), Vector2(6.8, -1.8), Vector2(.2, 1.25)
]
const WALL = ["dca856", "ffd0b1", "67654a", "483c64"]
const TILE = ["b94b28", "d23873", "385344", "282049"]
const LIGHT = ["ffcc54", "fff7dc", "ffd560", "77f6ff"]
const FLOOR = ["769346", "d67b99", "224946", "36304f"]
var realm := 0


func build(level: int, faction: int = 0) -> void:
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
	origin = Vector3(-.65, 0, -4.55)
	_keep(level)
	for j in 5:
		var p: Vector2 = LOTS[j]
		origin = Vector3(p.x, 0, p.y)
		_deck()
		if j < level + 2:
			_lodge(j)
		else:
			for i in 6:
				part(0, BARK, (i % 3 - 1) * .86, .54, -.72 if i < 3 else .72, .14, .92, .14)
			for i in 4:
				part(3, WALL[realm], -.52 + i * .29, .46, .12, .23, .44, .23)
	origin = Vector3.ZERO
	_flush()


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
	_crown(0, h + .32, 0, 2.49)
