extends "res://overland.gd"
## City space uses the same four material batches as the overworld.
const LOTS = [Vector2(-5, 2), Vector2(5, 2), Vector2(-5, -2), Vector2(5, -2), Vector2(0, -2)]
const NAMES = ["Конюшня", "Псарня", "Стрельбище", "Нора змея", "Обитель голема"]
const THATCH = "e9952f"
const MOSS = "52763b"


func build(level: int, faction: int = 0) -> void:
	_lighting(Vector2(872, 480))
	camera.size = 10.2
	camera.position = Vector3(0, 15, 21)
	camera.look_at(Vector3(0, 1, 0))
	camera.environment.background_color = Color("98d7e6")
	part(0, PALETTE[faction], 0, -.24, 0, 23, .46, 24)
	for j in 17:
		part(2, "7b9942", j * 1.55 - 12, .25, -9 + j % 3, 5, 2.6 + j % 4, 5)
	for side in [-1, 1]:
		for j in 16:
			var x: float = side * (7.4 + (j % 3) * .64)
			var z := j * .86 - 7
			part(3, BARK, x, .58, z, .19, 1.2, .19)
			part(2, MOSS, x, 1.2, z, 1.2, 1.6, 1.25)
			part(2, "93bf30", x - .15, 1.7, z, 1, 1, 1)
		for j in 38:
			var x: float = side * (2.4 + (j % 10) * .43)
			var z := 4.6 + floori(j / 10.0) * .44
			part(3, MOSS, x, .38, z, .065, .8, .065)
			part(2, ["ffcf38", "ff88ac", "58d49c", "87cbff"][faction], x, .82, z, .22, .51, .23)
			part(1, "629634", x + .09, .45, z, .2, .81, .29)
	for z in [-2, 2]:
		part(0, "d9b57a", 0, .01, z, 10, .04, 1.05)
	part(0, "e1c28b", 0, .02, 1, 1.4, .05, 13)
	for j in 18:
		part(2, "af875f", .53 * (-1 if j % 2 else 1), .055, j * .5 - 3, .19, .08, .31)
	for j in 5:
		var p: Vector2 = LOTS[j]
		origin = Vector3(p.x, 0, p.y)
		if j >= level + 2:
			part(3, "a28754", 0, .04, 0, 2.45, .1, 2.45)
			for n in 8:
				part(0, BARK, cos(n * PI / 4), .24, sin(n * PI / 4), .11, .45, .11)
			continue
		house(j, faction)
	origin = Vector3.ZERO
	for side in [-1, 1]:
		part(3, IVORY, side * 1.25, 1.55, -5, 1.42, 3.1, 1.42)
		part(1, ROOFS[faction], side * 1.25, 3.75, -5, 1.93, 1.75, 1.93)
		part(2, "ffcb25", side * 1.25, 4.73, -5, .24, .39, .24)
		for y in [1.2, 2.4]:
			part(0, STEEL, side * 1.25, y, -4.31, .24, .57, .11)
	part(0, "cd8944", 0, 1, -5, 2.75, 2, 1.4)
	part(0, BARK, 0, .81, -4.28, 1.17, 1.62, .12)
	part(2, "ffe98e", 0, 2.25, -4.8, 1.3, 1.5, 1.4)
	_flush()


func house(j: int, faction: int) -> void:
	var h := 1.3 + j * .19
	var roof: String = ["bc4a24", THATCH, MOSS, "349471", "bc4a24"][j]
	if faction != 0:
		roof = ROOFS[faction]
	part(3, IVORY, 0, h * .5, 0, 2.12, h, 2.12)
	part(3, BARK, 0, .17, 0, 2.18, .32, 2.18)
	part(1, roof, 0, h + .58, 0, 2.8, 1.46, 2.8)
	part(3, "fac34b", 0, h - .05, 0, 2.23, .16, 2.23)
	part(0, BARK, 0, .55, 1, .65, 1.12, .19)
	for d in [-1, 1]:
		part(0, BARK, d * .64, .87, .81, .39, .58, .2)
		part(0, "ffda65", d * .64, .87, .92, .25, .4, .07)
		part(2, MOSS, d * .98, .29, .65, .63, .6, .6)
	part(2, "ffd950", 0, h + 1.33, 0, .38, .55, .38)
	for n in j + 1:
		part(3, BARK, .28 * n - .6, h + .02, -.48, .17, 1.14, .17)
