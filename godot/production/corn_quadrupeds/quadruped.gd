# gdlint: disable=max-line-length
extends Node2D
## Shared gait mathematics only. Visual anatomies live in separate subclasses.
## Coordinates are local to the ground line; stance feet remain planted in world space.
const PERIOD := 1.25
const STRIDE := 48.0
const GROUND := 0.0
var clock := 0.0
var mode := "idle"
var elapsed := 0.0
var moving := false
var skeleton := false
var feet: Array[Vector2] = []
var hips: Array[Vector2] = []
var saddle_anchor: Node2D
var weapon_anchor: Node2D
var body_offset := Vector2.ZERO


func _ready() -> void:
	feet.resize(4)
	hips = [Vector2(-92, -132), Vector2(-64, -130), Vector2(57, -132), Vector2(84, -130)]
	saddle_anchor = Node2D.new()
	saddle_anchor.name = "SaddleAnchor"
	add_child(saddle_anchor)
	weapon_anchor = Node2D.new()
	weapon_anchor.name = "WeaponAnchor"
	add_child(weapon_anchor)
	pose(0.0)


func play(action: String) -> void:
	mode = action
	elapsed = 0.0
	moving = action == "walk"


func _process(delta: float) -> void:
	elapsed += delta
	clock += delta
	pose(elapsed)
	queue_redraw()


func pose(t: float) -> void:
	var phase := fposmod(t / PERIOD, 1.0)
	body_offset = Vector2(0, sin(phase * TAU * 2.0) * 2.5 if moving else sin(t * 2.0) * 1.4)
	for i in 4:
		# Walk cycle: stance covers 70%; swing is the remaining 30%.
		var p := fposmod(phase + [0.0, 0.5, 0.25, 0.75][i], 1.0)
		var x := 0.0
		var lift := 0.0
		if moving:
			if p < 0.7:
				x = STRIDE * (0.5 - p / 0.7)
			else:
				var swing := (p - 0.7) / 0.3
				x = STRIDE * (-0.5 + swing)
				lift = sin(swing * PI) * 25.0
		feet[i] = Vector2(hips[i].x + x, GROUND - lift)
	if saddle_anchor:
		saddle_anchor.position = Vector2(-26, -188) + body_offset
	if weapon_anchor:
		weapon_anchor.position = Vector2(52, -278) + body_offset


func limb(index: int, color: Color, width: float, hoof: Color) -> void:
	var hip: Vector2 = hips[index] + body_offset
	var foot: Vector2 = feet[index]
	var knee := hip.lerp(foot, 0.53) + Vector2(-11 if index < 2 else 11, 0)
	draw_line(hip, knee, Color("382c1e"), width + 5, true)
	draw_line(knee, foot + Vector2(0, -5), Color("382c1e"), width + 4, true)
	draw_line(hip, knee, color, width, true)
	draw_line(knee, foot + Vector2(0, -5), color.darkened(0.08), width - 2, true)
	draw_circle(knee, width * 0.38, color.lightened(0.12))
	draw_line(foot + Vector2(-width * 0.48, -4), foot + Vector2(width * 0.48, -4), hoof, 9, true)
	draw_line(hip.lerp(knee, 0.22) + Vector2(-2, 0), hip.lerp(knee, 0.78) + Vector2(-2, 0), color.lightened(0.24), 2, true)


func poly(points: PackedVector2Array, color: Color, outline := Color("382c1e"), width := 3.0) -> void:
	draw_colored_polygon(points, color)
	var edge := points.duplicate()
	edge.append(points[0])
	draw_polyline(edge, outline, width, true)


func spear(origin: Vector2, angle: float, length: float) -> void:
	var tip := origin + Vector2.RIGHT.rotated(angle) * length
	var tail := origin - Vector2.RIGHT.rotated(angle) * 45.0
	draw_line(tail, tip, Color("173d28"), 10, true)
	draw_line(tail, tip, Color("508b45"), 5, true)
	var normal := Vector2.UP.rotated(angle)
	poly(PackedVector2Array([tip + Vector2.RIGHT.rotated(angle) * 25, tip + normal * 10, tip - Vector2.RIGHT.rotated(angle) * 26, tip - normal * 10]), Color("e9b935"))
	draw_line(tip - Vector2.RIGHT.rotated(angle) * 13, tip + Vector2.RIGHT.rotated(angle) * 14, Color("fff0a1"), 2, true)


func shifted(points: Array, offset: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(point + offset)
	return result


func draw_skeleton() -> void:
	if not skeleton:
		return
	for i in 4:
		var hip: Vector2 = hips[i] + body_offset
		var foot: Vector2 = feet[i]
		var knee := hip.lerp(foot, 0.53) + Vector2(-11 if i < 2 else 11, 0)
		draw_polyline(PackedVector2Array([hip, knee, foot]), Color("ff65e6"), 3, true)
		for point in [hip, knee, foot]:
			draw_circle(point, 4, Color("fff574"))
