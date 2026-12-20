# gdlint: disable=max-line-length
extends Node2D
## Two distinct head nodes, independently posed; visuals only.
class Head extends Node2D:
	var blink := 1.0
	var expression := 0.0
	var skeleton := false

	func _draw() -> void:
		var outline := Color("6e702f")
		var p := PackedVector2Array([Vector2(-25,0),Vector2(-28,-60),Vector2(-19,-102),Vector2(0,-135),Vector2(20,-102),Vector2(29,-60),Vector2(25,0)])
		draw_colored_polygon(p, Color("e1e889"))
		p.append(p[0]); draw_polyline(p, outline, 3, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-20,-100),Vector2(0,-135),Vector2(20,-100),Vector2(24,-83),Vector2(-24,-83)]), Color("dc9771"))
		draw_line(Vector2(-18,-103),Vector2(18,-88),Color("b7644a"),2,true)
		draw_line(Vector2(18,-103),Vector2(-18,-88),Color("b7644a"),2,true)
		draw_line(Vector2(-14,-58),Vector2(-3,-58),Color("645a31"),maxf(2.0,blink*6.0),true)
		draw_line(Vector2(5,-58),Vector2(16,-58),Color("645a31"),maxf(2.0,blink*6.0),true)
		draw_arc(Vector2(1,-39), 10, 0.2 + expression * 0.4, PI - 0.2 - expression * 0.4, 14, Color("7d683c"), 3, true)
		if skeleton:
			draw_line(Vector2.ZERO,Vector2(0,-100),Color("ff65e6"),3,true)
			draw_circle(Vector2.ZERO,5,Color("fff574"))

var left_head: Head
var right_head: Head
var mode := "idle"
var elapsed := 0.0
var skeleton := false
var club_angle := -0.65
var impact := 0.0
var weight := 0.0


func _ready() -> void:
	left_head = Head.new()
	left_head.name = "LeftHead"
	left_head.position = Vector2(-65,-226)
	add_child(left_head)
	right_head = Head.new()
	right_head.name = "RightHead"
	right_head.position = Vector2(65,-226)
	add_child(right_head)
	pose("idle", 0.0)


func play(action: String) -> void:
	mode = action
	elapsed = 0.0


func _process(delta: float) -> void:
	elapsed += delta
	pose(mode, elapsed)


func pose(action: String, t: float) -> void:
	var strike := sin(clampf((t-0.2)/0.85,0.0,1.0)*PI) if action == "heavy" else 0.0
	weight = strike
	club_angle = -0.65 + strike * 1.0
	impact = maxf(0.0, 1.0 - absf(t-0.75)/0.16) if action == "heavy" else 0.0
	left_head.rotation = sin(t * 2.1) * 0.035 - strike * 0.09
	right_head.rotation = sin(t * 1.7 + 1.5) * 0.05 + strike * 0.12
	left_head.blink = 0.1 if fposmod(t, 3.1) < 0.12 else 1.0
	right_head.blink = 0.1 if fposmod(t + 1.3, 4.3) < 0.12 else 1.0
	left_head.expression = strike * 0.5
	right_head.expression = strike
	left_head.skeleton = skeleton
	right_head.skeleton = skeleton
	left_head.queue_redraw()
	right_head.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var outline := Color("76763d")
	var limb := Color("dce48a")
	for pair in [[Vector2(-55,-85),Vector2(-85,-8)],[Vector2(55,-85),Vector2(85,-8)],[Vector2(-110,-195),Vector2(-165,-125)],[Vector2(110,-195),Vector2(157,-154)]]:
		draw_line(pair[0],pair[1],outline,13,true)
		draw_line(pair[0],pair[1],limb,9,true)
	draw_line(Vector2(-97,-5),Vector2(-73,-5),outline,9,true)
	draw_line(Vector2(73,-5),Vector2(97,-5),outline,9,true)
	# Large round, non-humanoid body with a central smile.
	draw_circle(Vector2(0,-167),112,outline)
	draw_circle(Vector2(0,-170),108,Color("e1e98d"))
	draw_arc(Vector2(0,-143),49,0.2,PI-0.2,30,Color("8f803c"),4,true)
	for i in 8:
		var x := -98 + i * 28
		var leaf := PackedVector2Array([Vector2(x-12,-229),Vector2(x,-262-absf(sin(i*1.7))*15),Vector2(x+17,-225)])
		draw_colored_polygon(leaf,Color("477b36") if i % 2 == 0 else Color("609443"))
	# Heavy club: delayed shaft rotation and oversized corn head.
	var hand := Vector2(-165,-125)
	var dir := Vector2(-1,0).rotated(club_angle)
	var tip := hand + dir * 105
	draw_line(hand, tip, Color("5c7734"), 20, true)
	draw_line(hand, tip, Color("a8be55"), 11, true)
	draw_circle(tip,42,Color("618b3e"))
	draw_circle(tip,35,Color("ebcf58"))
	for y in [-18,-6,6,18]:
		draw_line(tip+Vector2(-27,y),tip+Vector2(27,y),Color("b89936"),2,true)
	for x in [-18,-6,6,18]:
		draw_line(tip+Vector2(x,-27),tip+Vector2(x,27),Color("b89936"),2,true)
	if impact > 0.0:
		draw_arc(Vector2(-112,-3), 24+impact*72, PI, TAU, 30, Color(0.9,0.8,0.5,impact), 5, true)
	if skeleton:
		draw_polyline(PackedVector2Array([Vector2(-85,-8),Vector2(-55,-85),Vector2(0,-167),Vector2(55,-85),Vector2(85,-8)]),Color("ff65e6"),3,true)
		draw_line(Vector2(-165,-125),Vector2(-110,-195),Color("ff65e6"),3,true)
		draw_line(Vector2(110,-195),Vector2(157,-154),Color("ff65e6"),3,true)
