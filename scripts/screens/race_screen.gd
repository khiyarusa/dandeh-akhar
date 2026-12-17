extends Control
## Side-view drag race: countdown tree, staging, launch window, manual/auto shifts,
## deterministic simulation for player and opponent, HUD, controls and results.

const BASE_X := 286.0
const PLAYER_Y := 398.0
const OPP_Y := 302.0
const PLAYER_SCALE := 0.68
const OPP_SCALE := 0.56
const PX_PER_M := 24.0
const CAR_R := 0.31

const TREE_X := 282.0
const TREE_Y := 10.0
const TREE_W := 62.0
const TREE_H := 148.0
const TREE_CX := 313.0

var app
var params: Dictionary = {}

# setup
var _test := false
var _eid := ""
var _series := ""
var _distance := 402.0
var _opp_id := ""
var _opp_name := ""
var _event_name := ""
var _player_cfg: Dictionary = {}
var _opp_cfg: Dictionary = {}
var _opp_setup: Dictionary = {}
var _psim: DragSim
var _osim: DragSim
var _launch_opt := 3300.0
var _launch_win := 650.0
var _redline := 7000.0
var _max_rpm := 7600.0
var _auto_launch_thr := 0.0
var _auto_launch := false
var _auto_shift := false
var _left_hand := false

# state
var _phase := "countdown"
var _count_t := 0.0
var _go_t := 0.0
var _beat := -1
var _throttle := 0.0
var _launched := false
var _player_offset := 0.0
var _player_time := 0.0
var _opp_time := 0.0
var _win := false
var _finish_timer := 0.0
var _result: Dictionary = {}
var _opened := false
var _flash_t := 0.0
var _last_early := 0
var _last_overrev := 0
var _thr_was_spin := false

# presentation dynamics
var _fx: RaceFx
var _shake := 0.0
var _shake_vec := Vector2.ZERO
var _time := 0.0
var _pitch_p := 0.0
var _pitch_o := 0.0
var _prev_pv := 0.0
var _prev_ov := 0.0
var _smoke_acc := 0.0
var _opp_smoke_acc := 0.0
var _idle_acc := 0.0
var _prev_gear := 0
var _opp_prev_gear := 0
var _tree_sb: StyleBoxFlat

# nodes
var _bg_sky: Texture2D
var _bg_far: Texture2D
var _bg_mid: Texture2D
var _bg_near: Texture2D
var _bg_road: Texture2D
var _bg_fore: Texture2D
var _gantry_tex: Texture2D
var _car_player: CarView
var _car_opp: CarView
var _tach: Tachometer
var _slider: ThrottleSlider
var _lbl_event: Label
var _lbl_remain: Label
var _lbl_timer: Label
var _bar_progress: PixelBar
var _lbl_speed: Label
var _lbl_gear: Label
var _lbl_flash: Label
var _btn_up: Button
var _btn_down: Button
var _btn_auto: Button
var _btn_quit: Button


func _ready() -> void:
	_setup()
	_load_bg()
	_build_car_nodes()
	_fx = RaceFx.new()
	add_child(_fx)
	_build_hud()
	_build_controls()
	app.audio.play_music("race")
	app.audio.engine_start()
	_flash_msg(GameData.tr_key("race_launch_hint"), UiKit.CREAM, 3.2, 16.5)
	_update_hud()
	_update_cars(0.0)


func _zero_cond() -> Dictionary:
	return {"engine": 0.0, "gearbox": 0.0, "tires": 0.0, "body": 0.0}


