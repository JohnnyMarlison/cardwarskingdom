# gdlint: disable=max-line-length
extends RefCounted
const INK = "272039"
const GOLD = "ffc029"
const MINT = "66d4c5"
const LEAF = "428545"
const PLUM = "70338e"
const WOOD = "754634"
var b
var rig


func make(r, board, key: String) -> void:
	b = board
	rig = r
	var dog := key in ["C01", "I04", "C02"]
	r.height = .61 if dog else (1.15 if key == "C06" else .98)
	r.gait = "trot" if dog else "march"
	var body = r.joint("spine", Vector3.UP * r.height)
	var face = r.joint("neck", Vector3(0, .29, .52 if dog else .04), 0)
	var back = r.joint("tail", Vector3(0, 0, -.48), 0)
	if key == "C03":
		for j in 11:
			var t := j * .1
			b.orb(
				body,
				Vector3(-t * .88, -.78 * minf(t * 2, 1) + .12 * sin(j), -.6 * t),
				Vector3.ONE * (.68 - .42 * t),
				LEAF if j % 2 else "9cb324"
			)
		b.orb(face, Vector3.ZERO, Vector3(.84, .68, .93), LEAF)
		b.orb(face, Vector3(0, -.04, .34), Vector3(.72, .48, .34), INK)
		for j in 5:
			r.taper(b, face, Vector3((j - 2) * .12, .11, .47), Vector3(.09, .08, .09), "fffbc0", 0).rotation.x = PI
		b.orb(face, Vector3(0, -.24, .35), Vector3(.73, .15, .52), LEAF)
	elif dog:
		beast(key, body, face, back)
	else:
		person(key, body, face)
	for d in [-1, 1]:
		var arm = r.joint("arm" + str(d), Vector3(.34 * d, .01, .06), 0)
		if not dog and key != "C03":
			b.orb(arm, Vector3(.04 * d, -.1, .13), Vector3(.15, .48, .19), LEAF if key[0] == "C" else MINT).rotation.x = -.58
			b.orb(
				arm, Vector3(.05 * d, -.26, .27), Vector3.ONE * .18, GOLD if key[0] == "C" else MINT
			)
			if d == 1:
				gear(key, arm)
	if key in ["C03", "I05"]:
		return
	for j in 4 if dog else 2:
		var leg = r.joint(
			"leg" + str(j),
			Vector3(.18 * (1 if j % 2 else -1), -.14, .32 * (1 if j < 2 else -1) if dog else 0),
			0
		)
		var length: float = r.height - .15
		var tint := WOOD if key == "C02" else (GOLD if key in ["C06", "C01"] else INK)
		b.cube(leg, Vector3(0, -length * .5, 0), Vector3(.14, length, .15), tint)
		b.orb(leg, Vector3(0, -length + .06, .05), Vector3(.23, .16, .34), tint)


func beast(k: String, body, face, back) -> void:
	var tint := GOLD if k == "C01" else (WOOD if k == "C02" else "365665")
	b.orb(body, Vector3.ZERO, Vector3(.89, .77, 1.4), tint)
	b.orb(back, Vector3(0, .12, -.24), Vector3(.16, .21, .73), tint).rotation.x = .65
	for j in [-1, 0, 1] if k == "C01" else [0]:
		var p := Vector3(j * .44, -absf(j) * .16, 0)
		b.orb(face, p, Vector3(.52, .53, .55), tint)
		b.orb(face, p + Vector3(0, -.08, .24), Vector3(.38, .25, .49), tint)
		b.orb(face, p + Vector3(0, -.05, .46), Vector3(.2, .15, .12), INK)
		for d in [-1, 1]:
			rig.taper(b, face, p + Vector3(d * .16, .26, 0), Vector3(.17, .16, .18), tint, 0)
			b.orb(face, p + Vector3(d * .12, .06, .22), Vector3.ONE * .078, INK)
	if k == "I04":
		b.cube(face, Vector3(0, .06, .245), Vector3(.49, .12, .12), "62e5f7")
		for j in 5:
			rig.taper(b, face, Vector3(0, .34, .16 - j * .09), Vector3(.14, .16, .12), PLUM, 0)
		b.orb(face, Vector3(0, -.23, .35), Vector3(.17, .27, .09), "ec627a")
	if k == "C02":
		b.cube(body, Vector3(0, .32, -.1), Vector3(.68, .14, .61), "bb4629")
		b.orb(body, Vector3(0, .68, -.1), Vector3(.48, .74, .48), GOLD)
		rig.taper(b, body, Vector3(0, 1, -.1), Vector3(.57, .18, .57), GOLD, 0)
		b.cube(body, Vector3(.36, .69, 0), Vector3(.055, 1.4, .055), LEAF).rotation.z = -.22
		b.orb(body, Vector3(.51, 1.37, 0), Vector3(.17, .4, .17), GOLD)
		for d in [-1, 1]:
			b.orb(body, Vector3(d * .1, .77, .12), Vector3.ONE * .07, INK)


