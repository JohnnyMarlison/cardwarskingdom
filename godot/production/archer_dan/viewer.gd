extends Control
## Standalone production lab: run viewer.tscn, never changes a game save.
const Rig = preload("res://production/archer_dan/dan_rig.gd")
var puppet: Node2D
var status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color("211c1d")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var panel := ColorRect.new()
	panel.color = Color("332b25")
	panel.position = Vector2(790, 40)
	panel.size = Vector2(445, 625)
	add_child(panel)
	puppet = Rig.new()
	puppet.position = Vector2(40, 0)
	puppet.scale = Vector2.ONE * 0.94
	add_child(puppet)
	_label("ARCHER DAN", Vector2(825, 68), 31, Color("f1d092"))
	_label("2D PRODUCTION LAB", Vector2(825, 114), 16, Color("b3cc86"))
	_label("Слои • узловой риг • тетива", Vector2(825, 164), 17, Color("f5e8d2"))
	for i in 4:
		var action: String = ["idle", "walk", "attack", "hurt"][i]
		var btn := Button.new()
		btn.name = action.capitalize()
		btn.text = ["Idle / ожидание", "Walk / шаг", "Draw & shoot / выстрел", "Hit / урон"][i]
		btn.position = Vector2(825, 220 + i * 65)
		btn.size = Vector2(362, 48)
		btn.pressed.connect(_play.bind(action))
		add_child(btn)
	status = _label("idle", Vector2(825, 522), 18, Color("b3cc86"))
	_label("Изолированная сцена, не игровая карта", Vector2(825, 566), 14, Color("d5c5ab"))
	if "--dan-capture" in OS.get_cmdline_user_args():
		await _capture()


func _label(text: String, at: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.size = Vector2(390, 40)
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _play(action: String) -> void:
	puppet.play_animation(action)
	status.text = action


func _capture() -> void:
	puppet.running = false
	for entry in [["idle", 0.0], ["attack", 0.6], ["attack", 0.8], ["hurt", 0.5]]:
		puppet.set_pose(entry[0], entry[1])
		status.text = "%s %.1f" % [entry[0], entry[1]]
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var name := "%s_%d" % [entry[0], int(entry[1] * 10)]
		var img := get_viewport().get_texture().get_image()
		if img.save_png("res://dan_viewer_%s.png" % name) != OK:
			push_error("Capture failed: " + name)
			get_tree().quit(1)
			return
	print("DAN_VIEWER_CAPTURE_OK")
	get_tree().quit()
