extends Control
## Garage: inspect/repair worn systems, choose car, paint, compare before/after.

var app
var params: Dictionary = {}
var _sys := "engine"
var _car_view: CarView
var _content: VBoxContainer


func _ready() -> void:
	_sys = str(params.get("sys", "engine"))
	_build()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _refresh(keep_sys: String = "") -> void:
	if keep_sys != "":
		_sys = keep_sys
	_clear()
	_build()


func _build() -> void:
	var cid: String = app.profile.selected_car()
	var car: Dictionary = GameData.cars[cid]
	var cond: Dictionary = app.profile.condition(cid)
	var installed: Array = app.profile.installed(cid)
	var paint: String = app.profile.paint(cid)
	var summary: Dictionary = app.profile.summary(cid)

	# ---------------- left: car preview with hotspots
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.028, 0.04, 0.38)
	shade.position = Vector2(8, 66); shade.size = Vector2(556, 244)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var glow := TextureRect.new()
	glow.texture = UiKit.tex("ui/ui_glow.png")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(30, 120); glow.size = Vector2(500, 150)
	glow.modulate = Color(1, 0.85, 0.62, 0.22)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	_car_view = CarView.new()
	_car_view.position = Vector2(38, 88)
	_car_view.bob_amp = 0.0
	_car_view.apply_look(CarView.look_from_profile(cid, installed, paint, cond))
	add_child(_car_view)

	# hotspot positions relative to the car sprite in its 480x200 box
	var spots := {
		"engine": Vector2(350, 102), "gearbox": Vector2(262, 138),
		"tires": Vector2(396, 176), "body": Vector2(146, 94),
	}
	for s in ["engine", "gearbox", "tires", "body"]:
		var wear := float(cond.get(s, 0.0))
		var col := UiKit.GREEN if wear < 25.0 else (UiKit.AMBER if wear < 55.0 else UiKit.RED)
		var b := UiKit.btn(GameData.tr_key("sys_" + s) + "  " + GameData.percent(wear / 100.0), "accent" if s == _sys else "small", "", Vector2(108, 30), 13)
		if s == _sys:
			b.add_theme_color_override("font_color", UiKit.INK)
		else:
			b.add_theme_color_override("font_color", col)
		var p: Vector2 = spots[s]
		b.position = _car_view.position + p
		b.size = Vector2(108, 30)
		b.pressed.connect(func(): _sys = s; _refresh())
		add_child(b)
	var hint := UiKit.lbl(GameData.tr_key("garage_hint"), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	hint.position = Vector2(18, 308); hint.size = Vector2(530, 20)
	add_child(hint)

	# ---------------- left: car selector
	var sel_title := UiKit.lbl(GameData.tr_key("garage_cars"), 14, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	sel_title.position = Vector2(18, 330); sel_title.size = Vector2(200, 20)
	add_child(sel_title)
	var cx := 18.0
	for c_id in GameData.car_order:
		var c: Dictionary = GameData.cars[c_id]
		var owned: bool = app.profile.owns_car(c_id)
		var txt := GameData.car_name(c_id) + "\n" + (GameData.tr_key("car_owned") if owned else GameData.money(int(c["price"])))
		var b := UiKit.btn(txt, "tab_active" if c_id == cid else "tab", "", Vector2(176, 48), 13)
		b.position = Vector2(cx, 352); b.size = Vector2(176, 48)
		b.pressed.connect(func(): _car_clicked(c_id))
		add_child(b)
		cx += 182.0

	# ---------------- left: paint swatches
	var paints: Array = car.get("paints", [])
	var px := 18.0
	for pid in paints:
		var has: bool = pid != "midnight" or app.profile.owns_part("cos_paint_midnight")
		var label := GameData.paint_name(pid)
		if not has:
			label = label + " (" + GameData.tr_key("locked") + ")"
		var b := UiKit.btn(label, "tab_active" if paint == pid else "tab", "", Vector2(103, 34), 12)
		b.position = Vector2(px, 406); b.size = Vector2(103, 34)
		var pid2: String = pid
		b.pressed.connect(func(): _paint_clicked(pid2))
		add_child(b)
		px += 107.0

	# ---------------- left: inspection panel
	var sys := _sys
	var wear := float(cond.get(sys, 0.0))
	var cost: int = app.profile.repair_cost(cid, sys)
	var ip := UiKit.panel("ui_panel")
	ip.position = Vector2(18, 448); ip.size = Vector2(536, 80)
	add_child(ip)
	var ih := UiKit.hbox(12)
	ip.add_child(ih)
	var iv := UiKit.vbox(4)
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ih.add_child(iv)
	iv.add_child(UiKit.lbl(GameData.tr_key("garage_inspect") + ": " + GameData.tr_key("sys_" + sys), 15, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	var bar := PixelBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.value = 1.0 - wear / 100.0
	bar.fill_color = UiKit.GREEN if wear < 25.0 else (UiKit.AMBER if wear < 55.0 else UiKit.RED)
	iv.add_child(bar)
	iv.add_child(UiKit.lbl(GameData.tr_key("garage_effect") + ": " + _effect_text(sys, wear), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	var rbtn := UiKit.btn(GameData.tr_key("btn_repair") + "  " + (GameData.money(cost) if cost > 0 else GameData.tr_key("free")), "accent" if cost > 0 else "normal", "wrench", Vector2(168, 42), 15)
	rbtn.disabled = cost <= 0
	rbtn.pressed.connect(func(): _repair(sys))
	ih.add_child(rbtn)

	# ---------------- right: stats + compare panel
	var rp := UiKit.panel("ui_panel")
	rp.position = Vector2(574, 66); rp.size = Vector2(370, 462)
	add_child(rp)
	var rv := UiKit.vbox(6)
	rp.add_child(rv)
	var namerow := UiKit.hbox(8)
	namerow.add_child(UiKit.title(GameData.car_name(cid), 23, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	namerow.add_child(UiKit.icon("car", 26))
	rv.add_child(namerow)
	var desc := UiKit.lbl(GameData.tr_key(car["desc_key"]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(330, 0)
	rv.add_child(desc)
	rv.add_child(UiKit.divider())

	var repaired: Dictionary = BuildCalc.summary(cid, installed, app.profile.tuning(cid), {"engine": 0.0, "gearbox": 0.0, "tires": 0.0, "body": 0.0})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	rv.add_child(grid)
	var stats := [
		["stat_power", GameData.num(summary["peak_power_hp"], 0) + " " + GameData.tr_key("unit_hp")],
		["stat_torque", GameData.num(summary["peak_torque_nm"], 0) + " " + GameData.tr_key("unit_nm")],
		["stat_weight", GameData.num(summary["weight_kg"], 0) + " " + GameData.tr_key("unit_kg")],
		["stat_grip", GameData.num(summary["grip"], 2)],
		["stat_zero_hundred", GameData.num(summary["zero_hundred_s"], 2) + " " + GameData.tr_key("unit_sec")],
		["stat_quarter", GameData.num(summary["quarter_et_s"], 2) + " " + GameData.tr_key("unit_sec")],
		["stat_top_speed", GameData.num(summary["top_speed_kmh"], 0) + " " + GameData.tr_key("unit_kmh")],
		["stat_shift_time", GameData.num(summary["shift_time_s"], 2) + " " + GameData.tr_key("unit_sec")],
	]
	for st in stats:
		var k := UiKit.lbl(GameData.tr_key(st[0]), 14, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
		k.custom_minimum_size.x = 150
		grid.add_child(k)
		var val := UiKit.lbl(st[1], 15, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT)
		val.custom_minimum_size.x = 160
		grid.add_child(val)

	rv.add_child(UiKit.divider())
	rv.add_child(UiKit.lbl(GameData.tr_key("garage_before") + "  ←  " + GameData.tr_key("garage_after"), 13, UiKit.AMBER, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	for pair in [["stat_zero_hundred", "zero_hundred_s", 2], ["stat_quarter", "quarter_et_s", 2], ["stat_power", "peak_power_hp", 0]]:
		var row := UiKit.hbox(6)
		var now := GameData.num(summary[pair[1]], pair[2])
		var after := GameData.num(repaired[pair[1]], pair[2])
		row.add_child(UiKit.lbl(GameData.tr_key(pair[0]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		row.add_child(UiKit.spacer(0, 0, true, false))
		row.add_child(UiKit.lbl(now, 14, UiKit.CREAM if near(float(summary[pair[1]]), float(repaired[pair[1]]), 0.005) else UiKit.RED, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(UiKit.lbl("←", 14, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_CENTER))
		row.add_child(UiKit.lbl(after, 14, UiKit.GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		rv.add_child(row)

	rv.add_child(UiKit.spacer(0, 2))
	var partrow := UiKit.hbox(6)
	partrow.add_child(UiKit.lbl(GameData.tr_key("parts_installed_count", [GameData.num(float(installed.size()))]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	partrow.add_child(UiKit.spacer(0, 0, true, false))
	var gotoshop := UiKit.btn(GameData.tr_key("menu_shop"), "small", "shop", Vector2(112, 34), 14)
	gotoshop.pressed.connect(func(): app.show_screen("shop", {}, true))
	partrow.add_child(gotoshop)
	rv.add_child(partrow)
	rv.add_child(UiKit.spacer(0, 0, false, true))
	var total_cost: int = app.profile.repair_all_cost(cid)
	var all_btn := UiKit.btn(GameData.tr_key("btn_repair_all") + "  " + (GameData.money(total_cost) if total_cost > 0 else GameData.tr_key("free")), "accent" if total_cost > 0 else "normal", "wrench", Vector2(0, 44), 16)
	all_btn.disabled = total_cost <= 0
	all_btn.pressed.connect(func(): _repair_all())
	rv.add_child(all_btn)


func near(a: float, b: float, eps: float) -> bool:
	return absf(a - b) <= eps


func _effect_text(sys: String, wear: float) -> String:
	var sim_bal: Dictionary = GameData.balance.get("sim", {})
	var w: Dictionary = sim_bal.get("wear", {})
	var frac := clampf(wear / 100.0, 0.0, 1.0)
	match sys:
		"engine":
			return GameData.tr_key("sys_engine_effect", [GameData.percent(frac * float(w.get("engine_power_loss", 0.13)), 1)])
		"gearbox":
			return GameData.tr_key("sys_gearbox_effect", [GameData.percent(frac * float(w.get("gearbox_time_gain", 0.32)), 1)])
		"tires":
			return GameData.tr_key("sys_tires_effect", [GameData.percent(frac * float(w.get("tire_grip_loss", 0.16)), 1)])
		_:
			return GameData.tr_key("sys_body_effect", [GameData.percent(frac * float(w.get("body_drag_gain", 0.028)), 1)])


func _repair(sys: String) -> void:
	if app.profile.repair_system(app.profile.selected_car(), sys):
		app.save_game()
		app.toast(GameData.tr_key("garage_repair_done"))
		_refresh(sys)
	else:
		app.toast(GameData.tr_key("garage_not_enough"), "ui_chip_red")


func _repair_all() -> void:
	if app.profile.repair_all(app.profile.selected_car()):
		app.save_game()
		app.toast(GameData.tr_key("garage_repair_done"))
		_refresh(_sys)
	else:
		app.toast(GameData.tr_key("garage_not_enough"), "ui_chip_red")


func _car_clicked(cid: String) -> void:
	if app.profile.owns_car(cid):
		app.profile.select_car(cid)
		app.save_game()
		_refresh("engine")
		return
	var car: Dictionary = GameData.cars[cid]
	var price := int(car["price"])
	if app.profile.currency() < price:
		app.toast(GameData.tr_key("garage_car_locked_money"), "ui_chip_red")
		return
	app.show_modal(GameData.tr_key("btn_buy_car") + " " + GameData.car_name(cid),
		GameData.tr_key("car_" + cid + "_desc") + "\n\n" + GameData.tr_key("price") + ": " + GameData.money(price),
		[
			{"text": GameData.tr_key("btn_cancel"), "style": "normal"},
			{"text": GameData.tr_key("btn_buy_car"), "style": "accent", "action": Callable(self, "_confirm_buy_car").bind(cid)}
		])


func _confirm_buy_car(cid: String) -> void:
	if app.profile.buy_car(cid):
		app.save_game()
		app.toast(GameData.tr_key("garage_bought_car"))
		_refresh("engine")
	else:
		app.toast(GameData.tr_key("garage_car_locked_money"), "ui_chip_red")


func _paint_clicked(pid: String) -> void:
	if app.profile.set_paint(app.profile.selected_car(), pid):
		app.save_game()
		_refresh(_sys)
	else:
		app.toast(GameData.tr_key("garage_paint_midnight_locked"), "ui_chip_amber")
