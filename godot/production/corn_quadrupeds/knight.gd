# gdlint: disable=max-line-length
extends "res://production/corn_quadrupeds/quadruped.gd"
## Independent wooden mount + rider. Anchors are maintained in the mount's coordinates.
var mount_root: Node2D
var rider_root: Node2D


func _ready() -> void:
	super._ready()
	mount_root = Node2D.new()
	mount_root.name = "MountRoot"
	add_child(mount_root)
	rider_root = preload("res://production/corn_quadrupeds/rider.gd").new()
	rider_root.mount = self
	rider_root.name = "RiderRoot"
	saddle_anchor.add_child(rider_root)


func _draw() -> void:
	var o := body_offset
	for i in [0, 2]:
		limb(i, Color("90612c"), 23, Color("563821"))
	# horse body and cropped log ends, distinct from the rider
	poly(shifted([Vector2(-136,-193), Vector2(-100,-217), Vector2(45,-216), Vector2(95,-191), Vector2(94,-143), Vector2(45,-122), Vector2(-100,-122), Vector2(-136,-150)], o), Color("a76c2c"))
	for y in [-193, -174, -155, -137]:
		draw_line(Vector2(-115, y) + o, Vector2(69, y + 5) + o, Color("75491f"), 2, true)
	draw_arc(Vector2(-104,-170)+o, 18, -1.5, 1.5, 16, Color("dcaa60"), 2, true)
	poly(shifted([Vector2(41,-200),Vector2(80,-232),Vector2(103,-240),Vector2(123,-199),Vector2(106,-153),Vector2(80,-140)], o), Color("bd8439"))
	poly(shifted([Vector2(79,-238),Vector2(92,-281),Vector2(104,-268),Vector2(111,-289),Vector2(125,-270),Vector2(140,-225),Vector2(132,-207),Vector2(108,-204)], o), Color("a16a2e"))
	poly(shifted([Vector2(114,-222),Vector2(145,-215),Vector2(150,-199),Vector2(132,-190),Vector2(111,-198)], o), Color("7a5029"))
	draw_circle(Vector2(119,-238)+o, 3, Color("221c16"))
	draw_line(Vector2(107,-219)+o, Vector2(141,-211)+o, Color("47301d"), 5, true)
	# separate saddle, strapped to mount
	poly(shifted([Vector2(-65,-216),Vector2(-51,-232),Vector2(6,-232),Vector2(25,-211),Vector2(8,-199),Vector2(-64,-200)], o), Color("533b27"))
	draw_line(Vector2(-53,-205)+o, Vector2(-58,-126)+o, Color("49331f"), 8, true)
	for i in [1, 3]:
		limb(i, Color("bd823a"), 23, Color("563821"))
	draw_skeleton()