func _setup() -> void:
	_auto_shift = app.profile.setting("auto_shift")
	_auto_launch = app.profile.setting("auto_launch")
	_left_hand = app.profile.setting("left_hand")
	_eid = str(params.get("event_id", ""))
	_test = bool(params.get("test", false)) or _eid == ""
	_series = str(params.get("series", ""))
	_distance = 402.0
	if not _test:
		var ev: Dictionary = GameData.events[_eid]
		_series = str(ev["series"])
		_distance = float(ev["distance_m"])
		_event_name = GameData.tr_key(ev["name_key"])
		_opp_id = str(ev["opponent"])
		var opp: Dictionary = GameData.opponents[_opp_id]
		_opp_name = GameData.tr_key(opp["name_key"])
		_opp_cfg = BuildCalc.derive(str(opp["car_id"]), opp["parts"], opp["tuning"], _zero_cond(), _distance)
		_opp_setup = BuildCalc.ai_sim_setup(_opp_cfg, opp["ai"], _distance)
		_osim = _opp_setup["sim"]
	else:
		_event_name = GameData.tr_key("test_lane_title")

	var cid: String = app.profile.selected_car()
	_player_cfg = BuildCalc.derive(cid, app.profile.installed(cid), app.profile.tuning(cid), app.profile.condition(cid), _distance)
	_launch_opt = float(_player_cfg["launch_rpm"])
	_launch_win = float(_player_cfg["launch_window_rpm"])
	_redline = float(_player_cfg["redline_rpm"])
	_max_rpm = float(_player_cfg["max_rpm"])
	var cap := minf(float(GameData.balance.get("sim", {}).get("launch", {}).get("max_stage_rpm", 7000.0)), _redline + 200.0)
	var idle := float(_player_cfg["idle_rpm"])
	_auto_launch_thr = clampf((_launch_opt - idle) / maxf(1.0, cap - idle), 0.0, 1.0)
	_psim = DragSim.new(_player_cfg, GameData.balance)
	_psim.race_distance_m = _distance
	_psim.auto_shift = _auto_shift
	_psim.auto_shift_frac = float(GameData.balance.get("sim", {}).get("shift", {}).get("auto_frac", 0.955))
	_psim.auto_shift_jitter = 0.0
	_psim.auto_shift_seed = 0


func _load_bg() -> void:
	_bg_sky = UiKit.tex("bg/bg_sky.png")
	_bg_far = UiKit.tex("bg/bg_far.png")
	_bg_mid = UiKit.tex("bg/bg_mid.png")
	_bg_near = UiKit.tex("bg/bg_near.png")
	_bg_road = UiKit.tex("bg/bg_road.png")
	_bg_fore = UiKit.tex("bg/bg_fore.png")
	_gantry_tex = UiKit.tex("bg/gantry.png")


func _build_car_nodes() -> void:
	var cid: String = app.profile.selected_car()
	_car_player = CarView.new()
	_car_player.position = Vector2(BASE_X, PLAYER_Y)
	_car_player.scale = Vector2(PLAYER_SCALE, PLAYER_SCALE)
	_car_player.bob_amp = 0.6
	_car_player.lights_on = true
	_car_player.apply_look(CarView.look_from_profile(cid, app.profile.installed(cid), app.profile.paint(cid), app.profile.condition(cid)))
	add_child(_car_player)
	if not _test and GameData.opponents.has(_opp_id):
		var opp: Dictionary = GameData.opponents[_opp_id]
		_car_opp = CarView.new()
		_car_opp.position = Vector2(BASE_X, OPP_Y)
		_car_opp.scale = Vector2(OPP_SCALE, OPP_SCALE)
		_car_opp.bob_amp = 0.5
		_car_opp.lights_on = true
		_car_opp.apply_look(CarView.look_from_build(str(opp["car_id"]), opp["parts"], str(opp["paint"])))
		add_child(_car_opp)


func _glass_sbox(radius: int = 12, shadow: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.anti_aliasing = true
	s.bg_color = Color(0.04, 0.062, 0.10, 0.92)
	s.border_color = Color(0.2, 0.28, 0.4, 0.9)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.32)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, 3)
	return s


func _glass(x: float, y: float, w: float, h: float) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _glass_sbox(12, 8))
	p.position = Vector2(x, y); p.size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


