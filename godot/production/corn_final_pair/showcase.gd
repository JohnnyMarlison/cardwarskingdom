# gdlint: disable=max-line-length
extends Node2D
const Dan = preload("res://production/archer_dan/dan_rig.gd")
const Knight = preload("res://production/corn_quadrupeds/knight.gd")
const Centaur = preload("res://production/corn_quadrupeds/cornataur.gd")
const Ronin = preload("res://production/corn_final_pair/ronin.gd")
const Giant = preload("res://production/corn_final_pair/giant.gd")
var actors: Array[Node2D] = []
var dan: Node2D
var knight: Node2D
var centaur: Node2D
var ronin: Node2D
var giant: Node2D
var status: Label
var outlines := false
var silhouettes := false
var dan_guide: Node2D


func _ready() -> void:
	dan = Dan.new()
	add_actor(dan, Vector2(-5, 270), 0.36)
	dan_guide = preload("res://production/corn_final_pair/dan_guide.gd").new()
	dan_guide.rig = dan
	dan_guide.visible = false
	dan.rig_root.add_child(dan_guide)
	knight = Knight.new()
	add_actor(knight, Vector2(345,525), 0.55)
	centaur = Centaur.new()
	add_actor(centaur, Vector2(590,525), 0.55)
	ronin = Ronin.new()
	add_actor(ronin, Vector2(825,525), 0.75)
	giant = Giant.new()
	add_actor(giant, Vector2(1045,525), 0.65)
	giant.scale.x = -0.65
	add_label("CORN FACTION  /  FIVE CREATURE LAB", Vector2(30, 17), 24, Color("f6dc9e"))
	add_label("ОБЩАЯ ЛИНИЯ ЗЕМЛИ  •  МАСШТАБ УСЛОВНЫЙ, НЕ ИГРОВОЙ", Vector2(30, 53), 14, Color("b4c99c"))
	for i in 5:
		add_label(["ARCHER DAN", "HUSKER KNIGHT", "CORNATAUR", "CORN RONIN", "HUSKER GIANT"][i], Vector2([60,265,524,760,1013][i], 548), 13, Color("ecdbad"))
	add_label("Прототипы: художественные ассеты и реальные размеры не утверждены", Vector2(30, 675), 13, Color("a9c29e"))
	status = add_label("", Vector2(780, 625), 14, Color("d4dbb6"))
	make_button("Ожидание", 30, func(): action("idle"))
	make_button("Двойной", 150, func(): action("double"))
	make_button("Перекрёстный", 270, func(): action("cross"))
	make_button("Блок", 390, func(): action("guard"))
	make_button("Тяжёлый", 510, func(): action("heavy"))
	make_button("Суставы", 630, toggle_skeleton)
	make_button("Силуэты", 750, toggle_silhouette)
	if "--five-capture" in OS.get_cmdline_user_args():
		capture.call_deferred()


func add_actor(actor: Node2D, pos: Vector2, factor: float) -> void:
	actor.position = pos
	actor.scale = Vector2.ONE * factor
	add_child(actor)
	actors.append(actor)


func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("17261d"))
	draw_rect(Rect2(0,525,1280,195),Color("2a3729"))
	draw_line(Vector2(20,525),Vector2(1260,525),Color("d0bd83"),2,true)


func add_label(value: String, pos: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func make_button(value: String, x: float, callback: Callable) -> void:
	var b := Button.new()
	b.text = value
	b.position = Vector2(x, 595)
	b.size = Vector2(115, 32)
	b.pressed.connect(callback)
	add_child(b)


func action(name: String) -> void:
	ronin.play(name if name in ["double", "cross", "guard"] else "idle")
	giant.play("heavy" if name == "heavy" else "idle")
	status.text = "СОСТОЯНИЕ: " + name.to_upper()


func toggle_skeleton() -> void:
	outlines = not outlines
	dan_guide.visible = outlines
	knight.skeleton = outlines
	centaur.skeleton = outlines
	ronin.skeleton = outlines
	giant.skeleton = outlines
	status.text = "СУСТАВЫ: СХЕМЫ, НЕ SKELETON2D" if outlines else "СУСТАВЫ: ВЫКЛ"


func toggle_silhouette() -> void:
	silhouettes = not silhouettes
	for actor in actors:
		actor.modulate = Color("080c09") if silhouettes else Color.WHITE


func capture() -> void:
	await get_tree().create_timer(0.8).timeout
	await snapshot("all_five")
	toggle_silhouette()
	await get_tree().create_timer(0.2).timeout
	await snapshot("silhouettes")
	toggle_silhouette()
	toggle_skeleton()
	await get_tree().create_timer(0.2).timeout
	await snapshot("joint_guides")
	toggle_skeleton()
	for kind in ["double", "cross", "heavy"]:
		action(kind)
		for i in 7:
			await get_tree().create_timer(0.14).timeout
			await snapshot("%s_%02d" % [kind,i])
	action("guard")
	await get_tree().create_timer(0.2).timeout
	await snapshot("guard")
	print("FIVE_CAPTURE_OK")
	get_tree().quit()


func snapshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://production/corn_final_pair/previews/" + name + ".png")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		get_tree().change_scene_to_file("res://production/corn_lab/launcher.tscn")
