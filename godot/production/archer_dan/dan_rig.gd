extends Node2D
signal projectile_released(position: Vector2, direction: Vector2)
## Cut-out 2D puppet. All coordinates are in the source SVG's 768-square space.
## This is an explicit node rig with two-bone IK, not a skinned Skeleton2D mesh.
const PART_PATH := "res://production/archer_dan/parts/"
const PARTS := [
	"quiver", "leg_back", "leg_front", "bow_arm", "body", "head", "hat", "bow",
	"arm_upper", "arm_fore", "arrow", "hand"
]
const PIVOTS := {
	"leg_back": Vector2(317, 535), "leg_front": Vector2(420, 535),
	"arm_upper": Vector2(300, 380), "arm_fore": Vector2(386, 380),
	"head": Vector2(365, 330), "hat": Vector2(365, 330),
}
var bones: Dictionary = {}
var rig_root: Node2D
var string_line: Line2D
var mode := "idle"
var time := 0.0
var running := true
var release_sent := false


func _ready() -> void:
	rig_root = Node2D.new()
	rig_root.name = "PuppetRoot"
	add_child(rig_root)
	for part in PARTS:
		var pivot: Vector2 = PIVOTS.get(part, Vector2.ZERO)
		var bone := Node2D.new()
		bone.name = part
		bone.position = pivot
		rig_root.add_child(bone)
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.position = -pivot
		sprite.texture = load(PART_PATH + part + ".png")
		bone.add_child(sprite)
		bones[part] = bone
		if part == "bow":
			string_line = Line2D.new()
			string_line.name = "Bowstring"
			string_line.width = 3.0
			string_line.default_color = Color("ead3a4")
			rig_root.add_child(string_line)
	set_pose("idle", 0.0)


func play_animation(name: String) -> void:
	if name not in ["idle", "walk", "attack", "hurt"]:
		return
	mode = name
	time = 0.0
	release_sent = false
	running = true
	set_pose(mode, 0.0)


func _process(delta: float) -> void:
	if not running or rig_root == null:
		return
	time += delta
	var duration := 2.4 if mode == "idle" else 1.0
	if mode == "attack":
		duration = 0.96
	elif mode == "hurt":
		duration = 0.26
	if mode == "attack" and not release_sent and time >= duration * 0.67:
		release_sent = true
		projectile_released.emit(
			rig_root.to_global(Vector2(560, 385)),
			Vector2.RIGHT.rotated(rig_root.global_rotation)
		)
	if mode in ["attack", "hurt"] and time >= duration:
		play_animation("idle")
		return
	set_pose(mode, fmod(time / duration, 1.0))


func set_pose(name: String, t: float) -> void:
	var breath := sin(t * TAU) * 2.0 if name == "idle" else 0.0
	var draw := 0.0
	var flight := 0.0
	var tilt := 0.0
	var leg := 0.0
	var released := false
	var head_angle := sin(t * TAU) * 2.0 if name == "idle" else 0.0
	if name == "attack":
		if t < 0.55:
			draw = t / 0.55 * 110.0
		elif t < 0.67:
			draw = 110.0
		else:
			flight = (t - 0.67) * 1500.0
			released = true
		if released:
			tilt = -3.0 * maxf(0.0, 1.0 - (t - 0.67) / 0.2)
		else:
			tilt = -2.2 * draw / 110.0
	elif name == "hurt":
		tilt = -8.0 * sin(t * PI)
		breath = 5.0 * sin(t * PI)
	elif name == "walk":
		leg = 13.0 * sin(t * TAU)
		breath = -3.0 * absf(sin(t * TAU))
	# Rotate the complete puppet about its centre rather than the scene origin.
	var center := Vector2(365, 500)
	rig_root.rotation = deg_to_rad(tilt)
	rig_root.position = center - center.rotated(rig_root.rotation) + Vector2(0, breath)
	bones.leg_back.rotation = deg_to_rad(leg)
	bones.leg_front.rotation = deg_to_rad(-leg)
	bones.head.rotation = deg_to_rad(head_angle)
	bones.hat.rotation = deg_to_rad(head_angle)
	var target := Vector2(480.0 - draw, 385)
	var shoulder := Vector2(300, 380)
	var offset := target - shoulder
	var distance := clampf(offset.length(), 1.0, 183.99)
	var cosine := (86.0 * 86.0 + distance * distance - 98.0 * 98.0) / (2.0 * 86.0 * distance)
	var angle := offset.angle() + acos(clampf(cosine, -1.0, 1.0))
	var elbow := shoulder + Vector2.RIGHT.rotated(angle) * 86.0
	bones.arm_upper.rotation = angle
	bones.arm_fore.position = elbow
	bones.arm_fore.rotation = (target - elbow).angle()
	bones.hand.position = target - Vector2(484, 385)
	var arrow_start := Vector2(370, 385) if released else target
	bones.arrow.position = arrow_start - Vector2(484, 385) + Vector2(flight, 0)
	var nock := Vector2(575, 385) if released else target
	string_line.points = PackedVector2Array([Vector2(580, 172), nock, Vector2(569, 592)])
