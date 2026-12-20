extends RefCounted
## An opaque mask for unknown cells, with a ragged fade ONLY over known ground.
## It depends exclusively on explored coordinates, not on hidden game content or RNG.
const PIXELS := 16
const FOG := Color("101925")


static func make_image(seen: Dictionary, width: int) -> Image:
	var image := Image.create(width * PIXELS, width * PIXELS, false, Image.FORMAT_RGBA8)
	image.fill(FOG)
	for id in seen:
		var cell := Vector2i(int(id) % width, int(id) / width)
		if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= width:
			continue
		var left := not _seen(seen, cell + Vector2i.LEFT, width)
		var right := not _seen(seen, cell + Vector2i.RIGHT, width)
		var top := not _seen(seen, cell + Vector2i.UP, width)
		var bottom := not _seen(seen, cell + Vector2i.DOWN, width)
		var corners: Array[Vector2] = []
		for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			if not _seen(seen, cell + d, width):
				corners.append(Vector2(0.0 if d.x < 0 else 1.0, 0.0 if d.y < 0 else 1.0))
		if not left and not right and not top and not bottom and corners.is_empty():
			image.fill_rect(Rect2i(cell * PIXELS, Vector2i.ONE * PIXELS), Color.TRANSPARENT)
			continue
		for py in PIXELS:
			for px in PIXELS:
				var x := (float(px) + .5) / PIXELS
				var y := (float(py) + .5) / PIXELS
				var dist := 2.0
				if left:
					dist = minf(dist, x)
				if right:
					dist = minf(dist, 1.0 - x)
				if top:
					dist = minf(dist, y)
				if bottom:
					dist = minf(dist, 1.0 - y)
				# Round concave corners where only a diagonal neighbour is unknown.
				for corner in corners:
					dist = minf(dist, Vector2(x, y).distance_to(corner))
				# Smooth coordinate-derived undulation, with an opaque inner rim.
				# The rim keeps even bilinear filtering from exposing unseen cells.
				var gx := float(cell.x) + x
				var gy := float(cell.y) + y
				var wave := .045 * sin(gx * 4.7 + gy * 3.1) + .035 * cos(gx * 2.2 - gy * 4.0)
				var alpha := clampf((.52 + wave - dist) / .32, 0.0, 1.0)
				image.set_pixelv(
					cell * PIXELS + Vector2i(px, py), Color(FOG.r, FOG.g, FOG.b, alpha)
				)
	return image


static func _seen(seen: Dictionary, p: Vector2i, width: int) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < width and p.x + p.y * width in seen
