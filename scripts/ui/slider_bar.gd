class_name SliderBar
extends Control
## Custom flat slider with a round knob, smooth filled track and touch/mouse drag.
## Exposes the small subset of Range's API used by the tuning screen.

signal value_changed(v: float)

var min_value := 0.0
var max_value := 1.0
var step := 0.01
var value := 0.0:
	set(v):
		var nv: float = snappedf(clampf(v, min_value, max_value), step)
		if absf(nv - value) > 0.00001:
			value = nv
			queue_redraw()
			value_changed.emit(value)
var editable := true:
	set(v):
		editable = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if editable else Control.CURSOR_ARROW
		queue_redraw()
var accent := UiKit.AMBER

var _dragging := false


func _ready() -> void:
	custom_minimum_size = Vector2(0, 28)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if editable else Control.CURSOR_ARROW
	focus_mode = Control.FOCUS_ALL


func set_limits(mn: float, mx: float, st: float, v: float) -> void:
	min_value = mn
	max_value = maxf(mx, mn + 0.0001)
	step = st
	value = clampf(v, min_value, max_value)
	queue_redraw()


func _fraction() -> float:
	return clampf((value - min_value) / maxf(0.0001, max_value - min_value), 0.0, 1.0)


func _x0() -> float:
	return 11.0


func _x1() -> float:
	return maxf(12.0, size.x - 11.0)


func _value_at(x: float) -> float:
	var t := clampf((x - _x0()) / maxf(1.0, _x1() - _x0()), 0.0, 1.0)
	return min_value + t * (max_value - min_value)


func _set_from_x(x: float) -> void:
	var nv: float = snappedf(clampf(_value_at(x), min_value, max_value), step)
	if absf(nv - value) > 0.00001:
		value = nv


func _gui_input(event: InputEvent) -> void:
	if not editable:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			focus_mode = Control.FOCUS_ALL
			_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
		if event.pressed:
			_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventScreenDrag and _dragging:
		_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT or event.keycode == KEY_DOWN:
			value = value - step
			accept_event()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_UP:
			value = value + step
			accept_event()


func _draw() -> void:
	var w := size.x if size.x > 1.0 else 200.0
	var h := size.y if size.y > 1.0 else 28.0
	var cy := h * 0.5
	var x0 := _x0()
	var x1 := _x1()
	var track_h := 8.0
	# track
	var ts := StyleBoxFlat.new()
	ts.anti_aliasing = true
	ts.bg_color = Color("#0a1019") if editable else Color("#0a0f17")
	ts.border_color = Color("#2b3b56") if editable else Color("#1c2637")
	ts.set_border_width_all(1)
	ts.set_corner_radius_all(int(track_h * 0.5))
	draw_style_box(ts, Rect2(x0, cy - track_h * 0.5, x1 - x0, track_h))
	# ticks under the track
	for i in 5:
		var tx := lerpf(x0 + 6.0, x1 - 6.0, float(i) / 4.0)
		draw_line(Vector2(tx, cy + 9.0), Vector2(tx, cy + 12.0), Color(1, 1, 1, 0.11), 1.0)
	# filled part
	var f := _fraction()
	var kx := lerpf(x0, x1, f)
	if kx > x0 + 2.0:
		var fs := StyleBoxFlat.new()
		fs.anti_aliasing = true
		fs.bg_color = accent if editable else accent.darkened(0.45)
		fs.set_corner_radius_all(int(track_h * 0.5))
		draw_style_box(fs, Rect2(x0, cy - track_h * 0.5, kx - x0, track_h))
		# subtle highlight along the top edge of the fill
		draw_line(Vector2(x0 + 4.0, cy - track_h * 0.5 + 1.5), Vector2(maxf(x0 + 4.0, kx - 4.0), cy - track_h * 0.5 + 1.5), Color(1, 1, 1, 0.3 if editable else 0.1), 1.0)
	# knob
	draw_circle(Vector2(kx, cy + 1.5), 11.0, Color(0, 0, 0, 0.45))
	draw_circle(Vector2(kx, cy), 10.0, Color("#0b111c"))
	draw_arc(Vector2(kx, cy), 10.0, 0.0, TAU, 28, Color("#fff3dc") if editable else Color("#55627a"), 1.5, true)
	draw_circle(Vector2(kx, cy), 7.0, accent if editable else accent.darkened(0.55))
	draw_circle(Vector2(kx - 2.0, cy - 2.0), 2.2, Color(1, 1, 1, 0.55 if editable else 0.2))
	if has_focus():
		draw_arc(Vector2(kx, cy), 13.5, 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, 0.55), 1.5, true)
