class_name CurveGraph
extends Control
## Power / torque dyno curves, drawn with crisp polylines.

var points: Array = []
var max_rpm := 7000.0
var torque_color := UiKit.AMBER
var power_color := UiKit.TEAL

func _ready() -> void:
	custom_minimum_size = Vector2(360, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_data(p: Array, redline: float) -> void:
	points = p
	max_rpm = maxf(1000.0, redline)
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color("#0b1018"))
	draw_rect(r.grow(-1), Color("#111824"))
	# grid
	for i in range(1, 6):
		var x := size.x * i / 6.0
		draw_line(Vector2(x, 8), Vector2(x, size.y - 10), Color(1, 1, 1, 0.06), 1.0)
	for j in range(1, 4):
		var y := 8 + (size.y - 18) * j / 4.0
		draw_line(Vector2(8, y), Vector2(size.x - 8, y), Color(1, 1, 1, 0.06), 1.0)
	draw_rect(Rect2(2, 2, size.x - 4, 4), Color("#243044"))
	draw_rect(Rect2(2, 2, size.x - 4, 1), Color("#3d4d68"))
	if points.size() < 2:
		return
	var max_val := 1.0
	for p in points:
		max_val = maxf(max_val, maxf(float(p[1]), float(p[2])))
	max_val *= 1.12
	var x0 := 12.0
	var x1 := size.x - 12.0
	var y0 := 12.0
	var y1 := size.y - 14.0
	var tp: Array = []
	var pp: Array = []
	var tp_fill: Array = []
	for p in points:
		var x := lerpf(x0, x1, clampf(float(p[0]) / max_rpm, 0.0, 1.0))
		var yt := lerpf(y1, y0, clampf(float(p[1]) / max_val, 0.0, 1.0))
		var yp := lerpf(y1, y0, clampf(float(p[2]) / max_val, 0.0, 1.0))
		tp.append(Vector2(x, yt))
		pp.append(Vector2(x, yp))
		tp_fill.append(Vector2(x, yt))
	# filled area under power curve
	tp_fill.append(Vector2(x1, y1))
	tp_fill.append(Vector2(x0, y1))
	draw_colored_polygon(tp_fill, Color(power_color.r, power_color.g, power_color.b, 0.10))
	# soft glow under strokes
	draw_polyline(tp, Color(power_color.r, power_color.g, power_color.b, 0.18), 6.0, true)
	draw_polyline(pp, Color(torque_color.r, torque_color.g, torque_color.b, 0.16), 6.0, true)
	draw_polyline(tp, power_color, 2.5, true)
	draw_polyline(pp, torque_color, 2.5, true)
	# peak markers
	var pk_t := Vector2.ZERO
	var pk_p := Vector2.ZERO
	var bt := -1.0
	var bp := -1.0
	for i in points.size():
		var v_t := float(points[i][1]); var v_p := float(points[i][2])
		if v_t > bt:
			bt = v_t; pk_t = Vector2(tp[i])
		if v_p > bp:
			bp = v_p; pk_p = Vector2(pp[i])
	draw_circle(pk_t, 4.0, Color("#0b1018")); draw_circle(pk_t, 2.5, torque_color)
	draw_circle(pk_p, 4.0, Color("#0b1018")); draw_circle(pk_p, 2.5, power_color)
	# baseline
	draw_line(Vector2(x0, y1), Vector2(x1, y1), Color("#3a4860"), 1.0)
	draw_line(Vector2(x0, y0), Vector2(x0, y1), Color("#3a4860"), 1.0)
