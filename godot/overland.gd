extends SubViewport
## Orthographic diorama. Stretch depth to keep projected ground squares aligned with input.
const DEPTH = 1.25
const PALETTE = ["74904c", "de83a6", "3e704d", "564974", "bc9255", "26597a"]
# Цвета фракций-хозяев (совпадают с atlas.COLORS[0..3]).
const OWNER = ["abc35a", "e3a1ad", "579781", "7962a0"]
const ROOFS = ["aa3830", "953572", "314d46", "346799"]
const BARK = "593830"
const IVORY = "ffdfa1"
const STEEL = "495066"
var camera := Camera3D.new()
var batches := [[], [], [], []]
var sentries: Dictionary = {}
var origin := Vector3.ZERO


func _lighting(extent: Vector2) -> void:
	size = Vector2i(extent)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var quality := preload("res://harvest.gd").quality
	msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("131829")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff2ee")
	env.ambient_light_energy = .55
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation.x = -asin(.8)
	add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1, -.65, 0)
	sun.light_energy = .78
	sun.shadow_enabled = quality > 0
	sun.directional_shadow_max_distance = 80
	add_child(sun)


func setup(trip, extent: Vector2, board) -> void:
	_lighting(extent)
	for i in trip.state.seen:
		var c: Vector2i = trip.cell(i)
		origin = Vector3(c.x + .5, 0, (c.y + .5) * DEPTH)
		terrain(trip, i)
		if i in trip.state.guards and i != trip.state.bot:
			var key: String = trip.state.guards[i][0]
			var unit := preload("res://puppet.gd").new()
			add_child(unit)
			unit.assemble(
				board,
				{
					"uid": i,
					"key": key,
					"suit": key[0],
					"expedition": key in preload("res://grimoire.gd").BOOK,
					"mini": true
				}
			)
			unit.set_physics_process(false)
			unit.position = origin + Vector3(.235, .07, .42)
			unit.rotation_degrees = Vector3(-18, -22, 0)
			unit.scale = Vector3.ONE * .29
			sentries[i] = unit
	_flush()


