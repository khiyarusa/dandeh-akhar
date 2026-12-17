class_name Tachometer
extends Control
## Drag tachometer with launch window, redline, needle, digital RPM and heat strip.

var rpm := 0.0
var redline := 7000.0
var max_rpm := 7600.0
var launch_opt := 3300.0
var launch_window := 650.0
var show_launch := true
var heat := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(250, 146)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_state(p_rpm: float, p_redline: float, p_max: float, p_opt: float, p_win: float, p_show_launch: bool, p_heat: float) -> void:
	rpm = p_rpm
	redline = p_redline
	max_rpm = maxf(p_max, p_redline + 1.0)
	launch_opt = p_opt
	launch_window = p_win
	show_launch = p_show_launch
	heat = p_heat
	queue_redraw()


func _ang(t: float) -> float:
	return deg_to_rad(160.0 + 220.0 * clampf(t, 0.0, 1.0))


func _draw() -> void:
	UiKit.init()
	var w := size.x if size.x > 1.0 else 250.0
	var h := size.y if size.y > 1.0 else 146.0
	# glass panel
	var bg := StyleBoxFlat.new()
	bg.anti_aliasing = true
	bg.bg_color = Color(0.04, 0.062, 0.10, 0.92)
	bg.border_color = Color(0.2, 0.28, 0.4, 0.9)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(14)
	bg.shadow_color = Color(0, 0, 0, 0.32)
	bg.shadow_size = 8
	bg.shadow_offset = Vector2(0, 3)
	draw_style_box(bg, Rect2(0, 0, w, h))

	# shift-light LEDs along the top edge
	var rf := clampf(rpm / maxf(1.0, max_rpm), 0.0, 1.0)
	var rl := clampf(redline / maxf(1.0, max_rpm), 0.05, 1.0)
	var over_red := rpm >= redline * 1.005
	for i in 5:
		var lx := w * 0.5 + (float(i) - 2.0) * 13.0
		var ly := 12.0
		var lcol := Color("#79e089") if i < 3 else (UiKit.AMBER if i == 3 else UiKit.RED)
		var lit := rf > rl * (0.70 + 0.06 * float(i))
		if lit:
			var pulse := 1.0
			if over_red:
				pulse = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.022))
			draw_circle(Vector2(lx, ly), 6.5, Color(lcol.r, lcol.g, lcol.b, 0.24 * pulse))
			draw_circle(Vector2(lx, ly), 3.1, Color(lcol.r, lcol.g, lcol.b, 0.96 * pulse))
			draw_circle(Vector2(lx - 0.9, ly - 0.9), 1.0, Color(1, 1, 1, 0.6 * pulse))
		else:
			draw_circle(Vector2(lx, ly), 2.8, Color(lcol.r * 0.22, lcol.g * 0.22, lcol.b * 0.24, 0.95))

	var c := Vector2(w * 0.5, h * 0.60)
	var r := minf(w * 0.5 - 34.0, h * 0.38)
	# track
	draw_arc(c, r, _ang(0.0), _ang(1.0), 56, Color("#16202f"), 9.0, true)
	# redline zone
	var red_t := clampf(redline / max_rpm, 0.0, 1.0)
	draw_arc(c, r, _ang(red_t), _ang(1.0), 16, Color("#d8493e"), 6.0, true)
	# launch window
	if show_launch:
		var lo := clampf((launch_opt - launch_window) / max_rpm, 0.0, 1.0)
		var hi := clampf((launch_opt + launch_window) / max_rpm, 0.0, 1.0)
		if hi > lo:
			draw_arc(c, r, _ang(lo), _ang(hi), 24, Color(0.36, 0.8, 0.42, 0.35), 13.0, true)
			draw_arc(c, r, _ang(lo), _ang(hi), 24, Color("#79e089"), 6.5, true)
	# ticks
	for i in 9:
		var t := float(i) / 8.0
		var a := _ang(t)
		var dir := Vector2(cos(a), sin(a))
		var major := i % 2 == 0
		draw_line(c + dir * (r - 10.0), c + dir * (r - (5.5 if major else 3.5)), Color("#9fb0c8") if major else Color("#4a5a74"), 2.0 if major else 1.5, true)
	# active rpm arc (subtle, inside the track)
	var frac := clampf(rpm / max_rpm, 0.0, 1.0)
	var over := rpm > redline
	if frac > 0.004:
		draw_arc(c, r - 8.0, _ang(0.0), _ang(frac), 44, Color("#ff5d52") if over else UiKit.AMBER, 2.5, true)
	# needle
	var na := _ang(frac)
	var ncol := UiKit.RED if over else UiKit.AMBER
	var tip := c + Vector2(cos(na), sin(na)) * (r - 17.0)
	draw_line(c, tip, Color(ncol.r, ncol.g, ncol.b, 0.22), 7.0, true)
	draw_line(c, tip, ncol, 2.6, true)
	draw_circle(c, 7.0, Color("#0b111c"))
	draw_circle(c, 3.6, ncol)
	# digital rpm + caption
	draw_string(UiKit.fonts["bold"], Vector2(0, c.y + 31.0), GameData.num(rpm, 0), HORIZONTAL_ALIGNMENT_CENTER, w, 25, UiKit.CREAM)
	draw_string(UiKit.fonts["medium"], Vector2(0, c.y + 46.0), GameData.tr_key("race_tach_label"), HORIZONTAL_ALIGNMENT_CENTER, w, 9.5, UiKit.DIM)
	# heat strip at the bottom edge
	var hb := Rect2(w * 0.5 - 52.0, h - 9.0, 104.0, 4.0)
	draw_rect(hb, Color("#0a0e15"))
	var hv := clampf(heat, 0.0, 1.25) / 1.25
	var hc := UiKit.TEAL.lerp(UiKit.RED, clampf((heat - 0.7) / 0.45, 0.0, 1.0))
	if hv > 0.01:
		draw_rect(Rect2(hb.position.x + 0.5, hb.position.y + 0.5, maxf(1.0, (hb.size.x - 1.0) * hv), hb.size.y - 1.0), hc)
