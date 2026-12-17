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
	custom_minimum_size = Vector2(100, 240)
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
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
		if event.pressed:
			value = _value_at(event.position.y)
		accept_event()
	elif event is InputEventScreenDrag and _dragging:
		value = _value_at(event.position.y)
		accept_event()


func _value_at(y: float) -> float:
	var top := 42.0
	var bottom := size.y - 54.0
	return 1.0 - clampf((y - top) / maxf(1.0, bottom - top), 0.0, 1.0)


func _track_rect() -> Rect2:
	var w := size.x if size.x > 1.0 else 100.0
	var h := size.y if size.y > 1.0 else 240.0
	return Rect2(w * 0.5 - 16.0, 42.0, 32.0, h - 96.0)


func _draw() -> void:
	UiKit.init()
	var w := size.x if size.x > 1.0 else 100.0
	var h := size.y if size.y > 1.0 else 240.0
	# glass panel
	var bg := StyleBoxFlat.new()
	bg.anti_aliasing = true
	bg.bg_color = Color(0.04, 0.062, 0.10, 0.93)
	bg.border_color = Color(0.22, 0.3, 0.42, 0.92) if value < 0.05 else Color(1.0, 0.7, 0.28, 0.9)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(16)
	bg.shadow_color = Color(0, 0, 0, 0.36)
	bg.shadow_size = 10
	bg.shadow_offset = Vector2(0, 4)
	draw_style_box(bg, Rect2(0, 0, w, h))
	# label
	draw_string(UiKit.fonts["semi"], Vector2(0, 25), GameData.tr_key("race_throttle"), HORIZONTAL_ALIGNMENT_CENTER, w, 15, UiKit.CREAM)
	# cap line
	draw_line(Vector2(18, 32), Vector2(w - 18, 32), Color(1, 1, 1, 0.07), 1.0)
	# track
	var track := _track_rect()
	var ts := StyleBoxFlat.new()
	ts.anti_aliasing = true
	ts.bg_color = Color("#0a1019")
	ts.border_color = Color("#2b3b56")
	ts.set_border_width_all(1)
	ts.set_corner_radius_all(10)
	draw_style_box(ts, track)
	# tick marks
	for i in range(1, 10):
		var ty := track.position.y + track.size.y * float(i) / 10.0
		var long := i % 5 == 0
		draw_line(Vector2(track.position.x - (9.0 if long else 6.0), ty), Vector2(track.position.x - 3.0, ty), Color(1, 1, 1, 0.22 if long else 0.12), 1.5)
		draw_line(Vector2(track.end.x + 3.0, ty), Vector2(track.end.x + (9.0 if long else 6.0), ty), Color(1, 1, 1, 0.22 if long else 0.12), 1.5)
	# fill
	var fill_h := track.size.y * value
	if fill_h > 0.5:
		var fy := track.position.y + track.size.y - fill_h
		var fr := StyleBoxFlat.new()
		fr.anti_aliasing = true
		fr.bg_color = Color("#f3a03c") if value < 0.85 else Color("#ff8a3d")
		fr.set_corner_radius_all(9)
		if fill_h < 12.0:
			fr.set_corner_radius_all(6)
		draw_style_box(fr, Rect2(track.position.x + 3.0, fy, track.size.x - 6.0, fill_h))
		# sheen stripes
		var sy := fy + 7.0
		while sy < track.position.y + track.size.y - 4.0:
			draw_line(Vector2(track.position.x + 7.0, sy), Vector2(track.end.x - 7.0, sy), Color(1, 1, 1, 0.12), 2.0, true)
			sy += 11.0
		# knob (grip bar)
		var ky := fy
		var kr := Rect2(8.0, ky - 10.0, w - 16.0, 20.0)
		var ks := StyleBoxFlat.new()
		ks.anti_aliasing = true
		ks.bg_color = Color("#ffd58c")
		ks.border_color = Color("#8a5520")
		ks.set_border_width_all(1)
		ks.set_corner_radius_all(8)
		ks.shadow_color = Color(0, 0, 0, 0.45)
		ks.shadow_size = 5
		ks.shadow_offset = Vector2(0, 2)
		draw_style_box(ks, kr)
		for gx in range(int(kr.position.x + 16.0), int(kr.end.x - 12.0), 9):
			draw_line(Vector2(gx, kr.position.y + 5.0), Vector2(gx, kr.end.y - 5.0), Color(0.48, 0.27, 0.08, 0.75), 2.0)
	# percent
	var pcol := UiKit.AMBER if value > 0.05 else UiKit.DIM
	draw_string(UiKit.fonts["bold"], Vector2(0, h - 14.0), GameData.num(value * 100.0, 0) + "٪", HORIZONTAL_ALIGNMENT_CENTER, w, 19, pcol)
