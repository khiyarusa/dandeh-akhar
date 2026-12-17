class_name Tachometer
extends Control
## Drag tachometer with launch window, redline, needle and a heat strip.

var rpm := 0.0
var redline := 7000.0
var max_rpm := 7600.0
var launch_opt := 3300.0
var launch_window := 650.0
var show_launch := true
var heat := 0.0
var launch_blink := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(212, 154)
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
	return deg_to_rad(140.0 + 260.0 * clampf(t, 0.0, 1.0))


func _draw() -> void:
	UiKit.init()
	var w := size.x if size.x > 1.0 else 212.0
	var h := size.y if size.y > 1.0 else 154.0
	var c := Vector2(w * 0.5, h * 0.5 - 4.0)
	var r := minf(w * 0.5 - 14.0, h * 0.5 - 6.0)
	# backdrop
	draw_style_box(UiKit.sbox("ui_panel_soft"), Rect2(0, 0, w, h))
	# track
	draw_arc(c, r, _ang(0.0), _ang(1.0), 48, Color("#1a2333"), 10.0, true)
	# normal band up to redline
	draw_arc(c, r, _ang(0.0), _ang(clampf(redline / max_rpm, 0.0, 1.0)), 40, Color("#3d5670"), 5.0, true)
	# red zone
	draw_arc(c, r, _ang(clampf(redline / max_rpm, 0.0, 1.0)), _ang(1.0), 16, Color("#c53a32"), 7.0, true)
	# launch window
	if show_launch:
		var lo := clampf((launch_opt - launch_window) / max_rpm, 0.0, 1.0)
		var hi := clampf((launch_opt + launch_window) / max_rpm, 0.0, 1.0)
		if hi > lo:
			draw_arc(c, r, _ang(lo), _ang(hi), 24, Color("#7ddc6a"), 11.0, true)
			draw_arc(c, r, _ang(lo), _ang(hi), 24, Color("#e6ffd8"), 2.0, true)
	# ticks & numbers
	var steps := 8
	for i in range(steps + 1):
		var t := float(i) / steps
		var a := _ang(t)
		var p0 := c + Vector2(cos(a), sin(a)) * (r - 10)
		var p1 := c + Vector2(cos(a), sin(a)) * (r - 4)
		draw_line(p0, p1, Color("#8b9ab2") if i % 2 == 0 else Color("#4a5870"), 2.0)
	# needle
	var frac := clampf(rpm / max_rpm, 0.0, 1.0)
	var na := _ang(frac)
	var over := rpm > redline
	var ncol := UiKit.RED if over else (UiKit.AMBER if rpm > 900.0 else UiKit.DIM)
	var tip := c + Vector2(cos(na), sin(na)) * (r - 16)
	draw_line(c, tip, Color(ncol.r, ncol.g, ncol.b, 0.25), 7.0)
	draw_line(c, tip, ncol, 3.0)
	draw_circle(c, 7.0, Color("#0b1017"))
	draw_circle(c, 4.0, ncol)
	# digital rpm + label
	var font: Font = UiKit.fonts["semi"]
	draw_string(font, Vector2(0, h - 22), GameData.num(rpm, 0), HORIZONTAL_ALIGNMENT_CENTER, w, 17, UiKit.CREAM)
	draw_string(UiKit.fonts["medium"], Vector2(0, h - 7), GameData.tr_key("race_tach_label"), HORIZONTAL_ALIGNMENT_CENTER, w, 10, UiKit.DIM)
	# heat strip at the very bottom-left
	var hb := Rect2(14, h - 9, w - 28, 5)
	draw_rect(hb, Color("#0a0e15"))
	var hv := clampf(heat, 0.0, 1.25) / 1.25
	var hc := UiKit.TEAL.lerp(UiKit.RED, clampf((heat - 0.7) / 0.45, 0.0, 1.0))
	draw_rect(Rect2(hb.position.x + 1, hb.position.y + 1, (hb.size.x - 2) * hv, hb.size.y - 2), hc)
