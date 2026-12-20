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
		draw_line(hand, tip, Color("4a963c"), 6, true)
		draw_line(hand, tip, Color("a5d26a"), 2, true)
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
	# Layered gold kabuto, pointed faceplate and green curling crest.
	draw_colored_polygon(PackedVector2Array([Vector2(-24,-233),Vector2(24,-233),Vector2(28,-195),Vector2(0,-179),Vector2(-28,-195)]), Color("d7ae30"))
	draw_polyline(PackedVector2Array([Vector2(-24,-233),Vector2(-28,-195),Vector2(0,-179),Vector2(28,-195),Vector2(24,-233)]), Color("675020"), 3, true)
	draw_line(Vector2(0,-226),Vector2(0,-187),Color("9c7927"),2,true)
	for side in [-1,1]:
		for y in [-221,-208,-195]:
			draw_line(Vector2(side*24,y),Vector2(side*42,y-4),Color("ad8a27"),9,true)
			draw_line(Vector2(side*24,y-3),Vector2(side*40,y-7),Color("f0d158"),3,true)
		draw_arc(Vector2(side*22,-244), 21, PI*1.05 if side < 0 else PI*1.5, PI*1.5 if side < 0 else PI*1.95, 20, Color("52933e"), 8, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-28,-231),Vector2(-22,-247),Vector2(0,-251),Vector2(22,-247),Vector2(28,-231)]),Color("759443"))
	draw_line(Vector2(-24,-230),Vector2(24,-230),Color("d9b53e"),6,true)
	# Apron scales and voluminous armored thighs.
	draw_colored_polygon(PackedVector2Array([Vector2(-39,-66),Vector2(-58,-62),Vector2(-78,-31),Vector2(-68,-22),Vector2(-48,-27),Vector2(-22,-60)]), Color("8f9b27"))
	draw_colored_polygon(PackedVector2Array([Vector2(39,-66),Vector2(58,-62),Vector2(78,-31),Vector2(68,-22),Vector2(48,-27),Vector2(22,-60)]), Color("8f9b27"))
	draw_colored_polygon(PackedVector2Array([Vector2(-17,-79),Vector2(17,-79),Vector2(28,-37),Vector2(-28,-37)]),Color("e3c33f"))
	for y in [-68,-58,-48]:
		draw_line(Vector2(-20,y),Vector2(20,y),Color("9c7924"),2,true)
	for x in [-10,0,10]:
		draw_line(Vector2(x,-75),Vector2(x,-38),Color("9c7924"),2,true)
	if skeleton:
		draw_polyline(PackedVector2Array([Vector2(-62,-15),Vector2(-20,-65),Vector2(0,-130),Vector2(20,-65),Vector2(65,-15)]), Color("ff65e6"), 3, true)
		draw_line(Vector2(0,-130),Vector2(0,-210),Color("ff65e6"),3,true)
