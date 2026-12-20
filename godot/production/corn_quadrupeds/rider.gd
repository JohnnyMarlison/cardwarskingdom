# gdlint: disable=max-line-length
extends Node2D
## A distinct drawable child of the mount's saddle anchor.
var mount: Node2D
var weapon_anchor: Node2D


func _ready() -> void:
	weapon_anchor = Node2D.new()
	weapon_anchor.name = "RiderWeaponAnchor"
	add_child(weapon_anchor)


func _process(_delta: float) -> void:
	queue_redraw()


func polygon(points: Array, color: Color) -> void:
	var p := PackedVector2Array(points)
	draw_colored_polygon(p, color)
	p.append(p[0])
	draw_polyline(p, Color("382c1e"), 3, true)


func _draw() -> void:
	polygon([Vector2(-22,-17),Vector2(12,-15),Vector2(4,17),Vector2(-14,33),Vector2(-29,29)], Color("dba82e"))
	polygon([Vector2(-20,-83),Vector2(14,-88),Vector2(32,-39),Vector2(17,-10),Vector2(-20,-14),Vector2(-30,-48)], Color("dcae31"))
	polygon([Vector2(-25,-44),Vector2(-43,-52),Vector2(-48,-23),Vector2(-23,-13)], Color("71923b"))
	polygon([Vector2(-20,-90),Vector2(-21,-119),Vector2(-6,-137),Vector2(14,-119),Vector2(16,-91),Vector2(-1,-79)], Color("ecc54a"))
	draw_line(Vector2(-18,-101), Vector2(13,-101), Color("76551e"), 5, true)
	for y in [-67,-57,-47,-37]:
		draw_line(Vector2(-14,y), Vector2(15,y+2), Color("f4d775"), 2, true)
	var thrust := sin(clampf(mount.elapsed / 0.85, 0.0, 1.0) * PI) if mount.mode == "attack" else 0.0
	var hand := Vector2(36 + thrust * 16, -50)
	draw_line(Vector2(11,-72), hand, Color("372b1c"), 16, true)
	draw_line(Vector2(11,-72), hand, Color("d0a038"), 11, true)
	weapon_anchor.position = hand
	var angle := -0.16 - thrust * 0.12
	var dir := Vector2.RIGHT.rotated(angle)
	var tip := hand + dir * (133 + thrust * 18)
	var normal := Vector2.UP.rotated(angle)
	draw_line(hand - dir * 45, tip, Color("173d28"), 10, true)
	draw_line(hand - dir * 45, tip, Color("508b45"), 5, true)
	polygon([tip + dir * 25, tip + normal * 10, tip - dir * 26, tip - normal * 10], Color("e9b935"))
