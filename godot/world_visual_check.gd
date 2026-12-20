extends RefCounted
## Isolated functional checks for fog secrecy and deterministic rendering inputs.
const Fog = preload("res://adventure/fog.gd")
const Trip = preload("res://journey.gd")
const World = preload("res://overland.gd")


static func run() -> bool:
	var seen := {5: true, 6: true, 9: true}
	seed(84521)
	var expected := randi()
	seed(84521)
	var mask := Fog.make_image(seen, 4)
	var again := Fog.make_image(seen, 4)
	if mask.get_data() != again.get_data():
		return false
	for y in 4:
		for x in 4:
			if x + y * 4 in seen:
				continue
			for py in Fog.PIXELS:
				for px in Fog.PIXELS:
					if mask.get_pixel(x * Fog.PIXELS + px, y * Fog.PIXELS + py).a < 1.0:
						return false
	# Two worlds differ only in unseen town and road content. Visible geometry
	# must be identical, including diagonal-connection decisions.
	var id := 10 + 27 * Trip.W
	var known := {id: true, id + Trip.W + 1: true}
	var base := {
		"seen": known,
		"towns": [id + 5],
		"factions": [0],
		"roads": {id: true, id + Trip.W + 1: true},
		"walls": {},
		"sites": {},
		"taken": [],
		"pos": -1,
		"bot": -1,
		"party": {},
		"hero": -1,
		"guards": {}
	}
	var other := base.duplicate(true)
	other.towns = [id + 1]
	other.roads[id + 1] = true
	var first := Trip.new()
	var second := Trip.new()
	first.state = base
	second.state = other
	var before := base.duplicate(true)
	var a := World.new()
	var b := World.new()
	a.terrain(first, id)
	b.terrain(second, id)
	var same: bool = a.batches == b.batches and first.state == before
	a.free()
	b.free()
	return same and randi() == expected
