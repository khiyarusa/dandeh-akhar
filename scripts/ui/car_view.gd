class_name CarView
extends Control
## Draws a layered pixel car with separate spinning wheels, overlays and grime.

const W := 480.0
const H := 200.0

var car_id := ""
var paint_id := "sunset"
var overlays: Array = []
var sport_wheels := false
var grime_opacity := 0.0
var wheel_speed := 0.0          # rad/s; 0 = parked
var bob_amp := 1.4              # pixels; 0 = still
var bob_speed := 1.7
var glow := false

var _body: Texture2D
var _wheel: Texture2D
var _overlay_tex: Array = []
var _grime: Texture2D
var _wheel_positions: Array = []
var _wheel_size := Vector2(96, 96)
var _angle := 0.0
var _phase := 0.0
var _loaded := false


func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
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
	_load_textures()
	queue_redraw()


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
	_overlay_tex.clear()
	for layer in overlays:
		var rel := str(meta["overlay"]).format({"layer": layer, "paint": paint_id})
		if ResourceLoader.exists("res://assets/generated/" + rel):
			_overlay_tex.append(UiKit.tex(rel))
	_loaded = true


func _process(delta: float) -> void:
	var changed := false
	if absf(wheel_speed) > 0.001:
		_angle = fmod(_angle + wheel_speed * delta, TAU)
		changed = true
	if bob_amp > 0.001:
		_phase = fmod(_phase + delta * bob_speed, TAU * 1000.0)
		changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	if not _loaded or _body == null:
		return
	var bob := sin(_phase) * bob_amp
	var base := Vector2(0.0, bob)
	# wheels first (behind the body, revealed through arch holes)
	for wp in _wheel_positions:
		var pos := base + Vector2(float(wp[0]), float(wp[1]))
		draw_set_transform(pos, _angle, Vector2.ONE)
		draw_texture(_wheel, -_wheel_size * 0.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture(_body, base)
	for t in _overlay_tex:
		draw_texture(t, base)
	if _grime != null and grime_opacity > 0.01:
		draw_texture(_grime, base, Color(1, 1, 1, grime_opacity))
