class_name RaceFx
extends Control
## Lightweight particle layer for the race: tyre smoke, backfire sparks and
## finish-line bursts. Deterministic, no engine particle nodes needed.

const MAX_PUFFS := 220
const MAX_SPARKS := 160

var puffs: Array = []
var sparks: Array = []

var _smoke: Texture2D
var _glow: Texture2D
var _rng := RandomNumberGenerator.new()
var _frame_rng := RandomNumberGenerator.new()


func _ready() -> void:
	size = Vector2(960, 540)
	position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smoke = UiKit.tex("ui/fx_smoke.png")
	_glow = UiKit.tex("ui/fx_glow.png")
	_rng.seed = 20261217
	set_process(true)


func rnd() -> float:
	return _rng.randf()


func rnd_range(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func add_smoke(pos: Vector2, vel: Vector2, size0: float = 12.0, grow: float = 44.0, life: float = 0.72, alpha: float = 0.42, tint: Color = Color(0.86, 0.88, 0.92)) -> void:
	if puffs.size() >= MAX_PUFFS:
		puffs.remove_at(0)
	puffs.append({
		"pos": pos, "vel": vel, "size": size0, "grow": grow, "life": life, "max": life,
		"alpha": alpha, "rot": rnd_range(0.0, TAU), "spin": rnd_range(-1.6, 1.6), "tint": tint,
	})


func add_spark(pos: Vector2, vel: Vector2, col: Color, life: float = 0.5, size_px: float = 2.2, grav: float = 160.0) -> void:
	if sparks.size() >= MAX_SPARKS:
		sparks.remove_at(0)
	sparks.append({"pos": pos, "vel": vel, "col": col, "life": life, "max": life, "size": size_px, "grav": grav})


func burst(pos: Vector2, count: int = 26, palette: Array = []) -> void:
	if palette.is_empty():
		palette = [Color("#ffd27d"), Color("#ffb347"), Color("#fff3d6"), Color("#4fd1c5"), Color("#ff7a2f")]
	for i in count:
		var ang := rnd_range(-PI, 0.0) if i % 3 != 0 else rnd_range(-PI, PI)
		var sp := rnd_range(120.0, 420.0)
		add_spark(pos + Vector2(rnd_range(-18.0, 18.0), rnd_range(-12.0, 12.0)),
			Vector2(cos(ang) * sp, sin(ang) * sp - 60.0), palette[i % palette.size()],
			rnd_range(0.45, 0.95), rnd_range(1.6, 3.2), rnd_range(160.0, 320.0))
	for i in 6:
		add_smoke(pos + Vector2(rnd_range(-24.0, 24.0), rnd_range(-10.0, 10.0)),
			Vector2(rnd_range(-40.0, 40.0), rnd_range(-50.0, -10.0)), 18.0, 70.0, 0.9, 0.22)


func clear_all() -> void:
	puffs.clear()
	sparks.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if puffs.is_empty() and sparks.is_empty():
		return
	var i := puffs.size() - 1
	while i >= 0:
		var p: Dictionary = puffs[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			puffs.remove_at(i)
		else:
			p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
			p["vel"] = (p["vel"] as Vector2) * (1.0 - clampf(delta * 1.8, 0.0, 0.5)) + Vector2(0.0, -10.0) * delta
			p["size"] = float(p["size"]) + float(p["grow"]) * delta
			p["rot"] = float(p["rot"]) + float(p["spin"]) * delta
		i -= 1
	i = sparks.size() - 1
	while i >= 0:
		var s: Dictionary = sparks[i]
		s["life"] = float(s["life"]) - delta
		if float(s["life"]) <= 0.0:
			sparks.remove_at(i)
		else:
			var v: Vector2 = s["vel"]
			v.y += float(s["grav"]) * delta
			v *= (1.0 - clampf(delta * 1.2, 0.0, 0.4))
			s["vel"] = v
			s["pos"] = (s["pos"] as Vector2) + v * delta
		i -= 1
	queue_redraw()


func _draw() -> void:
	if _smoke == null:
		return
	for p in puffs:
		var k := clampf(float(p["life"]) / maxf(0.001, float(p["max"])), 0.0, 1.0)
		var fade_in := clampf((1.0 - k) * 7.0 + 0.35, 0.0, 1.0)
		var a := float(p["alpha"]) * k * fade_in
		var sz := float(p["size"])
		var tint: Color = p["tint"]
		draw_set_transform(p["pos"] as Vector2, float(p["rot"]), Vector2.ONE)
		draw_texture_rect(_smoke, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color(tint.r, tint.g, tint.b, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in sparks:
		var k2 := clampf(float(s["life"]) / maxf(0.001, float(s["max"])), 0.0, 1.0)
		var col: Color = s["col"]
		var pos: Vector2 = s["pos"]
		var vel: Vector2 = s["vel"]
		var sz2 := float(s["size"])
		draw_line(pos, pos - vel * 0.016, Color(col.r, col.g, col.b, 0.75 * k2), maxf(1.0, sz2 * 0.7), true)
		draw_circle(pos, sz2 * (0.7 + 0.5 * k2), Color(col.r, col.g, col.b, 0.95 * k2))
		draw_texture_rect(_glow, Rect2(pos.x - sz2 * 4.0, pos.y - sz2 * 4.0, sz2 * 8.0, sz2 * 8.0), false, Color(col.r, col.g, col.b, 0.28 * k2))
	# a few finishing sparkles on the ground line for finished bursts
	if puffs.is_empty() and sparks.is_empty():
		return
