extends Control
## Tuning: live sliders + dyno graph + performance estimates.

var app
var params: Dictionary = {}
var _car: CarView
var _graph: CurveGraph
var _vals: Dictionary = {}
var _stat_vals: Dictionary = {}
var _sliders: Dictionary = {}
var _summary: Dictionary = {}
var _cfg: Dictionary = {}


func _ready() -> void:
	_build()


func _build() -> void:
	var cid: String = app.profile.selected_car()
	var installed: Array = app.profile.installed(cid)
	var cond: Dictionary = app.profile.condition(cid)
	var paint: String = app.profile.paint(cid)
	var tuning: Dictionary = app.profile.tuning(cid)
	var t_bal: Dictionary = GameData.balance.get("sim", {}).get("tuning", {})

	var glow := TextureRect.new()
	glow.texture = UiKit.tex("ui/ui_glow.png")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(40, 150); glow.size = Vector2(440, 180)
	glow.modulate = Color(1, 0.85, 0.62, 0.2)
	add_child(glow)
	_car = CarView.new()
	_car.position = Vector2(22, 76)
	_car.bob_amp = 1.0
	_car.apply_look(CarView.look_from_profile(cid, installed, paint, cond))
	add_child(_car)
	var nm := UiKit.title(GameData.car_name(cid), 22, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	nm.position = Vector2(16, 284); nm.size = Vector2(500, 28)
	add_child(nm)

	# ---------------- sliders panel
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 314); lp.size = Vector2(514, 218)
	add_child(lp)
	var lv := UiKit.vbox(5)
	lp.add_child(lv)
	# final drive
	_add_slider(lv, "final_drive", "tuning_final_drive", float(t_bal.get("final_drive_min", 3.2)), float(t_bal.get("final_drive_max", 4.9)), 0.01, float(tuning["final_drive"]), "tuning_final_long", "tuning_final_short", 2, "")
	# tire pressure
	_add_slider(lv, "tire_pressure", "tuning_tire_pressure", float(t_bal.get("tire_pressure_min", 0.85)), float(t_bal.get("tire_pressure_max", 1.15)), 0.01, float(tuning["tire_pressure"]), "tuning_pressure_low", "tuning_pressure_high", 2, GameData.tr_key("unit_bar"))
	# boost
	var has_turbo := false
	for pid in installed:
		if GameData.parts.has(pid) and float(GameData.parts[pid].get("modifiers", {}).get("boost_bar", 0.0)) > 0.0:
			has_turbo = true
	_add_slider(lv, "boost", "tuning_boost", 0.0, 1.0, 0.05, float(tuning["boost"]), "", "", 0, "٪", not has_turbo)
	if not has_turbo:
		lv.add_child(UiKit.lbl(GameData.tr_key("tuning_no_turbo"), 12, UiKit.AMBER, "regular", HORIZONTAL_ALIGNMENT_RIGHT))

	# ---------------- right: graph + stats
	var rp := UiKit.panel("ui_panel")
	rp.position = Vector2(544, 64); rp.size = Vector2(400, 468)
	add_child(rp)
	var rv := UiKit.vbox(6)
	rp.add_child(rv)
	var head := UiKit.hbox(8)
	head.add_child(UiKit.lbl(GameData.tr_key("tuning_curve_title"), 16, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(UiKit.spacer(0, 0, true, false))
	head.add_child(_legend(UiKit.TEAL, "tuning_curve_power"))
	head.add_child(_legend(UiKit.AMBER, "tuning_curve_torque"))
	rv.add_child(head)
	_graph = CurveGraph.new()
	_graph.custom_minimum_size = Vector2(360, 150)
	rv.add_child(_graph)
	rv.add_child(UiKit.divider())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(grid)
	var stat_keys := ["stat_power", "stat_torque", "stat_weight", "stat_grip", "stat_zero_hundred", "stat_quarter", "stat_top_speed", "stat_launch_rpm", "stat_shift_time", "tuning_boost", "tuning_gear_ratios", "stat_heat"]
	for k in stat_keys:
		var kl := UiKit.lbl(GameData.tr_key(k), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
		kl.custom_minimum_size.x = 160
		grid.add_child(kl)
		var vl := UiKit.lbl("—", 14, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT)
		vl.custom_minimum_size.x = 190
		grid.add_child(vl)
		_stat_vals[k] = vl
	rv.add_child(UiKit.spacer(0, 0, false, true))
	var saveb := UiKit.btn(GameData.tr_key("btn_save"), "accent", "save", Vector2(0, 44), 16)
	saveb.pressed.connect(func():
		app.save_game()
		app.toast(GameData.tr_key("tuning_saved"))
		app.back()
	)
	rv.add_child(saveb)

	_update_live()


func _legend(color: Color, key: String) -> Control:
	var h := UiKit.hbox(4)
	var dot := ColorRect.new()
	dot.color = color; dot.custom_minimum_size = Vector2(10, 10); dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(dot)
	h.add_child(UiKit.lbl(GameData.tr_key(key), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_LEFT))
	return h


func _add_slider(parent: VBoxContainer, key: String, label_key: String, mn: float, mx: float, step: float, value: float, low_key: String, high_key: String, decimals: int, unit: String, disabled: bool = false) -> void:
	var box := UiKit.vbox(1)
	parent.add_child(box)
	var top := UiKit.hbox(8)
	var name_l := UiKit.lbl(GameData.tr_key(label_key), 15, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	top.add_child(name_l)
	top.add_child(UiKit.spacer(0, 0, true, false))
	var val := UiKit.lbl("", 15, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_LEFT)
	val.custom_minimum_size.x = 90
	top.add_child(val)
	box.add_child(top)
	var s := HSlider.new()
	s.min_value = mn; s.max_value = mx; s.step = step; s.value = value
	s.custom_minimum_size = Vector2(0, 24)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.editable = not disabled
	s.focus_mode = Control.FOCUS_ALL
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.add_child(s)
	_sliders[key] = s
	_vals[key] = {"label": val, "decimals": decimals, "unit": unit, "disabled": disabled}
	if low_key != "" or high_key != "":
		var hints := UiKit.hbox(8)
		var lh := UiKit.lbl(GameData.tr_key(low_key) if low_key != "" else "", 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_LEFT)
		var hh := UiKit.lbl(GameData.tr_key(high_key) if high_key != "" else "", 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
		lh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hints.add_child(lh); hints.add_child(hh)
		box.add_child(hints)
	s.value_changed.connect(func(v: float):
		app.profile.set_tuning(app.profile.selected_car(), key, v)
		_update_live()
	)


func _fmt(key: String, value: float) -> String:
	if key == "boost":
		return GameData.num(value * 100.0, 0) + "٪"
	return GameData.num(value, 2) + " " + GameData.tr_key("unit_bar")


func _update_live() -> void:
	var cid: String = app.profile.selected_car()
	for key in _sliders.keys():
		var v: float = _sliders[key].value
		var info: Dictionary = _vals[key]
		var lbl: Label = info["label"]
		lbl.text = _fmt(key, v)
		lbl.modulate = Color(1, 1, 1, 0.45) if bool(info["disabled"]) else Color(1, 1, 1, 1)
	var tuning: Dictionary = app.profile.tuning(cid)
	_cfg = BuildCalc.derive(cid, app.profile.installed(cid), tuning, app.profile.condition(cid), 402.0)
	_summary = BuildCalc.summary(cid, app.profile.installed(cid), tuning, app.profile.condition(cid))
	if _graph != null:
		_graph.set_data(BuildCalc.curve_points(_cfg), float(_cfg.get("redline_rpm", 7000.0)))
	var s := _summary
	_stat_vals["stat_power"].text = GameData.num(s["peak_power_hp"], 0) + " " + GameData.tr_key("unit_hp")
	_stat_vals["stat_torque"].text = GameData.num(s["peak_torque_nm"], 0) + " " + GameData.tr_key("unit_nm")
	_stat_vals["stat_weight"].text = GameData.num(s["weight_kg"], 0) + " " + GameData.tr_key("unit_kg")
	_stat_vals["stat_grip"].text = GameData.num(s["grip"], 2)
	_stat_vals["stat_zero_hundred"].text = GameData.num(s["zero_hundred_s"], 2) + " " + GameData.tr_key("unit_sec")
	_stat_vals["stat_quarter"].text = GameData.num(s["quarter_et_s"], 2) + " " + GameData.tr_key("unit_sec")
	_stat_vals["stat_top_speed"].text = GameData.num(s["top_speed_kmh"], 0) + " " + GameData.tr_key("unit_kmh")
	_stat_vals["stat_launch_rpm"].text = GameData.num(s["launch_rpm"], 0) + " ± " + GameData.num(s["launch_window_rpm"], 0)
	_stat_vals["stat_shift_time"].text = GameData.num(s["shift_time_s"], 2) + " " + GameData.tr_key("unit_sec")
	_stat_vals["tuning_boost"].text = (GameData.num(s["boost_bar"], 2) + " " + GameData.tr_key("unit_bar")) if s["boost_bar"] > 0.0 else "—"
	_stat_vals["tuning_gear_ratios"].text = " / ".join((s["gear_ratios"] as Array).map(func(x): return GameData.num(float(x), 2)))
	var cool := float(_cfg.get("cooling_scale", 1.0))
	_stat_vals["stat_heat"].text = "×" + GameData.num(cool, 2)


func on_leave() -> void:
	if app != null and app.profile != null:
		app.save_game()
