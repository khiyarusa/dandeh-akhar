extends Control
## Tuning: car preview, live sliders, dyno graph and performance estimates.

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

	# ---------------- left: small preview stage
	var stage := Panel.new()
	stage.add_theme_stylebox_override("panel", UiKit._flat(Color(0, 0, 0, 0), Color("#33466a"), 14, 0, 0, 1, 10))
	stage.position = Vector2(16, 62); stage.size = Vector2(570, 176)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var bay := TextureRect.new()
	bay.texture = UiKit.tex("bg/bay.png")
	bay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bay.position = Vector2(2, 2); bay.size = Vector2(566, 172)
	bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bay)
	var glow := TextureRect.new()
	glow.texture = UiKit.tex("ui/ui_glow.png")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(62, 26); glow.size = Vector2(446, 130)
	glow.modulate = Color(1, 0.82, 0.58, 0.1)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(glow)
	var shadow := TextureRect.new()
	shadow.texture = UiKit.tex("ui/ui_glow.png")
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.position = Vector2(124, 148); shadow.size = Vector2(322, 22)
	shadow.modulate = Color(0, 0, 0, 0.6)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(shadow)
	_car = CarView.new()
	_car.position = Vector2(93, 8)
	_car.scale = Vector2(0.8, 0.8)
	_car.bob_amp = 0.8
	_car.idle_puffs = true
	_car.apply_look(CarView.look_from_profile(cid, installed, paint, cond))
	stage.add_child(_car)

	# ---------------- left: sliders panel
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 246); lp.size = Vector2(570, 278)
	add_child(lp)
	var lv := UiKit.vbox(6)
	lp.add_child(lv)
	_add_slider(lv, "final_drive", "tuning_final_drive", float(t_bal.get("final_drive_min", 3.2)), float(t_bal.get("final_drive_max", 4.9)), 0.01, float(tuning["final_drive"]), "tuning_final_long", "tuning_final_short", 2, "", false)
	_add_slider(lv, "tire_pressure", "tuning_tire_pressure", float(t_bal.get("tire_pressure_min", 0.85)), float(t_bal.get("tire_pressure_max", 1.15)), 0.01, float(tuning["tire_pressure"]), "tuning_pressure_low", "tuning_pressure_high", 2, GameData.tr_key("unit_bar"), false)
	var has_turbo := false
	for pid in installed:
		if GameData.parts.has(pid) and float(GameData.parts[pid].get("modifiers", {}).get("boost_bar", 0.0)) > 0.0:
			has_turbo = true
	_add_slider(lv, "boost", "tuning_boost", 0.0, 1.0, 0.05, float(tuning["boost"]), "", "", 0, "٪", not has_turbo)

	# ---------------- right: graph + stats
	var rp := UiKit.panel("ui_panel")
	rp.position = Vector2(598, 62); rp.size = Vector2(346, 462)
	add_child(rp)
	var rv := UiKit.vbox(7)
	rp.add_child(rv)
	var head := UiKit.hbox(8)
	head.add_child(UiKit.lbl(GameData.tr_key("tuning_curve_title"), 15, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(UiKit.spacer(0, 0, true, false))
	head.add_child(_legend(UiKit.AMBER, "tuning_curve_torque"))
	head.add_child(_legend(UiKit.TEAL, "tuning_curve_power"))
	rv.add_child(head)
	_graph = CurveGraph.new()
	_graph.custom_minimum_size = Vector2(318, 140)
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(_graph)
	rv.add_child(UiKit.divider())

	# estimates: two columns of compact label/value rows
	var left_keys := ["stat_power", "stat_torque", "stat_weight", "stat_grip"]
	var right_keys := ["stat_zero_hundred", "stat_quarter", "stat_top_speed", "tuning_boost"]
	var cols := UiKit.hbox(12)
	for keys in [left_keys, right_keys]:
		var col := UiKit.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in keys:
			var row := UiKit.hbox(4)
			row.add_child(UiKit.lbl(GameData.tr_key(k), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
			row.add_child(UiKit.spacer(0, 0, true, false))
			var vl := UiKit.lbl("—", 12.5, UiKit.AMBER_BRIGHT if k in ["stat_zero_hundred", "stat_quarter"] else UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT)
			row.add_child(vl)
			col.add_child(row)
			_stat_vals[k] = vl
		cols.add_child(col)
	rv.add_child(cols)

	var saveb := UiKit.btn(GameData.tr_key("btn_save"), "accent", "save", Vector2(0, 44), 15)
	saveb.pressed.connect(func():
		app.save_game()
		app.toast(GameData.tr_key("tuning_saved"))
		app.back()
	)
	rv.add_child(saveb)

	_update_live()


func _legend(color: Color, key: String) -> Control:
	var h := UiKit.hbox(4)
	var dot := Panel.new()
	var ds := StyleBoxFlat.new()
	ds.bg_color = color
	ds.set_corner_radius_all(4)
	dot.add_theme_stylebox_override("panel", ds)
	dot.custom_minimum_size = Vector2(8, 8)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(dot)
	h.add_child(UiKit.lbl(GameData.tr_key(key), 11.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_LEFT))
	return h


func _add_slider(parent: VBoxContainer, key: String, label_key: String, mn: float, mx: float, step: float, value: float, low_key: String, high_key: String, decimals: int, unit: String, disabled: bool = false) -> void:
	var box := UiKit.vbox(1)
	parent.add_child(box)
	var top := UiKit.hbox(8)
	top.add_child(UiKit.lbl(GameData.tr_key(label_key), 14.5, UiKit.CREAM if not disabled else UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	top.add_child(UiKit.spacer(0, 0, true, false))
	var vb := PanelContainer.new()
	vb.add_theme_stylebox_override("panel", UiKit.sbox("ui_chip_amber" if not disabled else "ui_chip"))
	var val := UiKit.lbl("", 12.5, UiKit.AMBER_BRIGHT if not disabled else UiKit.MUTED, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	val.custom_minimum_size.x = 62
	vb.add_child(val)
	top.add_child(vb)
	box.add_child(top)
	var s := SliderBar.new()
	s.set_limits(mn, mx, step, value)
	s.custom_minimum_size = Vector2(0, 26)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.editable = not disabled
	box.add_child(s)
	_sliders[key] = s
	_vals[key] = {"label": val, "decimals": decimals, "unit": unit, "disabled": disabled}
	if disabled and key == "boost":
		var warn := UiKit.lbl(GameData.tr_key("tuning_no_turbo"), 11, UiKit.AMBER, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
		box.add_child(warn)
	elif low_key != "" or high_key != "":
		var hints := UiKit.hbox(8)
		var hh := UiKit.lbl(GameData.tr_key(high_key) if high_key != "" else "", 10.5, UiKit.MUTED, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
		var lh := UiKit.lbl(GameData.tr_key(low_key) if low_key != "" else "", 10.5, UiKit.MUTED, "regular", HORIZONTAL_ALIGNMENT_LEFT, true)
		hh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hints.add_child(hh)
		hints.add_child(lh)
		box.add_child(hints)
	s.value_changed.connect(func(_v: float):
		app.profile.set_tuning(app.profile.selected_car(), key, s.value)
		_update_live()
	)


func _fmt(key: String, value: float) -> String:
	if key == "boost":
		return GameData.num(value * 100.0, 0) + "٪"
	if key == "final_drive":
		return GameData.num(value, 2)
	return GameData.num(value, 2) + " " + GameData.tr_key("unit_bar")


func _update_live() -> void:
	var cid: String = app.profile.selected_car()
	for key in _sliders.keys():
		var v: float = _sliders[key].value
		var info: Dictionary = _vals[key]
		var lbl: Label = info["label"]
		lbl.text = _fmt(key, v)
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
	_stat_vals["tuning_boost"].text = (GameData.num(s["boost_bar"], 2) + " " + GameData.tr_key("unit_bar")) if s["boost_bar"] > 0.0 else "—"


func on_leave() -> void:
	if app != null and app.profile != null:
		app.save_game()
