class_name CarView
extends Control
## Draws a layered illustrated car with separate spinning wheels, overlays and
## grime. Supports body pitch (squat/dive), wheel spin blur and exhaust flames.

const W := 480.0
const H := 200.0
const WHEEL_R := 41.0

var car_id := ""
var paint_id := "sunset"
var overlays: Array = []
var sport_wheels := false
var grime_opacity := 0.0
var wheel_speed := 0.0          # rad/s; 0 = parked
var bob_amp := 1.4              # pixels; 0 = still
var bob_speed := 1.7
var glow := false

# visual physics / effects
var body_pitch := 0.0           # radians, positive = nose up (launch squat)
var pitch_pivot := Vector2(118.0, 182.0)   # rear wheel ground contact by default
var flame_time := 0.0           # seconds of exhaust backfire remaining
var wheel_blur := true
var lights_on := false          # headlight / taillight bloom for the night race
var idle_puffs := false         # gentle exhaust wisps in menus / showroom

const LIGHT_POS := {
	"coupe_01": [Vector2(444, 108), Vector2(35, 105)],
	"hatch_01": [Vector2(384, 108), Vector2(28, 108)],
	"muscle_01": [Vector2(447, 105), Vector2(36, 104)],
}

var _body: Texture2D
var _wheel: Texture2D
var _overlay_tex: Array = []
var _grime: Texture2D
var _wheel_positions: Array = []
var _wheel_size := Vector2(96, 96)
var _angle := 0.0
var _phase := 0.0
var _loaded := false
var _flame_t := 0.0
var _flame_seed := 0.0
var _idle_tex: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_idle_tex = UiKit.tex("ui/fx_smoke.png")
	set_process(true)


static func look_from_profile(cid: String, installed: Array, paint: String, condition: Dictionary) -> Dictionary:
	var layers: Array = []
	for pid in installed:
		if not GameData.parts.has(pid):
			continue
		var v := str(GameData.parts[pid].get("visual_layer", ""))
		if v == "light_hood" or v == "aero" or v == "wing" or v == "stripes":
			if not layers.has(v):
				layers.append(v)
	var sport := installed.has("wheels_forged")
	var wear := 0.0
	for s in ["engine", "gearbox", "tires", "body"]:
		wear += float(condition.get(s, 0.0))
	wear /= 400.0
	return {
		"car_id": cid, "paint": paint, "overlays": ["light_hood", "aero", "wing", "stripes"].filter(func(x): return layers.has(x)),
		"sport": sport, "grime": clampf(wear * 1.15, 0.0, 0.85)
	}


static func look_from_build(cid: String, parts: Array, paint: String) -> Dictionary:
	var layers: Array = []
	for pid in parts:
		if not GameData.parts.has(pid):
			continue
		var v := str(GameData.parts[pid].get("visual_layer", ""))
		if v in ["light_hood", "aero", "wing", "stripes"] and not layers.has(v):
			layers.append(v)
	return {
		"car_id": cid, "paint": paint, "overlays": ["light_hood", "aero", "wing", "stripes"].filter(func(x): return layers.has(x)),
		"sport": parts.has("wheels_forged"), "grime": 0.04
	}


func apply_look(look: Dictionary) -> void:
	var cid := str(look.get("car_id", ""))
	var new_paint := str(look.get("paint", "sunset"))
	var new_overlays: Array = look.get("overlays", [])
	var new_sport := bool(look.get("sport", false))
	grime_opacity = float(look.get("grime", 0.0))
	if cid == car_id and new_paint == paint_id and new_overlays == overlays and new_sport == sport_wheels and _loaded:
		queue_redraw()
		return
	car_id = cid
	paint_id = new_paint
	overlays = new_overlays.duplicate()
	sport_wheels = new_sport
	_flame_seed = float(cid.hash() % 97) * 0.13
	_load_textures()


func _load_textures() -> void:
	_loaded = false
	var meta: Dictionary = GameData.car_visual(car_id)
	if meta.is_empty():
		return
	_body = UiKit.tex(str(meta["body"]).format({"paint": paint_id}))
	_wheel = UiKit.tex(meta["wheel_sport"] if sport_wheels else meta["wheel"])
	_grime = UiKit.tex(meta["grime"])
	_wheel_positions = meta["wheel_positions"]
	_wheel_size = Vector2(meta["wheel_size"][0], meta["wheel_size"][1])
	# pitch around the rear wheel's ground contact point
	if _wheel_positions.size() > 0:
		pitch_pivot = Vector2(float(_wheel_positions[0][0]), float(_wheel_positions[0][1]) + WHEEL_R)
	_overlay_tex.clear()
	for layer in overlays:
		var rel := str(meta["overlay"]).format({"layer": layer, "paint": paint_id})
		if ResourceLoader.exists("res://assets/generated/" + rel):
			_overlay_tex.append(UiKit.tex(rel))
	_loaded = true
	queue_redraw()


func trigger_flame(secs: float = 0.14) -> void:
	flame_time = secs
	_flame_t = secs
	queue_redraw()


func rear_wheel_ground() -> Vector2:
	## Local position of the rear tyre contact patch (in sprite pixels).
	if _wheel_positions.size() > 0:
		return Vector2(float(_wheel_positions[0][0]), float(_wheel_positions[0][1]) + WHEEL_R)
	return Vector2(118.0, 182.0)


