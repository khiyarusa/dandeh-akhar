class_name CurveGraph
extends Control
## Power / torque dyno curves with a soft gradient fill and RPM axis labels.
## curve points are [rpm, torque_nm, power_hp].

var points: Array = []
var max_rpm := 7000.0
var torque_color := UiKit.AMBER
var power_color := UiKit.TEAL


func _ready() -> void:
	custom_minimum_size = Vector2(300, 140)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_data(p: Array, redline: float) -> void:
	points = p
	max_rpm = maxf(1000.0, redline)
	queue_redraw()


func _draw() -> void:
	UiKit.init()
	var w := size.x if size.x > 1.0 else 300.0
	var h := size.y if size.y > 1.0 else 140.0
	# inset background
	var bg := StyleBoxFlat.new()
	bg.anti_aliasing = true
	bg.bg_color = Color("#0a1019")
	bg.border_color = Color("#1f2d44")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(10)
	draw_style_box(bg, Rect2(0, 0, w, h))

	var x0 := 12.0
	var x1 := w - 12.0
	var y0 := 12.0
	var y1 := h - 24.0
	# horizontal grid
	for j in range(1, 4):
		var gy := lerpf(y0, y1, float(j) / 4.0)
		draw_line(Vector2(x0, gy), Vector2(x1, gy), Color(1, 1, 1, 0.055), 1.0)
	# vertical grid
	for i in range(1, 6):
		var gx := lerpf(x0, x1, float(i) / 6.0)
		draw_line(Vector2(gx, y0), Vector2(gx, y1), Color(1, 1, 1, 0.04), 1.0)
	# rpm labels
	var fnt: Font = UiKit.fonts["regular"]
	for i in 3:
		var rpm_val := max_rpm * float(i) / 2.0
		var lx := lerpf(x0, x1, float(i) / 2.0)
		var txt := GameData.num(rpm_val, 0)
		var tw := fnt.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		var px := lx - tw * 0.5
		if i == 0:
			px = x0
		elif i == 2:
			px = x1 - tw
		draw_string(fnt, Vector2(px, h - 8.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.65, 0.71, 0.8, 0.7))
	if points.size() < 2:
		return
	var max_val := 1.0
	for p in points:
		max_val = maxf(max_val, maxf(float(p[1]), float(p[2])))
	max_val *= 1.14
	var torque_pts: Array = []
	var power_pts: Array = []
	for p in points:
		var x := lerpf(x0, x1, clampf(float(p[0]) / max_rpm, 0.0, 1.0))
		torque_pts.append(Vector2(x, lerpf(y1, y0, clampf(float(p[1]) / max_val, 0.0, 1.0))))
		power_pts.append(Vector2(x, lerpf(y1, y0, clampf(float(p[2]) / max_val, 0.0, 1.0))))
	# soft gradient fill under the power curve (stronger color near the line)
	var strips := 44
	var n := points.size()
	for s in strips:
		var t0 := float(s) / float(strips)
		var t1 := float(s + 1) / float(strips)
		var xi0 := lerpf(x0, x1, t0)
		var xi1 := lerpf(x0, x1, t1)
		var fi := t0 * float(n - 1)
		var i0 := clampi(int(floor(fi)), 0, n - 1)
		var i1 := clampi(i0 + 1, 0, n - 1)
		var yr0 := lerpf(power_pts[i0].y, power_pts[i1].y, fi - float(i0))
		var fi2 := t1 * float(n - 1)
		var j0 := clampi(int(floor(fi2)), 0, n - 1)
		var j1 := clampi(j0 + 1, 0, n - 1)
		var yr1 := lerpf(power_pts[j0].y, power_pts[j1].y, fi2 - float(j0))
		var ht := clampf(((yr0 + yr1) * 0.5 - y0) / maxf(1.0, y1 - y0), 0.0, 1.0)
		var alpha := 0.035 + 0.16 * (1.0 - ht)
		var c_top := Color(power_color.r, power_color.g, power_color.b, alpha)
		var c_bot := Color(power_color.r, power_color.g, power_color.b, 0.01)
		draw_polygon(
			PackedVector2Array([Vector2(xi0, yr0), Vector2(xi1 + 0.6, yr1), Vector2(xi1 + 0.6, y1), Vector2(xi0, y1)]),
			PackedColorArray([c_top, c_top, c_bot, c_bot])
		)
	# baseline
	draw_line(Vector2(x0, y1), Vector2(x1, y1), Color(0.24, 0.32, 0.45, 0.9), 1.0)
	# glow + curves
	draw_polyline(power_pts, Color(power_color.r, power_color.g, power_color.b, 0.16), 7.0, true)
	draw_polyline(torque_pts, Color(torque_color.r, torque_color.g, torque_color.b, 0.14), 7.0, true)
	draw_polyline(torque_pts, torque_color, 2.4, true)
	draw_polyline(power_pts, power_color, 2.4, true)
	# peak markers
	var pk_power := Vector2.ZERO
	var pk_torque := Vector2.ZERO
	var bp := -1.0
	var bt := -1.0
	for i in n:
		if float(points[i][1]) > bt:
			bt = float(points[i][1]); pk_torque = torque_pts[i]
		if float(points[i][2]) > bp:
			bp = float(points[i][2]); pk_power = power_pts[i]
	draw_circle(pk_torque, 5.0, Color("#0a1019")); draw_circle(pk_torque, 3.0, torque_color)
	draw_circle(pk_power, 5.0, Color("#0a1019")); draw_circle(pk_power, 3.0, power_color)
	# end dots
	draw_circle(power_pts[n - 1], 3.0, power_color)
	draw_circle(torque_pts[n - 1], 3.0, torque_color)
