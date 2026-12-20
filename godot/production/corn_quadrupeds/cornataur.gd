# gdlint: disable=max-line-length
extends "res://production/corn_quadrupeds/quadruped.gd"
## One continuous creature: torso emerges from the forebody, no horse head or saddle.
var torso_root: Node2D


func _ready() -> void:
	super._ready()
	torso_root = Node2D.new()
	torso_root.name = "IntegratedTorsoRoot"
	add_child(torso_root)


func _draw() -> void:
	var o := body_offset
	for i in [0, 2]:
		limb(i, Color("577a35"), 23, Color("344327"))
	# Pear-shaped plant body flows into upright torso; no separate mount neck.
	poly(shifted([Vector2(-135,-177),Vector2(-127,-206),Vector2(-87,-225),Vector2(-24,-219),Vector2(20,-228),Vector2(48,-267),Vector2(69,-281),Vector2(90,-261),Vector2(84,-210),Vector2(93,-162),Vector2(64,-129),Vector2(13,-123),Vector2(-96,-128),Vector2(-134,-149)],o), Color("78913c"))
	poly(shifted([Vector2(-124,-193),Vector2(-163,-224),Vector2(-146,-180),Vector2(-120,-161)],o), Color("4c7937"))
	poly(shifted([Vector2(-129,-181),Vector2(-164,-177),Vector2(-132,-159)],o), Color("a8b654"))
	for y in [-201,-182,-163,-145]:
		draw_line(Vector2(-112,y)+o, Vector2(30,y+8)+o, Color("5a7130"), 3, true)
	poly(shifted([Vector2(-105,-213),Vector2(-62,-231),Vector2(-18,-215),Vector2(-56,-196)],o), Color("a3ae4c"))
	for i in [1, 3]:
		limb(i, Color("8ca148"), 22, Color("344327"))
	# A single waist transition and plant shoulder leaves.
	poly(shifted([Vector2(26,-230),Vector2(35,-292),Vector2(48,-322),Vector2(73,-329),Vector2(94,-312),Vector2(97,-269),Vector2(80,-225),Vector2(52,-210)],o), Color("adb954"))
	poly(shifted([Vector2(34,-295),Vector2(4,-326),Vector2(13,-285),Vector2(37,-273)],o), Color("477e3e"))
	poly(shifted([Vector2(86,-296),Vector2(111,-326),Vector2(113,-287),Vector2(91,-273)],o), Color("4d813b"))
	for y in [-299,-287,-275,-263,-251]:
		draw_line(Vector2(47,y)+o, Vector2(84,y+3)+o, Color("e3d477"), 2, true)
	# corn cob head and leaf crown
	poly(shifted([Vector2(48,-320),Vector2(47,-355),Vector2(57,-377),Vector2(70,-388),Vector2(84,-369),Vector2(87,-337),Vector2(78,-319)],o), Color("efca4c"))
	for y in [-365,-355,-345,-335]:
		draw_line(Vector2(52,y)+o, Vector2(83,y)+o, Color("c99229"), 2, true)
	for x in [60,70,79]:
		draw_line(Vector2(x,-370)+o, Vector2(x,-330)+o, Color("c99229"), 2, true)
	poly(shifted([Vector2(48,-329),Vector2(36,-361),Vector2(39,-329),Vector2(54,-316)],o), Color("539043"))
	poly(shifted([Vector2(77,-326),Vector2(95,-361),Vector2(94,-331),Vector2(80,-315)],o), Color("568a3d"))
	var pulse := sin(clampf(elapsed / 1.1, 0.0, 1.0) * PI) if mode in ["attack", "support"] else 0.0
	var hand := Vector2(130 + pulse * 9,-269 + pulse * 17) + o
	draw_line(Vector2(85,-300)+o, Vector2(109,-282)+o, Color("354529"), 15, true)
	draw_line(Vector2(109,-282)+o, hand, Color("354529"), 13, true)
	draw_line(Vector2(85,-300)+o, Vector2(109,-282)+o, Color("aebc61"), 10, true)
	draw_line(Vector2(109,-282)+o, hand, Color("aebc61"), 8, true)
	weapon_anchor.position = hand
	spear(hand, -0.65 + pulse * 0.8 if mode == "support" else -0.24 - pulse * 0.2, 125)
	if mode == "support" and pulse > 0.15:
		draw_arc(Vector2(90, -10), 20 + pulse * 65, PI, TAU, 32, Color(0.6, 0.9, 0.35, pulse * 0.8), 4, true)
	draw_skeleton()