func front_wheel_ground() -> Vector2:
	if _wheel_positions.size() > 1:
		return Vector2(float(_wheel_positions[1][0]), float(_wheel_positions[1][1]) + WHEEL_R)
	return Vector2(372.0, 182.0)


func exhaust_local() -> Vector2:
	return Vector2(29.0, 166.0)


func _process(delta: float) -> void:
	var changed := false
	if absf(wheel_speed) > 0.001:
		_angle = fmod(_angle + wheel_speed * delta, TAU)
		changed = true
	if bob_amp > 0.001:
		_phase = fmod(_phase + delta * bob_speed, TAU * 1000.0)
		changed = true
	if flame_time > 0.0:
		flame_time = maxf(0.0, flame_time - delta)
		_flame_t = flame_time
		changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	if not _loaded or _body == null:
		return
	var bob := sin(_phase) * bob_amp
	var tsec := Time.get_ticks_msec() * 0.001
	# wheels first (behind the body, revealed through arch holes)
	for wp in _wheel_positions:
		var pos := Vector2(float(wp[0]), float(wp[1]) + bob)
		draw_set_transform(pos, _angle, Vector2.ONE)
		draw_texture(_wheel, -_wheel_size * 0.5)
		# circular motion blur ring at speed
		if wheel_blur and absf(wheel_speed) > 26.0:
			var k := clampf((absf(wheel_speed) - 26.0) / 70.0, 0.0, 1.0)
			draw_arc(Vector2.ZERO, WHEEL_R - 8.0, 0.0, TAU, 28, Color(0.75, 0.82, 0.9, 0.10 * k), 7.0, true)
			draw_arc(Vector2.ZERO, WHEEL_R - 16.0, 0.0, TAU, 22, Color(0.85, 0.9, 0.96, 0.08 * k), 5.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# body (pitching around the rear contact patch for squat / dive)
	var pivot := pitch_pivot
	draw_set_transform(pivot + Vector2(0.0, bob), -body_pitch, Vector2.ONE)
	draw_texture(_body, -pivot)
	for t in _overlay_tex:
		draw_texture(t, -pivot)
	if _grime != null and grime_opacity > 0.01:
		draw_texture(_grime, -pivot, Color(1, 1, 1, grime_opacity))
	if idle_puffs and _idle_tex != null:
		for i in 3:
			var ph := fposmod(tsec * 0.40 + float(i) / 3.0 + _flame_seed * 0.03, 1.0)
			var px := (29.0 - ph * 32.0) - pivot.x
			var py := (166.0 - ph * 20.0 - ph * ph * 10.0) - pivot.y
			var sz := 11.0 + ph * 28.0
			var al := 0.15 * (1.0 - ph) * clampf(ph * 6.0, 0.0, 1.0)
			draw_texture_rect(_idle_tex, Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), false, Color(0.84, 0.86, 0.92, al))
	if lights_on:
		var glow_tex: Texture2D = UiKit.tex("ui/fx_glow.png")
		var lp: Array = LIGHT_POS.get(car_id, [Vector2(442, 106), Vector2(34, 104)])
		var head: Vector2 = (lp[0] as Vector2) - pivot
		var tail: Vector2 = (lp[1] as Vector2) - pivot
		draw_texture_rect(glow_tex, Rect2(head.x - 36.0, head.y - 23.0, 72.0, 46.0), false, Color(1.0, 0.86, 0.6, 0.5))
		draw_texture_rect(glow_tex, Rect2(tail.x - 27.0, tail.y - 18.0, 54.0, 36.0), false, Color(1.0, 0.26, 0.2, 0.4))
	# exhaust backfire flame (drawn in body space so it follows pitch)
	if flame_time > 0.0:
		_draw_flame(pivot, bob, tsec)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_flame(pivot: Vector2, bob: float, tsec: float) -> void:
	var lf := clampf(flame_time / 0.14, 0.0, 1.0)
	var wob := sin(tsec * 46.0 + _flame_seed) * 0.5 + sin(tsec * 71.0 + _flame_seed * 2.0) * 0.5
	var tip := exhaust_local()
	var base := pivot + Vector2(0.0, bob)
	var p0 := tip - pivot
	# flame shoots backwards (to the left) from the exhaust tip
	var length := (18.0 + 10.0 * lf) * (0.85 + 0.15 * wob)
	draw_circle(base + p0, 16.0 * lf, Color(1.0, 0.62, 0.22, 0.20 * lf))
	var outer := PackedVector2Array([
		base + p0 + Vector2(2.0, 0.0),
		base + p0 + Vector2(-length * 0.45, -5.5 - 1.5 * wob),
		base + p0 + Vector2(-length, 0.5 + 1.8 * wob),
		base + p0 + Vector2(-length * 0.45, 5.5 - 1.5 * wob),
	])
	draw_colored_polygon(outer, Color(1.0, 0.45, 0.12, 0.92 * lf))
	var inner := PackedVector2Array([
		base + p0 + Vector2(1.0, 0.0),
		base + p0 + Vector2(-length * 0.30, -2.8),
		base + p0 + Vector2(-length * 0.66, 0.4 + 0.8 * wob),
		base + p0 + Vector2(-length * 0.30, 2.8),
	])
	draw_colored_polygon(inner, Color(1.0, 0.92, 0.62, 0.96 * lf))
	draw_circle(base + p0 + Vector2(-1.0, 0.0), 2.6 * lf, Color(1, 1, 1, 0.85 * lf))
