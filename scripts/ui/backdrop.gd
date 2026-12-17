class_name AppBackdrop
extends Control
## Full-stage background layer. Modes:
##   "scene"  - lets the pixel garage scene show through, adds a soft vignette
##   "garage" - dims the scene and lays a dark gradient over it
##   "plain"  - opaque studio backdrop (gradient, glows, speed lines, checker motif)

const W := 960.0
const H := 540.0

var mode := "plain"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(W, H)
	position = Vector2.ZERO


func set_mode(m: String) -> void:
	if m == mode:
		return
	mode = m
	queue_redraw()


func _rect_poly(c_tl: Color, c_tr: Color, c_bl: Color, c_br: Color) -> void:
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([c_tl, c_tr, c_br, c_bl])
	)


func _draw() -> void:
	match mode:
		"scene":
			_draw_scene_finish(0.55)
			_draw_vignette(0.55)
		"garage":
			_rect_poly(
				Color(0.028, 0.042, 0.07, 0.68), Color(0.028, 0.042, 0.07, 0.72),
				Color(0.02, 0.03, 0.05, 0.9), Color(0.02, 0.03, 0.05, 0.86)
			)
			_draw_studio_decor(0.9)
			_draw_vignette(0.75)
		_:
			_rect_poly(
				Color("#0e1626"), Color("#0b1220"),
				Color("#080c15"), Color("#070a11")
			)
			_draw_studio_decor(1.0)
			_draw_vignette(0.9)


func _draw_studio_decor(a: float) -> void:
	# warm glow near the top-right (brand corner)
	for i in 7:
		var r := 280.0 - i * 38.0
		draw_circle(Vector2(870, 30), r, Color(1.0, 0.62, 0.25, 0.011 * a))
	# cool glow bottom-left
	for i in 6:
		draw_circle(Vector2(40, 530), 250.0 - i * 38.0, Color(0.28, 0.58, 0.86, 0.009 * a))
	# faint diagonal speed lines, fading to the right
	for i in 16:
		var x := -160.0 + i * 44.0
		var alpha := (0.026 - absf(float(i) - 5.0) * 0.0032) * a
		if alpha > 0.002:
			draw_line(Vector2(x, H), Vector2(x + 250.0, 0), Color(1, 1, 1, alpha), 1.0)
	# subtle checker motif, bottom-left corner
	for gy in 4:
		for gx in 9:
			if (gx + gy) % 2 == 0:
				draw_rect(Rect2(18 + gx * 20, 462 + gy * 20, 20, 20), Color(1, 1, 1, 0.016 * a))
	# hairline at the very top
	draw_line(Vector2(0, 0.5), Vector2(W, 0.5), Color(1, 1, 1, 0.035), 1.0)


func _draw_scene_finish(_a: float) -> void:
	# darken the top strip a little so the header reads cleanly
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, 90), Vector2(0, 90)]),
		PackedColorArray([Color(0.02, 0.03, 0.05, 0.55), Color(0.02, 0.03, 0.05, 0.55), Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.0)])
	)


func _draw_vignette(a: float) -> void:
	var edge := Color(0.01, 0.015, 0.028, 0.55 * a)
	var clear := Color(0.01, 0.015, 0.028, 0.0)
	# top
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, 46), Vector2(0, 46)]),
		PackedColorArray([edge, edge, clear, clear]))
	# bottom
	draw_polygon(PackedVector2Array([Vector2(0, H - 60), Vector2(W, H - 60), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([clear, clear, edge, edge]))
	# left
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(46, 0), Vector2(46, H), Vector2(0, H)]),
		PackedColorArray([edge, clear, clear, edge]))
	# right
	draw_polygon(PackedVector2Array([Vector2(W - 46, 0), Vector2(W, 0), Vector2(W, H), Vector2(W - 46, H)]),
		PackedColorArray([clear, edge, edge, clear]))