func person(k: String, body, face) -> void:
	var corn := k[0] == "C"
	var giant := k == "C06"
	var hue := GOLD if corn else MINT
	if giant:
		b.orb(body, Vector3.ZERO, Vector3(1.22, 1.05, .89), "f2e465")
		for d in [-1, 1]:
			b.orb(face, Vector3(.39 * d, .39, 0), Vector3(.39, .83, .36), GOLD).rotation.z = (
				-d * .42
			)
			rig.taper(b, face, Vector3(.52 * d, .76, 0), Vector3(.33, .16, .31), "fc8969", 0).rotation.z = (
				-d * .42
			)
			b.orb(face, Vector3(.4 * d, .41, .18), Vector3.ONE * .11, INK)
		for j in 7:
			b.orb(body, Vector3((j - 3) * .13, .41, .19), Vector3(.24, .36, .35), LEAF).rotation.z = (
				(j - 3) * .44
			)
		b.orb(body, Vector3(0, -.16, .415), Vector3(.34, .054, .06), INK)
		return
	rig.taper(
		b,
		body,
		Vector3(0, -.2, 0),
		Vector3(.84 if k == "I05" else .56, .65 if k == "I05" else .39, .56),
		LEAF if corn else PLUM,
		.27
	)
	b.orb(face, Vector3.ZERO, Vector3(.57, .66, .55), hue if k != "I05" else INK)
	for d in [-1, 1]:
		b.orb(
			face,
			Vector3(.12 * d, .01, .25),
			Vector3(.065, .12, .06),
			INK if k != "I05" else "79e9ff"
		)
		if not corn:
			rig.taper(b, face, Vector3(.28 * d, .09, 0), Vector3(.16, .16, .19), hue, 0).rotation.z = (
				-d * .93
			)
	match k:
		"I05":
			rig.taper(b, face, Vector3(0, .16, -.1), Vector3(.8, .41, .69), "422460", 0)
			for d in [-1, 1]:
				b.cube(body, Vector3(.14 * d, -.06, .45), Vector3(.32, .37, .09), "225d80").rotation.y = (
					d * .43
				)
		"I03":
			for y in [.28, .35, .42]:
				b.cube(
					face,
					Vector3(0, y, 0),
					Vector3(.64, .07, .53),
					"fff1c4" if y == .35 else "873659"
				)
			b.cube(body, Vector3(0, -.18, .29), Vector3(.56, .54, .14), "dc663b")
			for d in [-1, 1]:
				b.cube(body, Vector3(0, -.18, .38), Vector3(.06, .72, .04), GOLD).rotation.z = (
					d * .76
				)
		"I02", "C04":
			rig.taper(b, face, Vector3(0, .36, 0), Vector3(.67, .29, .67), LEAF if corn else "35416a", 0).rotation.z = .35
			b.orb(face, Vector3(.21, .55, 0), Vector3(.12, .49, .13), GOLD).rotation.z = -.38


func gear(k: String, arm) -> void:
	match k:
		"C06":
			b.cube(arm, Vector3(.26, -.08, .32), Vector3(.12, .85, .12), LEAF)
			b.orb(arm, Vector3(.26, .48, .32), Vector3(.38, .8, .38), GOLD)
			for j in 4:
				b.orb(arm, Vector3(.26, .24 + j * .14, .32), Vector3(.39, .045, .39), "c68027")
		"I01":
			rig.taper(b, arm, Vector3(0, -.15, .47), Vector3(.4, .58, .4), "322954", .5).rotation.x = (
				PI / 2
			)
			b.orb(arm, Vector3(0, -.15, 1.02), Vector3(.31, .31, .28), "43dfcf")
		"I02", "C04":
			for d in [-1, 1]:
				b.cube(arm, Vector3(.11, d * .27, .36), Vector3(.06, .64, .06), LEAF if k == "C04" else WOOD).rotation.z = (
					d * .42
				)
			b.cube(arm, Vector3(-.02, 0, .36), Vector3(.015, 1.1, .015), "fff4c2")
