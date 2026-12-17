class_name PixelBar
extends Control
## Crisp segmented bar used for condition, stats, timers and rewards.

var value := 0.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var fill_color := UiKit.AMBER
var bg_color := Color("#0b0f16")
var border_color := Color("#334055")
var segments := 24
var show_ticks := true

func _ready() -> void:
	custom_minimum_size.y = maxf(custom_minimum_size.y, 14.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, border_color)
	draw_rect(r.grow(-1), bg_color)
	var inner_w := size.x - 4.0
	var inner_h := size.y - 4.0
	if inner_w <= 0.0 or inner_h <= 0.0:
		return
	var w := inner_w * value
	if w > 0.0:
		var fr := Rect2(2, 2, w, inner_h)
		draw_rect(fr, fill_color)
		draw_rect(Rect2(fr.position, Vector2(w, minf(2.0, inner_h))), fill_color.lightened(0.45))
		draw_rect(Rect2(fr.position.x, fr.position.y + inner_h - minf(2.0, inner_h * 0.4), w, minf(2.0, inner_h * 0.4)), fill_color.darkened(0.35))
	if show_ticks and inner_w > 24.0:
		var step := 8.0
		var x := 2.0 + step
		while x < size.x - 2.0:
			draw_line(Vector2(x, 3), Vector2(x, size.y - 3), Color(0, 0, 0, 0.35), 1.0)
			x += step