func _build_hud() -> void:
	# left: event + timer + remaining + progress
	var lp := _glass(12, 10, 252, 62)
	_lbl_event = UiKit.lbl(_event_name, 14, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	_lbl_event.position = Vector2(8, 4); _lbl_event.size = Vector2(130, 22); _lbl_event.clip_text = true
	lp.add_child(_lbl_event)
	_lbl_timer = UiKit.lbl("۰٫۰۰", 14, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_timer.position = Vector2(148, 4); _lbl_timer.size = Vector2(94, 22); _lbl_timer.clip_text = true
	lp.add_child(_lbl_timer)
	_lbl_remain = UiKit.lbl("", 10.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	_lbl_remain.position = Vector2(10, 25); _lbl_remain.size = Vector2(232, 17)
	lp.add_child(_lbl_remain)
	_bar_progress = PixelBar.new()
	_bar_progress.position = Vector2(10, 45); _bar_progress.size = Vector2(232, 6)
	_bar_progress.show_ticks = false
	_bar_progress.fill_color = UiKit.AMBER
	lp.add_child(_bar_progress)

	# right: speed + gear
	var rp := _glass(698, 10, 250, 74)
	var gl := UiKit.lbl(GameData.tr_key("race_gear"), 10.5, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_CENTER)
	gl.position = Vector2(12, 5); gl.size = Vector2(62, 16)
	rp.add_child(gl)
	_lbl_gear = UiKit.lbl("۱", 27, UiKit.AMBER_BRIGHT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_gear.position = Vector2(12, 21); _lbl_gear.size = Vector2(62, 44)
	rp.add_child(_lbl_gear)
	var vdiv := ColorRect.new(); vdiv.color = UiKit.LINE
	vdiv.position = Vector2(84, 12); vdiv.size = Vector2(1, 50)
	vdiv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp.add_child(vdiv)
	_lbl_speed = UiKit.lbl("۰", 38, UiKit.CREAM, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	_lbl_speed.position = Vector2(94, 2); _lbl_speed.size = Vector2(146, 44)
	rp.add_child(_lbl_speed)
	var unit := UiKit.lbl(GameData.tr_key("unit_kmh"), 10.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	unit.position = Vector2(94, 46); unit.size = Vector2(146, 17)
	rp.add_child(unit)

	# tachometer
	_tach = Tachometer.new()
	_tach.position = Vector2(354, 10); _tach.size = Vector2(252, 146)
	add_child(_tach)

	# flash / feedback text
	_lbl_flash = UiKit.title("", 26, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_flash.position = Vector2(140, 162); _lbl_flash.size = Vector2(680, 56)
	_lbl_flash.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_flash.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_lbl_flash.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_lbl_flash)

	# quit + auto shift toggle under the left HUD
	_btn_quit = UiKit.btn(GameData.tr_key("race_quit_short"), "pill", "close", Vector2(88, 32), 12.5)
	_btn_quit.position = Vector2(12, 80); _btn_quit.size = Vector2(88, 32)
	_btn_quit.add_theme_constant_override("icon_max_width", 14)
	_btn_quit.pressed.connect(_ask_quit)
	add_child(_btn_quit)
	_btn_auto = UiKit.btn(GameData.tr_key("race_auto_shift_on") if _auto_shift else GameData.tr_key("race_auto_shift_off"), "pill_active" if _auto_shift else "pill", "auto", Vector2(160, 32), 12.5)
	_btn_auto.position = Vector2(106, 80); _btn_auto.size = Vector2(160, 32)
	_btn_auto.add_theme_constant_override("icon_max_width", 15)
	_btn_auto.pressed.connect(_toggle_auto)
	add_child(_btn_auto)


func _add_shift_content(b: Button, symbol: String, caption: String, sym_col: Color, cap_col: Color) -> void:
	var sl := UiKit.lbl(symbol, 46, sym_col, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	sl.position = Vector2(0, 4); sl.size = Vector2(92, 58)
	sl.add_theme_constant_override("shadow_offset_y", 0)
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sl)
	var cl := UiKit.lbl(caption, 10.5, cap_col, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	cl.position = Vector2(3, 74); cl.size = Vector2(86, 20)
	cl.clip_text = true
	cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cl)


func _build_controls() -> void:
	var thr_x := 14.0 if _left_hand else 846.0
	var gear_x := 960.0 - 14.0 - 192.0 if _left_hand else 16.0
	_slider = ThrottleSlider.new()
	_slider.position = Vector2(thr_x, 284)
	_slider.size = Vector2(100, 242)
	_slider.value_changed.connect(func(v: float): _throttle = v)
	add_child(_slider)

	_btn_down = UiKit.btn("", "normal", "", Vector2(92, 106), 30)
	_btn_down.position = Vector2(gear_x, 414); _btn_down.size = Vector2(92, 106)
	_btn_down.tooltip_text = GameData.tr_key("race_shift_down")
	_add_shift_content(_btn_down, "−", GameData.tr_key("race_shift_down"), UiKit.CREAM, UiKit.DIM)
	_btn_down.pressed.connect(_on_shift_down)
	add_child(_btn_down)
	_btn_up = UiKit.btn("", "accent", "", Vector2(92, 106), 30)
	_btn_up.position = Vector2(gear_x + 100, 414); _btn_up.size = Vector2(92, 106)
	_btn_up.tooltip_text = GameData.tr_key("race_shift_up")
	_add_shift_content(_btn_up, "+", GameData.tr_key("race_shift_up"), UiKit.INK, Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.8))
	_btn_up.pressed.connect(_on_shift_up)
	add_child(_btn_up)


func on_leave() -> void:
	app.audio.squeal_set(false)
	app.audio.stop_all_race()


func _ask_quit() -> void:
	app.show_modal(GameData.tr_key("race_quit_title"), GameData.tr_key("race_quit_body"), [
		{"text": GameData.tr_key("race_stay"), "style": "accent"},
		{"text": GameData.tr_key("race_quit"), "style": "danger", "action": Callable(self, "_quit_race")},
	])


func _quit_race() -> void:
	if _test:
		app.show_screen("tuning", {}, false)
	else:
		app.show_screen("events", {"series": _series, "event": _eid}, false)


func _toggle_auto() -> void:
	_auto_shift = not _auto_shift
	app.profile.set_setting("auto_shift", _auto_shift)
	app.save_game()
	if _psim != null:
		_psim.auto_shift = _auto_shift
	_btn_auto.text = GameData.tr_key("race_auto_shift_on") if _auto_shift else GameData.tr_key("race_auto_shift_off")
	UiKit.apply_button_style(_btn_auto, "pill_active" if _auto_shift else "pill")


func _on_shift_up() -> void:
	if _phase != "racing" or not _launched or _psim == null:
		return
	if _auto_shift:
		return
	_psim.request_shift_up()


func _on_shift_down() -> void:
	if _phase != "racing" or not _launched or _psim == null:
		return
	if _auto_shift:
		return
	_psim.request_shift_down()


func _unhandled_input(event: InputEvent) -> void:
	if app == null or app._modal != null:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.is_action_pressed("throttle_up"):
			if _slider != null:
				_slider.value = 1.0
			get_viewport().set_input_as_handled()
		elif k.is_action_released("throttle_up"):
			if _slider != null:
				_slider.value = 0.0
			get_viewport().set_input_as_handled()
		elif k.is_action_pressed("shift_up") and not k.echo:
			_on_shift_up()
		elif k.is_action_pressed("shift_down") and not k.echo:
			_on_shift_down()


# ------------------------------------------------------------------ simulation flow
func _stage_rpm() -> float:
	if _auto_launch:
		return _launch_opt
	return BuildCalc.stage_rpm(_player_cfg, _throttle)


func _throttle_eff() -> float:
	if _auto_launch and (_phase == "countdown" or (_phase == "racing" and not _launched)):
		return _auto_launch_thr
	return _throttle


func _current_rpm() -> float:
	if _phase == "countdown" or (_phase == "racing" and not _launched):
		return _stage_rpm()
	if _launched and _psim != null:
		return _psim.rpm
	return float(_player_cfg.get("idle_rpm", 900.0))


func _flash_msg(text: String, color: Color, secs: float = 1.2, size: int = 26) -> void:
	if _lbl_flash == null:
		return
	_lbl_flash.text = text
	_lbl_flash.add_theme_color_override("font_color", color)
	_lbl_flash.add_theme_font_size_override("font_size", size)
	_lbl_flash.modulate.a = 1.0
	_flash_t = secs


func _launch_player(reaction: float, launch_rpm_value: float, quality: String) -> void:
	if _launched:
		return
	_player_offset = reaction
	_last_early = 0
	_last_overrev = 0
	_psim.start(0.0, launch_rpm_value, quality)
	_psim.auto_shift = _auto_shift
	_launched = true
	_prev_gear = _psim.gear
	_shake = maxf(_shake, 0.5)
	match quality:
		"perfect":
			_flash_msg(GameData.tr_key("race_perfect"), UiKit.GREEN, 1.3)
			_shake = maxf(_shake, 0.9)
			_emit_launch_smoke(7)
		"spin":
			_flash_msg(GameData.tr_key("race_spin"), UiKit.RED, 1.3)
			_shake = maxf(_shake, 1.3)
			_emit_launch_smoke(16)
		"bog":
			_flash_msg(GameData.tr_key("race_bog"), UiKit.RED, 1.3)
			_emit_launch_smoke(3)
		_:
			_flash_msg(GameData.tr_key("opp_launch_good"), UiKit.AMBER, 1.0)
			_emit_launch_smoke(5)


func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(0.0, _shake - delta * 3.4)
	_shake_vec = Vector2(sin(_time * 87.0), cos(_time * 71.0)) * _shake
	if _lbl_flash != null and _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0 and _lbl_flash.text != "":
			_lbl_flash.text = ""
	if app == null or app._modal != null:
		return
	if _phase == "countdown":
		_process_countdown(delta)
	elif _phase == "racing":
		_process_racing(delta)
	elif _phase == "finish":
		_finish_timer -= delta
		_tick_audio()
		if _finish_timer <= 0.0 and not _opened:
			_opened = true
			app.open_result(_result)
			return
	_update_hud()
	_update_cars(delta)
	queue_redraw()


func _emit_exhaust(view: CarView, sc: float, strength: float = 1.0) -> void:
	if view == null or _fx == null:
		return
	var p: Vector2 = view.position + view.exhaust_local() * sc + Vector2(-4.0 * sc, 0.0)
	_fx.add_smoke(p, Vector2(-(22.0 + 26.0 * _fx.rnd()) * sc * 2.0 + 18.0, -(8.0 + 10.0 * _fx.rnd())),
		5.0 * sc * 2.0, 20.0 * sc * 2.0, 0.55 + 0.25 * _fx.rnd(), 0.22 * strength, Color(0.82, 0.84, 0.9))


func _emit_launch_smoke(count: int) -> void:
	if _fx == null:
		return
	var base: Vector2 = _car_player.position + _car_player.rear_wheel_ground() * PLAYER_SCALE + Vector2(-10.0, -6.0)
	for i in count:
		_fx.add_smoke(base + Vector2(_fx.rnd_range(-10.0, 18.0), _fx.rnd_range(-8.0, 4.0)),
			Vector2(-(80.0 + 170.0 * _fx.rnd()), -(14.0 + 48.0 * _fx.rnd())),
			15.0 + 9.0 * _fx.rnd(), 66.0 + 34.0 * _fx.rnd(), 0.66 + 0.34 * _fx.rnd(), 0.5 + 0.14 * _fx.rnd())


func _emit_tyre_smoke(view: CarView, sc: float, amount: float) -> void:
	if view == null or _fx == null:
		return
	var base: Vector2 = view.position + view.rear_wheel_ground() * sc + Vector2(-9.0, -7.0)
	for i in 2:
		_fx.add_smoke(base + Vector2(_fx.rnd_range(-8.0, 12.0), _fx.rnd_range(-7.0, 3.0)),
			Vector2(-(70.0 + 140.0 * _fx.rnd()) * sc * 1.6, -(10.0 + 34.0 * _fx.rnd()) * sc * 1.9),
			(14.0 + 8.0 * _fx.rnd()) * sc * 1.5, (58.0 + 32.0 * _fx.rnd()) * sc * 1.6, 0.62 + 0.32 * _fx.rnd(), amount + 0.06)


func _process_countdown(delta: float) -> void:
	_count_t += delta
	_idle_acc += delta
	if _idle_acc >= 0.24:
		_idle_acc -= 0.24
		_emit_exhaust(_car_player, PLAYER_SCALE, 1.0)
		if _car_opp != null:
			_emit_exhaust(_car_opp, OPP_SCALE, 0.8)
	var beat := int(minf(_count_t, 3.0))
	if beat != _beat:
		_beat = beat
		app.audio.play("beep" if beat < 3 else "go")
	if _count_t >= 3.0:
		_phase = "racing"
		_go_t = 0.0
		_flash_msg(GameData.tr_key("race_go"), UiKit.GREEN, 0.9, 42)
		if _auto_launch:
			if _slider != null:
				_slider.value = 1.0
			_throttle = 1.0
			_launch_player(0.0, _launch_opt, "perfect")
		elif _throttle >= 0.25:
			var lr := BuildCalc.stage_rpm(_player_cfg, _throttle)
			_launch_player(0.0, lr, BuildCalc.launch_quality(_player_cfg, lr))
		else:
			_flash_msg(GameData.tr_key("race_press_launch"), UiKit.AMBER, 1.8, 22)
	_tick_audio()


func _process_racing(delta: float) -> void:
	_go_t += delta
	if not _launched:
		if _throttle >= 0.25:
			var lr := BuildCalc.stage_rpm(_player_cfg, _throttle)
			_launch_player(_go_t, lr, BuildCalc.launch_quality(_player_cfg, lr))
	else:
		var auto_now: bool = app.profile.setting("auto_shift")
		if _psim.auto_shift != auto_now:
			_psim.auto_shift = auto_now
		_psim.advance(delta, _throttle)
		if _psim.gear > _prev_gear:
			_car_player.trigger_flame(0.15)
			_shake = maxf(_shake, 0.42)
			_emit_tyre_smoke(_car_player, PLAYER_SCALE, 0.3)
		_prev_gear = _psim.gear
		if not _psim.finished and (_psim.wheelspin_active or (_psim.launch_quality == "spin" and _psim.t < 1.0)):
			_smoke_acc += delta
			while _smoke_acc >= 0.03:
				_smoke_acc -= 0.03
				_emit_tyre_smoke(_car_player, PLAYER_SCALE, 0.4)
		else:
			_smoke_acc = 0.0
		if _psim.early_shifts > _last_early:
			_last_early = _psim.early_shifts
			_flash_msg(GameData.tr_key("race_early_shift"), UiKit.RED, 0.9, 22)
		if _psim.overrev_events > _last_overrev:
			_last_overrev = _psim.overrev_events
			_flash_msg(GameData.tr_key("race_overrev"), UiKit.RED, 0.9, 22)
	if _osim != null and not _osim.finished:
		_osim.advance(delta, 1.0)
		if _car_opp != null:
			if _osim.gear > _opp_prev_gear:
				_car_opp.trigger_flame(0.13)
				_emit_tyre_smoke(_car_opp, OPP_SCALE, 0.28)
			_opp_prev_gear = _osim.gear
			if _osim.wheelspin_active:
				_opp_smoke_acc += delta
				while _opp_smoke_acc >= 0.035:
					_opp_smoke_acc -= 0.035
					_emit_tyre_smoke(_car_opp, OPP_SCALE, 0.3)
			else:
				_opp_smoke_acc = 0.0
	_tick_audio()
	if _launched and _psim.finished and (_osim == null or _osim.finished):
		_finish_race()


func _tick_audio() -> void:
	if _phase == "countdown" or (_phase == "racing" and not _launched):
		app.audio.engine_update(_stage_rpm(), _throttle_eff())
		app.audio.squeal_set(false)
	elif _launched and _psim != null:
		var squeal := (not _psim.finished) and (_psim.wheelspin_active or (_psim.launch_quality == "spin" and _psim.t < 1.0))
		app.audio.squeal_set(squeal, 1.0)
		app.audio.engine_update(_psim.rpm, _throttle)


func _finish_race() -> void:
	if _phase == "finish":
		return
	_phase = "finish"
	_finish_timer = 1.25
	_player_time = _player_offset + _psim.finish_time
	_opp_time = _osim.finish_time if _osim != null else 0.0
	_win = (not _test) and _player_time <= _opp_time + 0.0005
	app.audio.squeal_set(false)
	app.audio.stop_all_race()
	app.audio.play("finish")
	_flash_msg(GameData.tr_key("race_finish"), UiKit.AMBER, 5.0, 38)
	_shake = maxf(_shake, 1.1)
	if _fx != null:
		var burst_pos: Vector2 = _car_player.position + Vector2(430.0, 96.0) * PLAYER_SCALE
		if _win:
			_fx.burst(burst_pos, 34)
		else:
			_fx.burst(burst_pos, 16, [Color("#ffd27d"), Color("#fff3d6"), Color("#b9c6d6")])
	_prepare_result()


func _prepare_result() -> void:
	var pr: Dictionary = _psim.result_dict()
	var payload := {
		"event_id": _eid, "test": _test, "win": _win, "time": _player_time,
		"trap_speed": float(pr["trap_speed"]), "early_shifts": int(pr["early_shifts"]),
		"overrev_events": int(pr["overrev_events"])
	}
	var before := {}
	for sid in GameData.series_list:
		before[sid] = app.profile.series_unlocked(sid)
	var payout: Dictionary = app.profile.apply_race_result(payload)
	var unlocked: Array = []
	for sid in GameData.series_list:
		if app.profile.series_unlocked(sid) and not bool(before.get(sid, false)):
			unlocked.append(sid)
	if _eid != "" and GameData.events.has(_eid):
		payout["event_best_et"] = float(app.profile.event_state(_eid).get("best_et", 0.0))
	app.save_game()
	_result = {
		"test": _test, "event_id": _eid, "series": _series, "distance_m": _distance, "win": _win,
		"time": _player_time, "reaction": _player_offset, "trap_speed": float(pr["trap_speed"]),
		"top_speed": float(pr["top_speed"]), "launch_quality": str(pr["launch_quality"]),
		"why_key": str(pr["why_key"]), "why_args": pr["why_args"],
		"early_shifts": int(pr["early_shifts"]), "overrev_events": int(pr["overrev_events"]),
		"opp_time": _opp_time, "opp_reaction": float(_opp_setup.get("reaction", 0.0)) if not _test else 0.0,
		"opponent_id": _opp_id, "payout": payout, "unlocked_series": unlocked,
		"new_best": bool(payout.get("new_best", false)), "first_win": bool(payout.get("first_win", false)),
		"series_completed": bool(payout.get("series_completed", false))
	}


# ------------------------------------------------------------------ presentation
func _player_dist() -> float:
	if _launched and _psim != null:
		return _psim.distance
	return 0.0


func _update_hud() -> void:
	if _tach == null:
		return
	var rpm := _current_rpm()
	var heat := 0.0
	if _launched and _psim != null:
		heat = _psim.heat / maxf(1.0, float(GameData.balance.get("sim", {}).get("heat", {}).get("limit", 100.0)))
	var show_launch := _phase == "countdown" or (_phase == "racing" and not _launched)
	_tach.set_state(rpm, _redline, _max_rpm, _launch_opt, _launch_win, show_launch, heat)
	var pdist := _player_dist()
	var remain := maxf(0.0, _distance - pdist)
	if _test:
		_lbl_remain.text = GameData.tr_key("race_test_hud") + "  •  " + GameData.num(remain, 0) + " " + GameData.tr_key("unit_m")
	else:
		_lbl_remain.text = GameData.tr_key("race_vs") + " " + _opp_name + "  •  " + GameData.num(remain, 0) + " " + GameData.tr_key("unit_m")
	var clock := 0.0
	if _phase == "racing":
		clock = _go_t
	elif _phase == "finish":
		clock = _player_time
	_lbl_timer.text = GameData.num(clock, 2)
	_bar_progress.value = clampf(pdist / maxf(1.0, _distance), 0.0, 1.0)
	var spd := 0.0
	if _launched and _psim != null:
		spd = _psim.speed * 3.6
	_lbl_speed.text = GameData.num(spd, 0)
	var gear := 1
	if _launched and _psim != null:
		gear = _psim.gear + 1
	_lbl_gear.text = GameData.num(float(gear), 0)
	if _btn_auto != null:
		_btn_auto.text = GameData.tr_key("race_auto_shift_on") if _auto_shift else GameData.tr_key("race_auto_shift_off")


func _update_cars(delta: float) -> void:
	if _car_player == null:
		return
	var dt := maxf(delta, 0.0001)
	var pv := 0.0
	var pspin := 0.0
	if _launched and _psim != null:
		pv = _psim.speed
		pspin = 16.0 if (_psim.wheelspin_active or (_psim.launch_quality == "spin" and _psim.t < 0.8)) else 0.0
	if _phase == "finish":
		pv *= 0.55
		pspin = 0.0
	var p_acc := (pv - _prev_pv) / dt
	_prev_pv = pv
	# visual weight transfer: nose lifts under hard acceleration, dips on braking
	var p_target := clampf(p_acc * 0.0052, -0.022, 0.055)
	if _launched and _psim != null and not _psim.finished:
		if _psim.wheelspin_active or (_psim.launch_quality == "spin" and _psim.t < 0.9):
			p_target += 0.022
		if _psim.gear == 0 and _psim.t < 0.55:
			p_target += 0.028
	if _phase == "countdown":
		p_target = 0.0
	_pitch_p = lerpf(_pitch_p, p_target, clampf(dt * 7.5, 0.0, 1.0))
	_car_player.body_pitch = _pitch_p
	_car_player.wheel_speed = pv / CAR_R + pspin
	_car_player.bob_amp = 0.5 + minf(1.1, pv * 0.035)
	_car_player.bob_speed = 1.7 + pv * 0.26
	_car_player.position = Vector2(BASE_X, PLAYER_Y) + _shake_vec * 0.35
	if _car_opp != null and _osim != null:
		var ov: float = _osim.speed * (0.55 if _phase == "finish" else 1.0)
		var ospin := 14.0 if _osim.wheelspin_active else 0.0
		var o_acc := (ov - _prev_ov) / dt
		_prev_ov = ov
		var o_target := clampf(o_acc * 0.005, -0.02, 0.05)
		if _osim.wheelspin_active and not _osim.finished:
			o_target += 0.02
		if _phase == "countdown":
			o_target = 0.0
		_pitch_o = lerpf(_pitch_o, o_target, clampf(dt * 7.0, 0.0, 1.0))
		_car_opp.body_pitch = _pitch_o
		_car_opp.wheel_speed = ov / CAR_R + ospin
		_car_opp.bob_amp = 0.45 + minf(0.9, ov * 0.03)
		_car_opp.bob_speed = 1.7 + ov * 0.24
		var lead: float = _osim.distance - _player_dist()
		_car_opp.position.x = clampf(BASE_X + lead * PX_PER_M, -150.0, 760.0) + _shake_vec.x * 0.3
		_car_opp.position.y = OPP_Y + _shake_vec.y * 0.3


func _draw_tiled(tex: Texture2D, offset: float) -> void:
	if tex == null:
		return
	var x := -fposmod(offset, 960.0)
	draw_texture(tex, Vector2(x, 0.0))
	draw_texture(tex, Vector2(x + 960.0, 0.0))


func _draw() -> void:
	if _bg_sky == null:
		return
	var pd := _player_dist()
	var pv := 0.0
	if _launched and _psim != null:
		pv = _psim.speed
	# --- scene layers with subtle screen shake
	draw_set_transform(_shake_vec, 0.0, Vector2.ONE)
	draw_texture(_bg_sky, Vector2.ZERO)
	_draw_tiled(_bg_far, pd * 0.9)
	_draw_tiled(_bg_mid, pd * 2.2)
	_draw_tiled(_bg_near, pd * 5.4)
	_draw_tiled(_bg_road, pd * PX_PER_M)
	_draw_tiled(_bg_fore, pd * 30.0)

	# start line (world x = 0) and finish gantry + checkered strip
	var sx := BASE_X + (0.0 - pd) * PX_PER_M - 12.0
	if sx > -70.0 and sx < 1000.0:
		for row in range(15):
			for col in range(3):
				var scy := 388.0 + row * 10.0
				var scol := Color(0.92, 0.9, 0.84, 0.92) if (row + col) % 2 == 0 else Color(0.07, 0.09, 0.12, 0.94)
				draw_rect(Rect2(sx + col * 6.0, scy, 6.0, 10.0), scol)
	var gx := BASE_X + (_distance - pd) * PX_PER_M - 140.0
	if gx > -320.0 and gx < 1000.0:
		draw_texture(_gantry_tex, Vector2(gx, 96.0))
		var fx_line := gx + 140.0 - 8.0
		for row in range(15):
			for col in range(3):
				var cy := 388.0 + row * 10.0
				var colr := Color("#f2efe6") if (row + col) % 2 == 0 else Color("#111419")
				draw_rect(Rect2(fx_line + col * 6.0, cy, 6.0, 10.0), colr)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- speed streaks over the city / road at high speed
	if pv > 26.0:
		var sk := clampf((pv - 26.0) / 46.0, 0.0, 1.0)
		var tick := floorf(_time * 24.0)
		for i in 11:
			var h1 := sin(float(i) * 12.9898 + tick * 3.13) * 43758.5453
			var fy := h1 - floorf(h1)
			var y := 188.0 + fy * 306.0
			var h2 := sin(float(i) * 78.233 + tick * 1.71) * 24634.6345
			var fx2 := h2 - floorf(h2)
			var ln := 54.0 + fx2 * 130.0
			var x := 960.0 + 120.0 - fposmod(_time * (760.0 + fx2 * 520.0) + float(i) * 173.0, 1200.0)
			draw_line(Vector2(x, y), Vector2(x + ln, y), Color(1.0, 0.96, 0.88, (0.05 + 0.12 * sk) * (0.5 + 0.5 * fx2)), 1.6, true)

	# --- gradients for HUD / control legibility
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(960, 0), Vector2(960, 46), Vector2(0, 46)]),
		PackedColorArray([Color(0.02, 0.03, 0.05, 0.5), Color(0.02, 0.03, 0.05, 0.5), Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.0)])
	)
	draw_polygon(
		PackedVector2Array([Vector2(0, 372), Vector2(960, 372), Vector2(960, 540), Vector2(0, 540)]),
		PackedColorArray([Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.52), Color(0.02, 0.03, 0.05, 0.52)])
	)

	# --- drag tree housing + lights
	if _tree_sb == null:
		_tree_sb = _glass_sbox(16, 8)
	draw_style_box(_tree_sb, Rect2(TREE_X, TREE_Y, TREE_W, TREE_H))
	var lit_ambers := 0
	if _phase == "countdown":
		lit_ambers = int(clampf(floorf(_count_t) + 1.0, 0.0, 3.0))
	var green_on := _phase == "racing" or _phase == "finish"
	for i in 4:
		var cy2 := 36.0 + i * 30.0
		var cx := TREE_CX
		var col := UiKit.AMBER if i < 3 else UiKit.GREEN
		var on := false
		if i < 3:
			on = _phase == "countdown" and i < lit_ambers
		else:
			on = green_on
		if on:
			draw_circle(Vector2(cx, cy2), 18.0, Color(col.r, col.g, col.b, 0.2))
			draw_circle(Vector2(cx, cy2), 14.0, Color("#080c13"))
			draw_circle(Vector2(cx, cy2), 11.5, col)
			draw_circle(Vector2(cx - 3.0, cy2 - 3.0), 3.8, Color(1, 1, 1, 0.72))
		else:
			draw_circle(Vector2(cx, cy2), 14.0, Color("#080c13"))
			draw_circle(Vector2(cx, cy2), 11.5, col.darkened(0.78))
			draw_arc(Vector2(cx, cy2), 12.5, 0.0, TAU, 24, Color("#263348"), 1.2, true)
