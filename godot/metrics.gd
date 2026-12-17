extends CanvasLayer
var readout := Label.new()
var elapsed := 0.0
var frames := 0
var peak := 0.0


func _ready() -> void:
	layer = 90
	add_child(readout)
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.add_theme_color_override("font_color", Color("ffe29a"))
	readout.add_theme_constant_override("outline_size", 6)
	readout.position = Vector2(76, 2)
	readout.add_theme_font_size_override("font_size", 12)
	hide()
	set_process(false)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		visible = not visible
		set_process(visible)
		elapsed = 0
		frames = 0
		peak = 0


func _process(dt: float) -> void:
	frames += 1
	peak = maxf(peak, dt)
	elapsed += dt
	if elapsed < .5:
		return
	readout.text = (
		"%d FPS   %.1f ms   пик %.1f ms   draw %d   тр. / прим. %d"
		% [
			roundi(frames / elapsed),
			elapsed * 1000 / frames,
			peak * 1000,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		]
	)
	elapsed = 0
	peak = 0
	frames = 0