func _flush() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0
	cone.radial_segments = 8
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 5
	var drum := CylinderMesh.new()
	drum.radial_segments = 10
	var meshes := [BoxMesh.new(), cone, ball, drum]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	for j in 4:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = meshes[j]
		batch.instance_count = batches[j].size()
		for n in batch.instance_count:
			batch.set_instance_transform(n, batches[j][n][0])
			batch.set_instance_color(n, batches[j][n][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = mat
		add_child(node)
	batches.clear()


func frame(focus: Vector2, zoom: float) -> void:
	camera.size = size.y / zoom
	var bounds := Rect2(focus - Vector2(size) / (zoom * 2), Vector2(size) / zoom).grow(1)
	for unit in sentries.values():
		unit.visible = bounds.has_point(Vector2(unit.position.x, unit.position.z / DEPTH))
	camera.position = Vector3(focus.x, 32, focus.y * DEPTH + 24)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _punch(c: Color) -> Color:
	# Чат батча (п.8): +28% насыщенности, +4% яркости — «не насыщенные» объекты.
	var mx: float = maxf(c.r, maxf(c.g, c.b))
	var mn: float = minf(c.r, minf(c.g, c.b))
	var delta: float = mx - mn
	if delta <= 0.0:
		return Color(minf(1.0, c.r * 1.04), minf(1.0, c.g * 1.04), minf(1.0, c.b * 1.04), c.a)
	var h: float
	if mx == c.r:
		h = fmod((c.g - c.b) / delta, 6.0)
	elif mx == c.g:
		h = (c.b - c.r) / delta + 2.0
	else:
		h = (c.r - c.g) / delta + 4.0
	h /= 6.0
	if h < 0.0:
		h += 1.0
	var s: float = minf(1.0, (delta / mx) * 1.28)
	var v: float = minf(1.0, mx * 1.04)
	return Color.from_hsv(h, s, v, c.a)


func part(kind: int, hue, x, y, z, w, h, d) -> void:
	var dims := Vector3(w, h if kind == 0 else h * .5, d)
	batches[kind].append(
		[Transform3D(Basis.from_scale(dims), origin + Vector3(x, y, z)), _punch(Color(hue))]
	)


func _border(p: Vector2i, gate: bool) -> void:
	var horizontal := absi(p.x) == 11
	var along := p.y if horizontal else p.x
	if absi(p.x) > 11 or absi(p.y) > 11:
		var h := .54 + .31 * sin(p.x * .78 + p.y * .53) + .21 * cos(p.y * 1.73)
		h = maxf(.34, h)
		part(1, "544c62", -.11, h * .45, .06, 1.12, h, 1.24)
		part(1, "918598", .19, h * .58, -.14, .83, h * 1.16, .94)
		if h > .64:
			part(1, "fff5e2", .19, h * .999, -.14, .26, h * .36, .294)
		part(2, "68606e", .32, .1, .32, .35, .36, .36)
		return
	# The four channels meet at the corners of the central island.
	if absi(along) < 11:
		for side in [-1, 1]:
			var shore := float(side) * .462
			part(
				0,
				"8a775f",
				shore if horizontal else 0,
				.015,
				0 if horizontal else shore * DEPTH,
				.095 if horizontal else 1,
				.065,
				DEPTH if horizontal else .12
			)
	if gate:
		for j in range(-3, 4):
			var t := j * .15
			part(
				0,
				"b17547" if j % 2 else "d89358",
				t if horizontal else 0,
				.052,
				0 if horizontal else t * DEPTH,
				.139 if horizontal else .63,
				.083,
				.79 if horizontal else .171
			)
		for j in [-1, 1]:
			for k in [-1, 1]:
				part(3, BARK, j * .31, .127, k * .39, .089, .284, .089)
		return
	for j in 3:
		var x := .25 * sin(along * 2.37 + j * 4.22)
		part(2, "61bfc4" if j % 2 else "88ded9", x, .013, (j - 1) * .32, .22, .021, .048)


func _shadow(x: float, z: float, w: float, d: float, ground: Color) -> void:
	# A subtle baked contact shadow, batched with the rest of the visible cell.
	part(3, ground.darkened(.48), x, .009, z, w, .012, d)


func _surface_details(trip, id: int, zone: int, ground: Color) -> void:
	# Stable coordinate hash: cosmetic only, independent of the gameplay RNG.
	for j in 3:
		var h := posmod(id * 103 + j * 257, 997)
		var x := float(h % 79) / 100.0 - .39
		var z := float((h / 79) % 63) / 100.0 - .31
		var tone := ground.lightened(.045) if h % 2 == 0 else ground.darkened(.045)
		part(0, tone, x, .004, z, .11 + float(h % 3) * .035, .008, .09)
	# Only blend towards explored neighbours; never sample a hidden biome.
	var c: Vector2i = trip.cell(id)
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n: Vector2i = c + d
		if n.x < 0 or n.y < 0 or n.x >= trip.W or n.y >= trip.W:
			continue
		var other: int = n.x + n.y * trip.W
		if other not in trip.state.seen or trip.zone(other) == zone:
			continue
		var tint := ground.lerp(Color(PALETTE[trip.zone(other)]), .22)
		for j in 4:
			var pos := (float(j) - 1.5) * .25
			var inset := .035 + float(posmod(id * 13 + j * 17, 5)) * .012
			var x := float(d.x) * (.5 - inset) if d.x else pos
			var z := float(d.y) * (.5 - inset) * DEPTH if d.y else pos * DEPTH
			part(0, tint, x, .006, z, .12 if d.x else .26, .012, .31 if d.x else .15)

	# Soften known diagonal contacts, including isolated patches and inner corners.
	for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var n: Vector2i = c + d
		if n.x < 0 or n.y < 0 or n.x >= trip.W or n.y >= trip.W:
			continue
		var diagonal: int = n.x + n.y * trip.W
		if diagonal not in trip.state.seen or trip.zone(diagonal) == zone:
			continue
		var tint := ground.lerp(Color(PALETTE[trip.zone(diagonal)]), .14)
		part(0, tint, d.x * .39, .007, d.y * .39 * DEPTH, .2, .012, .22)


func terrain(trip, i: int) -> void:
	var s: Dictionary = trip.state
	var q: int = trip.zone(i)
	var p: Vector2i = trip.cell(i) - trip.cell(trip.MID)
	# Чат батча (п.8): меньше «вымывания» — рельеф сочнее.
	var wash := .055 + .03 * sin(p.x * .56 + p.y * .8) + .02 * cos(p.y * 1.45 - p.x * .45)
	var color := Color(PALETTE[q]).darkened(wash + .06)
	if q == 5 and maxi(absi(p.x), absi(p.y)) > 11:
		color = Color("514c57")
	# Чат 19.12: оформление карты под стиль хозяев — ближайший замок
	# (радиус 6 клеток) тянет землю к цвету фракции его владельца.
	var here: Vector2i = trip.cell(i)
	var best := 7
	var owner := -1
	for ti in s.towns.size():
		# A hidden city must not tint visible terrain or disclose its position.
		if s.towns[ti] not in s.seen:
			continue
		var tc: Vector2i = trip.cell(s.towns[ti])
		var reach: int = maxi(absi(tc.x - here.x), absi(tc.y - here.y))
		if reach < best:
			best = reach
			owner = trip.faction(ti)
	if owner >= 0 and best <= 6:
		color = color.lerp(Color(OWNER[owner]), 0.22 * (1.0 - best / 7.0))
	part(0, color, 0, -.085, 0, 1, .17, DEPTH)
	_surface_details(trip, i, q, color)
	if i in s.sites or i in s.guards or i in s.walls:
		_shadow(0, 0, .62, .52, color)
	# Чат 19.12: объекты на карте — деревья, камни и кусты на открытых
	# клетках (детерминированно по номеру клетки, без пути/застройки).
	if (
		q != 5
		and i not in s.roads
		and i not in s.walls
		and i not in s.sites
		and i not in trip.GATE
		and i != s.pos
		and i != s.bot
	):
		var roll: int = (i * 7919 + q * 131) % 23
		var hx: float = ((i * 37) % 7 - 3) * .1
		var hz: float = ((i * 53) % 7 - 3) * .11
		var crown: String = ["4d7427", "ba386f", "114936", "487784", "9d5b28", "5f6470"][q]
		if roll == 0 or roll == 9:
			_shadow(hx, hz, .33, .29, color)
			part(3, BARK, hx, .16, hz, .07, .32, .07)
			part(1, crown, hx, .42, hz, .3, .36, .3)
			part(1, crown, hx + .1, .56, hz - .05, .19, .2, .19)
		elif roll == 1:
			_shadow(hx, hz, .28, .24, color)
			part(0, "6d6f78", hx, .07, hz, .22, .14, .19)
			part(0, "878a94", hx + .1, .05, hz + .07, .12, .1, .11)
		elif roll == 2 or roll == 14:
			part(2, crown, hx, .07, hz, .24, .14, .22)
			part(2, crown, hx - .1, .05, hz + .08, .13, .1, .13)
		elif roll == 3 and owner >= 0:
			# цветочек хозяина — тематический акцент у замка
			part(2, OWNER[owner], hx, .06, hz, .08, .12, .08)
			part(1, "4d7427", hx, .03, hz, .03, .12, .03)
	if q == 5:
		_border(p, i in trip.GATE)
	elif i in s.roads:
		# Layered, muted roadbed and smaller worn centre; neighbour arms overlap.
		part(3, "796b53", 0, .012, 0, .51, .025, .58)
		part(3, "a38a66", 0, .023, 0, .39, .025, .46)
		for delta in [-56, -55, -54, -1, 1, 54, 55, 56]:
			var other: int = i + delta
			# Never infer an unvisited road or town from the visible side of the edge.
			if other not in s.seen:
				continue
			if other not in s.roads and other not in trip.GATE and other not in s.towns:
				continue
			var dir: Vector2i = trip.cell(other) - trip.cell(i)
			if dir.length_squared() > 2:
				continue
			if dir.x and dir.y:
				var horizontal: int = i + dir.x
				var vertical: int = i + trip.W * dir.y
				if (
					(horizontal in s.seen and horizontal in s.roads)
					or (vertical in s.seen and vertical in s.roads)
				):
					continue
			for j in range(1, 4):
				var t := j / 6.0
				part(3, "796b53", dir.x * t, .012, dir.y * t * DEPTH, .51, .025, .58)
				part(3, "a38a66", dir.x * t, .023, dir.y * t * DEPTH, .39, .025, .46)
				if (i + j) % 3 == 0:
					part(0, "8e795f", dir.x * t + .06, .039, dir.y * t * DEPTH, .08, .012, .07)
	elif q == 0 and (i in s.walls or (i % 7 == 1 and i not in s.sites)):
		for j in 6 if i in s.walls else 3:
			var x: float = (j % 3 - 1) * .28
			var z := .23 if j >= 3 else -.23
			var h := .33 + .045 * ((j + i) % 4) if i in s.walls else .19
			part(0, "547b29", x, h * .5, z, .04, h, .04)
			part(2, "ffbe30", x, h, z, .13, .24, .13)
			for side in [-1, 1]:
				part(1, "7da632", x + .065 * side, h * .54, z, .12, h * .82, .13)
	elif q == 1 and i in s.walls:
		for j in 3:
			var x := j * .29 - .29
			var z := .16 * cos(j * 3.0)
			var h := .4 + .18 * sin(i + j)
			part(3, "d85c86", x, h * .5, z, .39, h, .39)
			part(2, "fff2d7", x, h, z, .43, .19, .43)
			part(2, "bf285a", x, h + .12, z, .15, .16, .15)
		part(3, "fff6eb", 0, .45, 0, .051, .89, .051)
		part(2, "fa417a", 0, .87, 0, .37, .37, .12)
		part(2, "ffefcf", 0, .87, .05, .24, .24, .09)
	elif q == 3 and i in s.walls:
		for j in 4:
			var x := j * .201 - .32
			var h := .53 + .22 * cos(j + i)
			part(1, "74c5df" if j % 2 else "8676ca", x, h * .5, .18 * sin(j + i), .33, h, .37)
	elif q == 2 and i % 4 == 1 and i not in s.sites and i not in s.walls:
		part(2, "246264", 0, .012, 0, .92, .034, .76)
		part(3, "76a747", .21, .034, 0, .31, .02, .28)
		part(2, "ffd8eb", .23, .09, 0, .12, .1, .15)
	elif i in s.walls:
		for j in 3:
			var x := j * .29 - .29
			var z := (.19 if j == 1 else -.14) + .09 * sin(i + j)
			var crown := .82 + .18 * cos(i * 1.32 + j * 2.75)
			part(3, BARK, x, .2, z, .09, .4, .09)
			for k in 3:
				part(
					1,
					["4d7427", "ba386f", "114936", "487784", "9d5b28"][q],
					x,
					.33 + .18 * k * crown,
					z,
					.52 - .09 * k,
					.56 * crown,
					.5 - .09 * k
				)

	else:
		# Sparse low-contrast ground detail, rather than a repeated field of bright dots.
		if i % 3 == 0:
			for j in 2:
				part(
					2,
					color.lightened(.06),
					(i * 7 + j * 13) % 41 * .02 - .4,
					.016,
					(i * 13 + j * 19) % 49 * .02 - .48,
					.055,
					.035,
					.07
				)

	if i in s.sites and (i not in s.taken or s.sites[i] < 3 or s.sites[i] >= 7):
		landmark(s.sites[i], s, i)
	if i in s.towns:
		# Ownership is based on the actual captured-city state, only for known cities.
		var flag := "7096c1" if i in s.taken else "ae5548"
		part(3, BARK, .39, .41, -.29, .035, .82, .035)
		part(0, flag, .48, .72, -.29, .19, .14, .035)
	if i in s.guards:
		_shadow(.235, .42, .48, .4, color)
	if i == s.pos or i == s.bot:
		_shadow(-.14, .34, .52, .38, color)
		if i == s.pos:
			part(3, "c5a458", -.14, .025, .34, .48, .025, .39)
		walker(-.14, .34, "668cb5" if i == s.pos else "a34f46", 1.0)
	for h in s.party:
		if h != s.hero and int(s.party[h].get("pos", -1)) == i and i != s.pos:
			_shadow(-.46, .34, .48, .36, color)
			walker(-.46, .34, "668cb5", .92)


func landmark(k: int, s: Dictionary, i: int) -> void:
	match k:
		0, 4:
			var faction: int = s.factions[s.towns.find(i)] if k == 0 else -1
			var roof: String = ROOFS[faction] if k == 0 else "873445"
			if k == 4:
				for j in 7:
					part(0, STEEL, (j - 3) * .12, .27, 0, .07, .54, .1)
				for d in [-1, 1]:
					part(0, "96352b", 0, .22 + d * .13, 0, .98, .085, .16)
				return
			if faction == 2:
				for tier in 5:
					var w := .96 - .155 * tier
					part(0, "706a49", 0, .08 + tier * .142, -.12, w, .151, w * .8)
					part(0, "344b3c", 0, .145 + tier * .142, -.12, w + .044, .043, w * .8 + .04)
				part(0, "ffbb4f", 0, .621, .035, .12, .148, .04)
				for j in 6:
					part(0, "bf9851", 0, .04 + j * .034, .41 - j * .061, .24, .073 + j * .068, .067)
				return
			for j in 7:
				part(0, IVORY, (j - 3) * .12, .48, .135, .076, .13, .11)
			part(0, "c8a077", 0, .23, -.12, .82, .46, .65)
			for x in [-.31, .31, 0.0]:
				var h := .86 if x == 0 else .54
				part(3, IVORY, x, h * .5, -.2, .32, h, .32)
				match faction:
					0:
						part(2, "ffc333", x, h + .15, -.2, .31, .5, .31)
						for d in [-1, 1]:
							part(1, "6c9936", x + d * .117, h + .095, -.15, .19, .33, .21)
					1:
						part(2, "ff90ad", x, h + .098, -.2, .42, .33, .42)
						part(2, "c9255a", x, h + .28, -.2, .13, .15, .13)
					2:
						part(1, roof, x, h + .11, -.2, .53, .29, .53)
						part(1, "8eae52", x, h + .22, -.2, .41, .19, .41)
					3:
						part(1, "332152", x, h + .23, -.2, .42, .52, .42)
						part(2, "72efff", x, h + .51, -.2, .13, .19, .13)
				part(0, STEEL, x, h - .12, -.04, .06, .14, .04)
			part(0, BARK, 0, .15, .22, .22, .3, .06)
		3:
			part(3, IVORY, 0, .22, 0, .55, .44, .55)
			part(2, "397fa4", 0, .46, 0, .58, .43, .58)
			part(2, "ffe276", 0, .73, 0, .13, .13, .13)
		5:
			part(3, STEEL, 0, .08, 0, .54, .16, .54)
			match s.loot[i]:
				0:
					for j in 12:
						part(
							2,
							"ffc338",
							cos(j * TAU / 12) * .2,
							.4 + sin(j * TAU / 12) * .2,
							0,
							.125,
							.125,
							.125
						)
					part(2, "df234c", 0, .65, 0, .18, .19, .18)
				1:
					part(3, "47cc90", 0, .31, 0, .48, .28, .48)
					part(3, IVORY, 0, .46, 0, .31, .05, .31)
				2:
					part(1, "bc65ff", 0, .43, 0, .44, .59, .44)
					for x in [-.23, .23]:
						part(1, "eeaaff", x, .36, 0, .18, .38, .18)
				3:
					part(0, "365de2", 0, .36, 0, .51, .11, .54)
					for x in [-.12, .12]:
						part(0, IVORY, x, .45, 0, .21, .09, .47)
		6:
			part(0, "99432c", 0, .19, 0, .58, .38, .43)
			for x in [-.2, .2]:
				part(0, "ffcf49", x, .2, 0, .06, .42, .46)
			part(0, IVORY, 0, .21, .23, .11, .11, .05)
		1:
			part(0, BARK, 0, .24, -.1, .72, .48, .59)
			part(1, "bd5233", 0, .64, -.1, 1, .46, .89)
			for j in 3:
				part(3, "804420", -.25 + .145 * j, .12, .29, .154, .24, .154)
				part(3, IVORY, -.25 + .145 * j, .25, .29, .126, .03, .126)
		12:
			# Арена: подиум с колоннами и знаменем.
			part(3, IVORY, 0, .08, 0, .7, .16, .7)
			for j in 6:
				part(3, IVORY, cos(j * TAU / 6) * .3, .3, sin(j * TAU / 6) * .3, .1, .5, .1)
			part(2, "cb2336", 0, .55, 0, .14, .16, .05)
		13:
			# Башня Малрина: шпиль с навершием.
			part(0, STEEL, 0, .3, 0, .3, .6, .3)
			part(2, "5b7fd4", 0, .66, 0, .2, .2, .2)
			part(3, IVORY, 0, .82, 0, .08, .18, .08)
		14:
			# Библиотека: купол.
			part(0, IVORY, 0, .16, 0, .6, .32, .5)
			part(2, "397fa4", 0, .4, 0, .44, .3, .44)
			part(3, "ffe276", 0, .58, 0, .1, .14, .1)
		15:
			# Военная академия: шест с флагом и сундук.
			part(0, BARK, 0, .2, 0, .5, .4, .4)
			part(1, "cb2336", 0, .5, .18, .06, .5, .06)
			part(1, "ffcf49", .13, .7, .18, .2, .16, .03)
			part(0, STEEL, 0, .42, -.15, .3, .16, .16)
		16:
			# Лагерь наёмников: два шатра.
			for x in [-.2, .2]:
				part(0, "6c9936", x, .18, 0, .3, .36, .34)
				part(2, IVORY, x, .4, 0, .16, .12, .16)
			part(0, BARK, 0, .3, -.2, .05, .6, .05)
		17:
			# MQ06: банк существ — каменное хранилище с золотым ободом.
			part(0, "3b2f4a", 0, .16, 0, .7, .32, .7)
			part(0, "c9a227", 0, .34, 0, .76, .06, .76)
			part(3, "6d5a8a", 0, .44, 0, .5, .2, .5)
		18:
			# H20: внешнее жилище — домик с крышей.
			part(0, "8a6a4b", 0, .12, 0, .56, .24, .56)
			part(2, "b5482f", 0, .33, 0, .64, .1, .64)
			part(3, IVORY, 0, .28, .3, .14, .15, .04)
		_:
			part(2, "746260", 0, .13, -.1, .93, .84, .77)
			part(0, "2c2235", 0, .18, .24, .35, .36, .14)
			for x in [-.22, .22]:
				part(0, BARK, x, .19, .32, .08, .38, .08)
			part(0, IVORY, 0, .37, .32, .57, .08, .09)
			var gem: String = [
				"ffffff",
				"bd692d",
				"c0c5dc",
				"ffffff",
				"ffffff",
				"ffffff",
				"ffffff",
				"53cdeb",
				"ffe766",
				"fc4559",
				"ab77ed",
				"ffb31a"
			][k]
			match k:
				7:
					part(2, gem, 0, .61, 0, .36, .38, .36)
					part(3, STEEL, 0, .82, 0, .15, .13, .15)
				2, 11:
					for j in 3:
						part(0, gem, (j - 1) * .14, .61 + .09 * (j % 2), 0, .17, .16, .28)
				_:
					for j in 3:
						part(1, gem, (j - 1) * .14, .63, 0, .2, .33 + .22 * (j % 2), .23)
	if i in s.taken:
		part(2, "65fff4", .35, .5, .12, .15, .15, .15)


func walker(x: float, z: float, coat: String, r: float) -> void:
	var old := origin
	origin += Vector3(x, 0, z)
	for d in [-1, 1]:
		part(3, BARK, d * .09 * r, .14 * r, 0, .12 * r, .28 * r, .14 * r)
		part(2, STEEL, d * .16 * r, .47 * r, 0, .16 * r, .21 * r, .19 * r)
	part(1, coat, 0, .41 * r, 0, .48 * r, .55 * r, .4 * r)
	part(2, IVORY, 0, .68 * r, 0, .28 * r, .3 * r, .29 * r)
	part(2, STEEL, 0, .76 * r, -.03 * r, .35 * r, .25 * r, .35 * r)
	part(0, BARK, .24 * r, .59 * r, 0, .04 * r, 1.18 * r, .04 * r)
	part(0, coat, .43 * r, 1.05 * r, 0, .38 * r, .24 * r, .06 * r)
	part(2, "ffce51", .24 * r, 1.23 * r, 0, .1 * r, .1 * r, .1 * r)
	origin = old
