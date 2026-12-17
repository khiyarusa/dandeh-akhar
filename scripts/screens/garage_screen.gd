extends Control
## Garage: inspect/repair worn systems, choose car, paint, compare before/after.

class PinLayer extends Control:
	var spots: Array = []
	func _draw() -> void:
		for sp in spots:
			var p: Vector2 = sp["pos"]
			var col: Color = sp["color"]
			var sel: bool = sp["selected"]
			draw_circle(p, 11.0 if sel else 9.0, Color(0.03, 0.04, 0.06, 0.88))
			draw_circle(p, 6.0 if sel else 4.5, col)
			draw_circle(p + Vector2(-1.5, -1.5), 1.8, Color(1, 1, 1, 0.7))
			if sel:
				draw_arc(p, 13.0, 0.0, TAU, 24, Color("#fff3dc"), 2.0)
			else:
				draw_arc(p, 9.5, 0.0, TAU, 20, Color(0.1, 0.12, 0.16, 0.9), 1.0)

var app
var params: Dictionary = {}
var _sys := "engine"
var _car_view: CarView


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


func _wear_color(wear: float) -> Color:
	if wear < 25.0:
		return UiKit.GREEN
	if wear < 55.0:
		return UiKit.AMBER
	return UiKit.RED


func _build() -> void:
	var cid: String = app.profile.selected_car()
	var car: Dictionary = GameData.cars[cid]
	var cond: Dictionary = app.profile.condition(cid)
	var installed: Array = app.profile.installed(cid)
	var paint: String = app.profile.paint(cid)
	var summary: Dictionary = app.profile.summary(cid)

	# ---------------- left: car preview with pin markers
	var glow := TextureRect.new()
	glow.texture = UiKit.tex("ui/ui_glow.png")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(34, 120); glow.size = Vector2(500, 160)
	glow.modulate = Color(1, 0.85, 0.62, 0.24)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	_car_view = CarView.new()
	_car_view.position = Vector2(38, 86)
	_car_view.bob_amp = 0.0
	_car_view.apply_look(CarView.look_from_profile(cid, installed, paint, cond))
	add_child(_car_view)

	var pin_spots := {
		"engine": Vector2(404, 104), "gearbox": Vector2(258, 168),
		"tires": Vector2(376, 170), "body": Vector2(160, 118),
	}
	var pins := PinLayer.new()
	pins.position = _car_view.position
	pins.size = Vector2(480, 200)
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["engine", "gearbox", "tires", "body"]:
		pins.spots.append({"pos": pin_spots[s], "color": _wear_color(float(cond.get(s, 0.0))), "selected": s == _sys})
	add_child(pins)

	# ---------------- left: system selector row (with wear percentages)
	var sx := 18.0
	for s in ["engine", "gearbox", "tires", "body"]:
		var wear := float(cond.get(s, 0.0))
		var active: bool = s == _sys
		var b := UiKit.btn(GameData.tr_key("sys_" + s) + "  " + GameData.percent(wear / 100.0), "accent" if active else "small", "", Vector2(128, 36), 13)
		b.position = Vector2(sx, 294); b.size = Vector2(128, 36)
		if not active:
			b.add_theme_color_override("font_color", _wear_color(wear))
		var sys2: String = s
		b.pressed.connect(func(): _refresh(sys2))
		add_child(b)
		sx += 134.0

	# ---------------- left: car selector
	var sel_title := UiKit.lbl(GameData.tr_key("garage_cars"), 14, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	sel_title.position = Vector2(18, 336); sel_title.size = Vector2(200, 18)
	add_child(sel_title)
	var cx := 18.0
	for c_id in GameData.car_order:
		var c: Dictionary = GameData.cars[c_id]
		var owned: bool = app.profile.owns_car(c_id)
		var txt := GameData.car_name(c_id) + "\n" + (GameData.tr_key("car_owned") if owned else GameData.money(int(c["price"])))
		var b := UiKit.btn(txt, "tab_active" if c_id == cid else "tab", "", Vector2(176, 48), 13)
		b.position = Vector2(cx, 356); b.size = Vector2(176, 48)
		var cid2: String = c_id
		b.pressed.connect(func(): _car_clicked(cid2))
		add_child(b)
		cx += 182.0

	# ---------------- left: paint swatches
	var paints: Array = car.get("paints", [])
	var px := 18.0
	for pid in paints:
		var has: bool = pid != "midnight" or app.profile.owns_part("cos_paint_midnight")
		var label := GameData.tr_key("paint_short_" + str(pid))
		if not has:
			label = label + " •"
		var b := UiKit.btn(label, "tab_active" if paint == pid else "tab", "", Vector2(103, 34), 13)
		b.position = Vector2(px, 412); b.size = Vector2(103, 34)
		if not has:
			b.tooltip_text = GameData.tr_key("garage_paint_midnight_locked")
			b.add_theme_color_override("font_color", UiKit.MUTED)
		var pid2: String = pid
		b.pressed.connect(func(): _paint_clicked(pid2))
		add_child(b)
		px += 107.0

	# ---------------- left: inspection panel
	var sys := _sys
	var wear := float(cond.get(sys, 0.0))
	var cost: int = app.profile.repair_cost(cid, sys)
	var ip := UiKit.panel("ui_panel")
	ip.position = Vector2(18, 454); ip.size = Vector2(536, 76)
	add_child(ip)
	var ih := UiKit.hbox(12)
	ip.add_child(ih)
	var iv := UiKit.vbox(3)
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ih.add_child(iv)
	var toprow := UiKit.hbox(6)
	toprow.add_child(UiKit.lbl(GameData.tr_key("garage_inspect") + ": " + GameData.tr_key("sys_" + sys), 15, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	toprow.add_child(UiKit.spacer(0, 0, true, false))
	toprow.add_child(UiKit.lbl(GameData.tr_key("garage_repair_cost") + ": " + (GameData.money(cost) if cost > 0 else GameData.tr_key("free")), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_LEFT))
	iv.add_child(toprow)
	var bar := PixelBar.new()
	bar.custom_minimum_size = Vector2(0, 13)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.value = 1.0 - wear / 100.0
	bar.fill_color = _wear_color(wear)
	iv.add_child(bar)
	iv.add_child(UiKit.lbl(GameData.tr_key("garage_effect") + ": " + _effect_text(sys, wear), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	var rbtn := UiKit.btn(GameData.tr_key("btn_repair"), "accent" if cost > 0 else "normal", "wrench", Vector2(140, 40), 15)
	rbtn.disabled = cost <= 0
	rbtn.pressed.connect(func(): _repair(sys))
	ih.add_child(rbtn)

	# ---------------- right: stats panel
	var rp := UiKit.panel("ui_panel")
	rp.position = Vector2(574, 66); rp.size = Vector2(370, 464)
	add_child(rp)
	var rv := UiKit.vbox(5)
	rp.add_child(rv)
	var namerow := UiKit.hbox(8)
	namerow.add_child(UiKit.title(GameData.car_name(cid), 22, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	namerow.add_child(UiKit.icon("car", 24))
	rv.add_child(namerow)
	var desc := UiKit.lbl(GameData.tr_key(car["desc_key"]), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(330, 0)
	rv.add_child(desc)
	rv.add_child(UiKit.divider())

	var repaired: Dictionary = BuildCalc.summary(cid, installed, app.profile.tuning(cid), {"engine": 0.0, "gearbox": 0.0, "tires": 0.0, "body": 0.0})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(grid)
	var stats := [
		["stat_power", GameData.num(summary["peak_power_hp"], 0) + " " + GameData.tr_key("unit_hp")],
		["stat_torque", GameData.num(summary["peak_torque_nm"], 0) + " " + GameData.tr_key("unit_nm")],
		["stat_weight", GameData.num(summary["weight_kg"], 0) + " " + GameData.tr_key("unit_kg")],
		["stat_grip", GameData.num(summary["grip"], 2)],
		["stat_zero_hundred", GameData.num(summary["zero_hundred_s"], 2) + " " + GameData.tr_key("unit_sec")],
		["stat_quarter", GameData.num(summary["quarter_et_s"], 2) + " " + GameData.tr_key("unit_sec")],
	]
	for st in stats:
		var k := UiKit.lbl(GameData.tr_key(st[0]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
		k.custom_minimum_size.x = 150
		grid.add_child(k)
		var val := UiKit.lbl(st[1], 14, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT)
		val.custom_minimum_size.x = 160
		grid.add_child(val)

	rv.add_child(UiKit.divider())
	rv.add_child(UiKit.lbl(GameData.tr_key("garage_before") + "  ←  " + GameData.tr_key("garage_after"), 12, UiKit.AMBER, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	for pair in [["stat_zero_hundred", "zero_hundred_s", 2], ["stat_quarter", "quarter_et_s", 2]]:
		var row := UiKit.hbox(6)
		var now_v := GameData.num(summary[pair[1]], pair[2])
		var after_v := GameData.num(repaired[pair[1]], pair[2])
		row.add_child(UiKit.lbl(GameData.tr_key(pair[0]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		row.add_child(UiKit.spacer(0, 0, true, false))
		row.add_child(UiKit.lbl(now_v, 14, UiKit.CREAM if near(float(summary[pair[1]]), float(repaired[pair[1]]), 0.005) else UiKit.RED, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(UiKit.lbl("←", 14, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_CENTER))
		row.add_child(UiKit.lbl(after_v, 14, UiKit.GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		rv.add_child(row)
	rv.add_child(UiKit.spacer(0, 0, false, true))
	var total_cost: int = app.profile.repair_all_cost(cid)
	var brow := UiKit.hbox(6)
	var gotoshop := UiKit.btn(GameData.tr_key("menu_shop") + " (" + GameData.num(float(installed.size())) + ")", "normal", "shop", Vector2(118, 42), 14)
	gotoshop.pressed.connect(func(): app.show_screen("shop", {}, true))
	brow.add_child(gotoshop)
	var all_btn := UiKit.btn(GameData.tr_key("btn_repair_all") + "  " + (GameData.money(total_cost) if total_cost > 0 else GameData.tr_key("free")), "accent" if total_cost > 0 else "normal", "wrench", Vector2(0, 42), 14)
	all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all_btn.disabled = total_cost <= 0
	all_btn.pressed.connect(func(): _repair_all())
	brow.add_child(all_btn)
	rv.add_child(brow)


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
