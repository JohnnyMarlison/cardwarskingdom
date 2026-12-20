# gdlint: disable=max-line-length
extends Node2D
## Cut-out procedural study. Arms are independent nodes and make no game events.
class BladeArm extends Node2D:
	var side := 1
	var trail := 0.0
	var skeleton := false
	var elbow := Vector2(40, 30)
	var hand := Vector2(78, 35)
	var tip := Vector2(178, -35)

	func _draw() -> void:
		var edge := Color("3a3021")
		draw_line(Vector2.ZERO, elbow, edge, 20, true)
		draw_line(elbow, hand, edge, 16, true)
		draw_line(Vector2.ZERO, elbow, Color("bd9136"), 14, true)
		draw_line(elbow, hand, Color("cfaa49"), 10, true)
		draw_circle(elbow, 7, Color("e5c866"))
		draw_circle(hand, 7, Color("4c7037"))
		draw_line(hand - Vector2(8, -4), hand + Vector2(8, 4), Color("664520"), 6, true)
		draw_line(hand, tip, edge, 11, true)
		draw_line(hand, tip, Color("dce6bf"), 6, true)
		draw_line(hand, tip, Color("f8f8d0"), 2, true)
		if trail > 0.0:
			draw_arc(hand, 112, -0.95, -0.16, 22, Color(0.88, 0.98, 0.7, trail * 0.65), 7, true)
		if skeleton:
			draw_polyline(PackedVector2Array([Vector2.ZERO, elbow, hand, tip]), Color("ff65e6"), 3, true)
			for p in [Vector2.ZERO, elbow, hand]:
				draw_circle(p, 5, Color("fff574"))

var left_arm: BladeArm
var right_arm: BladeArm
var torso: Node2D
var mode := "idle"
var elapsed := 0.0
var skeleton := false
var body_lean := 0.0


func _ready() -> void:
	torso = Node2D.new()
	torso.name = "TorsoPivot"
	add_child(torso)
	left_arm = BladeArm.new()
	left_arm.name = "LeftArm"
	left_arm.position = Vector2(-48, -174)
	left_arm.scale.x = -1.0
	torso.add_child(left_arm)
	right_arm = BladeArm.new()
	right_arm.name = "RightArm"
	right_arm.position = Vector2(48, -177)
	torso.add_child(right_arm)
	pose("idle", 0.0)


func play(action: String) -> void:
	mode = action
	elapsed = 0.0


func _process(delta: float) -> void:
	elapsed += delta
	pose(mode, elapsed)


func pose(action: String, t: float) -> void:
	var first := sin(clampf((t - 0.08) / 0.38, 0.0, 1.0) * PI)
	var second := sin(clampf((t - 0.30) / 0.42, 0.0, 1.0) * PI)
	var left := 0.0
	var right := 0.0
	match action:
		"left": left = first
		"right": right = first
		"double":
			left = first
			right = second
		"cross":
			left = first
			right = first * 0.92
		"guard":
			left = 0.55
			right = 0.55
	left_arm.rotation = -0.28 - left * 1.0
	right_arm.rotation = 0.25 + right * 1.15
	left_arm.trail = left
	right_arm.trail = right
	body_lean = (right - left) * 0.08 + sin(t * 2.2) * 0.012
	torso.rotation = body_lean
	torso.position = Vector2(0, -135) - Vector2(0, -135).rotated(body_lean)
	left_arm.skeleton = skeleton
	right_arm.skeleton = skeleton
	left_arm.queue_redraw()
	right_arm.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# Broad planted stance, layered armor and two weapon arms.
	draw_line(Vector2(-20,-65), Vector2(-62,-15), Color("3c3021"), 25, true)
	draw_line(Vector2(20,-65), Vector2(65,-15), Color("3c3021"), 25, true)
	draw_line(Vector2(-20,-65), Vector2(-62,-15), Color("6c8e3d"), 17, true)
	draw_line(Vector2(20,-65), Vector2(65,-15), Color("6c8e3d"), 17, true)
	draw_line(Vector2(-77,-7), Vector2(-49,-7), Color("554120"), 14, true)
	draw_line(Vector2(50,-7), Vector2(80,-7), Color("554120"), 14, true)
	var p := PackedVector2Array([Vector2(-48,-178),Vector2(48,-178),Vector2(55,-116),Vector2(36,-78),Vector2(-38,-78),Vector2(-55,-116)])
	draw_colored_polygon(p, Color("c5a33c"))
	p.append(p[0]); draw_polyline(p, Color("4b381f"), 4, true)
	for y in [-158,-144,-130,-116,-102]:
		draw_line(Vector2(-43,y),Vector2(43,y),Color("7b6528"),3,true)
	draw_colored_polygon(PackedVector2Array([Vector2(-53,-92),Vector2(53,-92),Vector2(67,-58),Vector2(25,-66),Vector2(0,-53),Vector2(-25,-66),Vector2(-67,-58)]),Color("527a36"))
	draw_circle(Vector2(0,-210), 31, Color("dfbf4a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-32,-214),Vector2(-31,-238),Vector2(-16,-252),Vector2(0,-245),Vector2(17,-252),Vector2(31,-238),Vector2(32,-214)]),Color("4d7534"))
	draw_arc(Vector2(0,-221), 40, PI*1.1, PI*1.9, 25, Color("91b45b"), 6, true)
	draw_line(Vector2(-23,-213),Vector2(23,-213),Color("4a351e"),6,true)
	if skeleton:
		draw_polyline(PackedVector2Array([Vector2(-62,-15),Vector2(-20,-65),Vector2(0,-130),Vector2(20,-65),Vector2(65,-15)]), Color("ff65e6"), 3, true)
		draw_line(Vector2(0,-130),Vector2(0,-210),Color("ff65e6"),3,true)
