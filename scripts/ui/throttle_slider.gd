class_name ThrottleSlider
extends Control
## Large draggable vertical throttle slider (touch + mouse). 0 = bottom, 1 = top.

signal value_changed(v: float)

var value := 0.0:
	set(v):
		var nv := clampf(v, 0.0, 1.0)
		if absf(nv - value) > 0.0005:
			value = nv
			queue_redraw()
			value_changed.emit(value)
var _dragging := false


func _ready() -> void:
	custom_minimum_size = Vector2(120, 228)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			value = _value_at(event.position.y)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		value = _value_at(event.position.y)
		accept_event()


func _value_at(y: float) -> float:
	var top := 34.0
	var bottom := size.y - 34.0
	return 1.0 - clampf((y - top) / maxf(1.0, bottom - top), 0.0, 1.0)


func _draw() -> void:
	UiKit.init()
	var w := size.x if size.x > 1.0 else 120.0
	var h := size.y if size.y > 1.0 else 228.0
	var font: Font = UiKit.fonts["semi"]
	# panel
	draw_style_box(UiKit.sbox("ui_panel_light"), Rect2(0, 0, w, h))
	# label
	draw_string(font, Vector2(0, 24), GameData.tr_key("race_throttle"), HORIZONTAL_ALIGNMENT_CENTER, w, 17, UiKit.CREAM)
	# track
	var track := Rect2(w * 0.5 - 17, 36, 34, h - 76)
	draw_rect(track.grow(2), Color("#3a4860"))
	draw_rect(track, Color("#0a0e15"))
	draw_rect(Rect2(track.position.x, track.position.y, track.size.x, 2), Color(0, 0, 0, 0.6))
	# tick marks
	for i in range(1, 10):
		var ty := track.position.y + track.size.y * i / 10.0
		draw_line(Vector2(track.position.x - 7, ty), Vector2(track.position.x - 1, ty), Color("#56657e"), 2.0)
		draw_line(Vector2(track.position.x + track.size.x + 1, ty), Vector2(track.position.x + track.size.x + 7, ty), Color("#56657e"), 2.0)
	# fill
	var fill_h := track.size.y * value
	if fill_h > 0.5:
		var fy := track.position.y + track.size.y - fill_h
		var fr := Rect2(track.position.x + 3, fy, track.size.x - 6, fill_h)
		draw_rect(fr, Color("#f0a03c"))
		draw_rect(Rect2(fr.position, Vector2(fr.size.x, minf(4.0, fill_h))), Color("#ffe0a6"))
		draw_rect(Rect2(fr.position.x, fr.position.y + maxf(0.0, fill_h - 4.0), fr.size.x, minf(4.0, fill_h)), Color("#9c5616"))
		# moving sheen stripes
		var sy := fy + 6.0
		while sy < track.position.y + track.size.y - 2.0:
			draw_line(Vector2(fr.position.x, sy), Vector2(fr.position.x + fr.size.x, sy), Color(1, 1, 1, 0.13), 2.0)
			sy += 10.0
		# knob
		var ky := track.position.y + track.size.y - fill_h
		var kr := Rect2(4, ky - 9, w - 8, 18)
		draw_rect(kr.grow(2), Color("#7a4614"))
		draw_rect(kr, Color("#ffc56a"))
		draw_rect(Rect2(kr.position.x + 2, kr.position.y + 1, kr.size.x - 4, 3), Color("#fff1c9"))
		draw_rect(Rect2(kr.position.x + 2, kr.position.y + kr.size.y - 4, kr.size.x - 4, 3), Color("#c17a2a"))
		for gx in range(int(kr.position.x + 14), int(kr.position.x + kr.size.x - 10), 10):
			draw_rect(Rect2(gx, kr.position.y + 5, 3, kr.size.y - 10), Color("#7a4614"))
	# percent
	draw_string(font, Vector2(0, h - 12), GameData.num(value * 100.0, 0) + "٪", HORIZONTAL_ALIGNMENT_CENTER, w, 17, UiKit.AMBER if value > 0.05 else UiKit.DIM)
