# gdlint: disable=max-line-length
extends Node2D
const Knight = preload("res://production/corn_quadrupeds/knight.gd")
const Centaur = preload("res://production/corn_quadrupeds/cornataur.gd")
const Dan = preload("res://production/archer_dan/dan_rig.gd")
var knight: Node2D
var centaur: Node2D
var dan: Node2D
var label: Label


func _ready() -> void:
	knight = Knight.new()
	knight.position = Vector2(550, 585)
	knight.scale = Vector2.ONE * 1.02
	add_child(knight)
	centaur = Centaur.new()
	centaur.position = Vector2(920, 585)
	centaur.scale = Vector2.ONE * 1.02
	add_child(centaur)
	dan = Dan.new()
	dan.position = Vector2(-110, 125)
	dan.scale = Vector2.ONE * 0.65
	add_child(dan)
	add_label("CORN CREATURE LAB  /  QUADRUPED STUDY", Vector2(35, 20), 26, Color("f7d894"))
	add_label("ARCHER DAN", Vector2(132, 615), 16, Color("d7e5b8"))
	add_label("HUSKER KNIGHT", Vector2(464, 615), 16, Color("f0d396"))
	add_label("CORNATAUR", Vector2(857, 615), 16, Color("d7e5b8"))
	add_label("ПРОТОТИП  •  отдельный всадник / цельная анатомия", Vector2(35, 660), 15, Color("b6c9aa"))
	label = add_label("", Vector2(775, 665), 14, Color("f2d794"))
	make_button("Ожидание", 30, func(): action("idle"))
	make_button("Шаг", 155, func(): action("walk"))
	make_button("Удар", 280, func(): action("attack"))
	make_button("Поддержка", 405, func(): action("support"))
	if "--quad-capture" in OS.get_cmdline_user_args():
		capture.call_deferred()


func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720), Color("15241c"))
	draw_rect(Rect2(0,585,1280,135), Color("303b29"))
	draw_line(Vector2(28,585), Vector2(1252,585), Color("bba46e"), 2, true)
	for x in [200, 550, 920]:
		draw_arc(Vector2(x,585), 110, 0, PI, 32, Color("72805c"), 1, true)


func add_label(value: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func make_button(value: String, x: float, callback: Callable) -> void:
	var b := Button.new()
	b.text = value
	b.position = Vector2(x, 67)
	b.size = Vector2(115, 36)
	b.pressed.connect(callback)
	add_child(b)


func action(name: String) -> void:
	knight.play(name if name != "support" else "idle")
	centaur.play(name)
	dan.play_animation("walk" if name == "walk" else "attack" if name == "attack" else "idle")
	label.text = "СОСТОЯНИЕ: " + name.to_upper()


func capture() -> void:
	action("idle")
	await get_tree().create_timer(0.8).timeout
	await snapshot("comparison")
	action("walk")
	for i in 8:
		await get_tree().create_timer(0.15625).timeout
		await snapshot("walk_%02d" % i)
	action("attack")
	await get_tree().create_timer(0.38).timeout
	await snapshot("attack")
	action("support")
	await get_tree().create_timer(0.48).timeout
	await snapshot("support")
	print("QUADRUPED_CAPTURE_OK")
	get_tree().quit()


func snapshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://production/corn_quadrupeds/previews/" + name + ".png")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		get_tree().change_scene_to_file("res://production/corn_lab/launcher.tscn")
