# gdlint: disable=max-line-length
extends RefCounted
const Contour = preload("res://contour.gd")
# Waist, shoulder, neck, crown, forward lean and lower hem.
const CUTS = {
	"C01": [.4, .46, .37, .46, .09, .29],
	"C03": [.32, .52, .33, .55, .03, .28],
	"C04": [.49, .39, .34, .49, .05, .42],
	"C05": [.24, .46, .28, .41, .09, .51],
	"C06": [.43, .55, .4, .48, .08, .35],
	"S01": [.44, .43, .31, .44, .05, .48],
	"S02": [.48, .54, .45, .46, .04, .42],
	"S04": [.49, .38, .26, .51, 0, .34],
	"S05": [.33, .51, .34, .46, .03, .39],
	"B01": [.34, .47, .28, .5, .15, .41],
	"B02": [.5, .46, .37, .43, .08, .36],
	"B03": [.41, .59, .34, .44, .17, .31],
	"B04": [.46, .48, .31, .39, .12, .38],
	"I01": [.35, .45, .29, .54, .04, .27],
	"I02": [.31, .46, .33, .49, 0, .42],
	"I03": [.49, .52, .39, .46, .07, .44],
	"I05": [.27, .4, .28, .43, .02, .56],
	"N01": [.5, .47, .36, .5, .08, .41],
	"N02": [.32, .42, .24, .5, .11, .33],
	"N03": [.46, .49, .37, .51, .08, .42]
}


static func dress(
	r, b, body, face, tail, key: String, size: Vector3, hue: String, accent: String
) -> void:
	var v: Array = CUTS[key]
	var skin := Contour.skin(
		key,
		[
			[-0.49, 0, 0, 0],
			[-0.4, v[5], 0.36, 0],
			[-0.19, v[0], 0.48, 0],
			[0.12, v[1], 0.49, v[4] * 0.4],
			[0.35, v[2], 0.37, v[4]],
			[v[3], 0, 0, v[4]]
		]
	)
	b.shape(body, skin, Vector3.ZERO, size, hue)
	var top := Vector3.UP * size.y * 0.41
	var cream := "fff2cf"
	var gold := "ffcc52"
	var dark := "392841"
	for d in [-1, 1]:
		var cheek := Vector3(d * 0.31, 0, 0.12)
		match key:
			"C01":
				b.orb(face, cheek + Vector3.UP * 0.09, Vector3(.25, .53, .19), "a95a32").rotation.z = (
					d * .25
				)
				b.cube(face, Vector3(d * .17, .04, .25), Vector3(.31, .18, .06), dark)
				b.cube(face, Vector3(d * .17, .06, .29), Vector3(.05, .11, .02), "68deea").rotation.z = -.48
			"C03", "C06":
				for n in 4:
					b.orb(
						body,
						Vector3(d * size.x * .29, (n - 1) * .19, -size.z * .34),
						Vector3(.23, .2, .23),
						gold
					)
				if key == "C06":
					r.taper(b, body, top + Vector3(d * .46, .1, 0), Vector3(.34, .34, .38), cream, .01).rotation.z = (
						-d * .5
					)
			"C04", "C05":
				for n in 3:
					b.cube(face, Vector3(d * (.27 + n * .04), -.14, .17), Vector3(.045, .3, .045), gold).rotation.z = (
						d * (.7 + n * .23)
					)
				if key == "C04":
					b.orb(face, Vector3(.1 * d, -.095, .26), Vector3(.24, .11, .12), cream).rotation.z = (
						-d * .2
					)
			"S01", "S05":
				for n in 3:
					b.orb(
						body,
						top + Vector3(d * (.14 + .1 * n), .18 - .04 * n, 0),
						Vector3(.16, .27, .16),
						cream if key == "S01" else gold
					)
			"S02":
				for n in 3:
					b.cube(body, Vector3(d * .55, (n - 1) * .28, -.09), Vector3(.35, .26, .7), cream if n == 1 else "eb4777").rotation.z = (
						-d * .22
					)
			"S04":
				for n in 2:
					b.orb(body, Vector3(d * .56, .18 + n * .2, -.17), Vector3(.25, .63, .26), cream).rotation.z = (
						-d * (.8 + n * .25)
					)
			"B01", "B03":
				for n in 3:
					r.taper(b, face, Vector3(d * (.08 + n * .096), -.15, .205), Vector3(.09, .075 + .018 * n, .11), accent if key == "B01" else cream, 0).rotation.x = PI
			"B02":
				b.orb(face, Vector3(d * .075, -.14, .45), Vector3(.05, .08, .03), dark)
			"B04":
				for n in 3:
					r.taper(b, body, Vector3(.4 * d, .11, -n * .28), Vector3(.24, .29, .25), "f1cd66", 0).rotation.z = (
						-d * .83
					)
			"I01", "I02", "I03", "I05":
				for n in range(1 if key == "I01" else 3):
					r.taper(b, body, Vector3(d * size.x * .38, .29 - n * .16, -.15), Vector3(.18, .34 - .04 * n, .24), cream if n == 1 else "baf9ff", 0).rotation.z = (
						-d * (.52 + n * .53)
					)
				if key == "I05":
					b.orb(face, cheek + Vector3.DOWN * .18, Vector3(.16, .72, .23), cream)
			"N01", "N03":
				b.orb(face, Vector3(.58 * d, 0, .09), Vector3(.41, .58, .08), "e99295")
				if key == "N03":
					r.taper(b, face, Vector3(.23 * d, -.18, .35), Vector3(.14, .31, .14), cream, 0).rotation.x = 1.25
			"N02":
				r.taper(b, face, Vector3(d * .26, .29, 0), Vector3(.29, .25, .25), hue, 0).rotation.z = (
					-d * .24
				)
				b.orb(face, cheek + Vector3.DOWN * .12, Vector3(.28, .22, .17), cream)
	if key == "N02":
		b.orb(tail, Vector3(0, .12, -.63), Vector3(.31, .31, .36), cream)
	if key == "I03":
		b.orb(face, Vector3(0, -.06, .33), Vector3(.15, .15, .36), "ff8940")
