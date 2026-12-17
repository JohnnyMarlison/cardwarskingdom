extends SubViewport
## Orthographic diorama. Stretch depth to keep projected ground squares aligned with input.
const DEPTH = 1.25
const PALETTE = ["9ea950", "cf8392", "497a59", "a4c9dc", "daae69", "26597a"]
const ROOFS = ["aa3830", "953572", "314d46", "346799"]
const BARK = "593830"
const IVORY = "ffdfa1"
const STEEL = "495066"
var camera := Camera3D.new()
var batches := [[], [], [], []]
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
	sun.shadow_enabled = quality > 0
	sun.directional_shadow_max_distance = 80
	add_child(sun)


func setup(trip, extent: Vector2) -> void:
	_lighting(extent)
	for i in trip.state.seen:
		var c: Vector2i = trip.cell(i)
		origin = Vector3(c.x + .5, 0, (c.y + .5) * DEPTH)
		terrain(trip, i)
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
	camera.position = Vector3(focus.x, 32, focus.y * DEPTH + 24)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func part(kind: int, hue, x, y, z, w, h, d) -> void:
	var dims := Vector3(w, h if kind == 0 else h * .5, d)
	batches[kind].append(
		[Transform3D(Basis.from_scale(dims), origin + Vector3(x, y, z)), Color(hue)]
	)


func terrain(trip, i: int) -> void:
	var s: Dictionary = trip.state
	var q: int = trip.zone(i)
	var color := Color(PALETTE[q]).darkened((i * 31 % 9) * .009)
	part(0, color, 0, -.085, 0, 1, .17, DEPTH)
	if i in s.roads or i in trip.GATE:
		var east: bool = trip.cell(i).y == 27
		part(0, "cfaa7c", 0, .012, 0, 1 if east else .42, .024, .48 if east else DEPTH)
		for j in 4:
			var t := j * .25 - .375
			part(0, "a78367", t if east else .1, .03, .1 if east else t, .14, .03, .1)
	elif q == 0 and (i in s.walls or (i % 7 == 1 and i not in s.sites)):
		for j in 6 if i in s.walls else 3:
			var x: float = (j % 3 - 1) * .28
			var z := .23 if j >= 3 else -.23
			var h := .33 + .045 * ((j + i) % 4) if i in s.walls else .19
			part(0, "547b29", x, h * .5, z, .04, h, .04)
			part(2, "ffbe30", x, h, z, .13, .24, .13)
			for side in [-1, 1]:
				part(1, "7da632", x + .065 * side, h * .54, z, .12, h * .82, .13)
	elif i in s.walls:
		for j in 3:
			var x := j * .29 - .29
			var z := .19 if j == 1 else -.14
			part(3, BARK, x, .2, z, .09, .4, .09)
			for k in 3:
				part(
					1,
					["4d7427", "ba386f", "114936", "487784", "9d5b28"][q],
					x,
					.4 + .16 * k,
					z,
					.5 - .09 * k,
					.5,
					.5 - .09 * k
				)
	elif q == 5:
		if i % 7 < 4:
			part(1, "71677a", 0, .45, 0, 1.12, .95, 1.2)
			part(1, "f4ecda", 0, .83, 0, .31, .27, .34)
		else:
			part(2, "6baabb", 0, .01, 0, .65, .04, .09)
	else:
		for j in 5:
			part(
				2,
				color.lightened(.18),
				(i * 7 + j * 13) % 41 * .02 - .4,
				.025,
				(i * 13 + j * 19) % 49 * .02 - .48,
				.085,
				.07,
				.12
			)
	if i in s.sites and (i not in s.taken or s.sites[i] < 3 or s.sites[i] >= 7):
		landmark(s.sites[i], s, i)
	if i in s.guards:
		walker(.34, .38, "c53b30", .58)
	if i == s.pos or i == s.bot:
		walker(-.14, .34, "00e7de" if i == s.pos else "ff392c", 1.0)


func landmark(k: int, s: Dictionary, i: int) -> void:
	match k:
		0, 4:
			var roof: String = ROOFS[s.factions[s.towns.find(i)]] if k == 0 else "873445"
			part(0, "c8a077", 0, .23, -.12, .82, .46, .65)
			for x in [-.31, .31, 0.0]:
				var h := .86 if x == 0 else .54
				part(3, IVORY, x, h * .5, -.2, .32, h, .32)
				part(1, roof, x, h + .18, -.2, .43, .41, .43)
				part(0, STEEL, x, h - .12, -.04, .06, .14, .04)
			part(0, BARK, 0, .15, .22, .22, .3, .06)
		3:
			part(3, IVORY, 0, .22, 0, .55, .44, .55)
			part(2, "397fa4", 0, .46, 0, .58, .43, .58)
			part(2, "ffe276", 0, .73, 0, .13, .13, .13)
		5:
			part(3, STEEL, 0, .08, 0, .54, .16, .54)
			part(1, "bc65ff", 0, .43, 0, .44, .59, .44)
		6:
			part(0, "99432c", 0, .19, 0, .58, .38, .43)
			for x in [-.2, .2]:
				part(0, "ffcf49", x, .2, 0, .06, .42, .46)
			part(0, IVORY, 0, .21, .23, .11, .11, .05)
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
			part(1, gem, 0, .64, 0, .3, .32, .3)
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
