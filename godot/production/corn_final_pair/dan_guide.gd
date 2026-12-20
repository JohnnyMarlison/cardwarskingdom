extends Node2D
## Approximate joint overlay for the existing cut-out rig; not a Skeleton2D.
var rig: Node2D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not rig or rig.bones.is_empty():
		return
	var shoulder: Vector2 = rig.bones.arm_upper.position
	var elbow: Vector2 = rig.bones.arm_fore.position
	var hand: Vector2 = rig.bones.hand.position + Vector2(484, 385)
	var hip := Vector2(365, 510)
	var neck := Vector2(365, 330)
	draw_polyline(PackedVector2Array([neck, hip, Vector2(300, 690)]), Color("ff65e6"), 5, true)
	draw_line(hip, Vector2(450,690), Color("ff65e6"), 5, true)
	draw_polyline(PackedVector2Array([shoulder, elbow, hand]), Color("ff65e6"), 5, true)
	for point in [shoulder, elbow, hand, hip, neck]:
		draw_circle(point, 8, Color("fff574"))
