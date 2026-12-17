extends Control
## Garage: inspect/repair worn systems, choose car, pick paint, compare before/after.

class PinLayer extends Control:
	var spots: Array = []
	var _t := 0.0
	func _ready() -> void:
		set_process(true)
	func _process(delta: float) -> void:
		_t += delta
		if spots.size() > 0:
			queue_redraw()
	func _draw() -> void:
		var pulse := 0.5 + 0.5 * sin(_t * 4.2)
		for sp in spots:
			var p: Vector2 = sp["pos"]
			var col: Color = sp["color"]
			var sel: bool = sp["selected"]
			# soft pulsing glow for the selected pin
			if sel:
				draw_circle(p, 17.0 + 2.5 * pulse, Color(col.r, col.g, col.b, 0.16 + 0.10 * pulse))
				draw_arc(p, 15.0 + 4.0 * pulse, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.35 * (1.0 - pulse)), 1.5, true)
			draw_circle(p + Vector2(0, 1.5), 11.0 if sel else 9.0, Color(0, 0, 0, 0.45))
			draw_circle(p, 10.5 if sel else 8.5, Color("#0b111c"))
			draw_arc(p, 10.5 if sel else 8.5, 0.0, TAU, 28, Color("#fff3dc") if sel else Color(col.r, col.g, col.b, 0.85), 2.0 if sel else 1.5, true)
			draw_circle(p, 5.2 if sel else 4.2, col)
			draw_circle(p + Vector2(-1.4, -1.4), 1.6, Color(1, 1, 1, 0.75))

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

	# ---------------- left: stage with the car and wear pins
	var stage := Panel.new()
	stage.add_theme_stylebox_override("panel", UiKit._flat(Color(0, 0, 0, 0), Color("#33466a"), 14, 0, 0, 1, 10))
	stage.position = Vector2(16, 62); stage.size = Vector2(570, 264)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var bay := TextureRect.new()
	bay.texture = UiKit.tex("bg/bay.png")
	bay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bay.stretch_mode = TextureRect.STRETCH_SCALE
	bay.position = Vector2(2, 2); bay.size = Vector2(566, 260)
	bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bay)

	var glow := TextureRect.new()
	glow.texture = UiKit.tex("ui/ui_glow.png")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(40, 56); glow.size = Vector2(490, 170)
	glow.modulate = Color(1, 0.82, 0.58, 0.12)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(glow)

	var shadow := TextureRect.new()
	shadow.texture = UiKit.tex("ui/ui_glow.png")
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.position = Vector2(104, 210); shadow.size = Vector2(362, 30)
	shadow.modulate = Color(0, 0, 0, 0.62)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(shadow)

	_car_view = CarView.new()
	_car_view.position = Vector2(45, 32)
	_car_view.bob_amp = 0.0
	_car_view.idle_puffs = true
	_car_view.apply_look(CarView.look_from_profile(cid, installed, paint, cond))
	stage.add_child(_car_view)

	# pin positions follow the actual wheel layout of this car
	var wpos: Array = GameData.car_visual(cid).get("wheel_positions", [[118, 142], [372, 142]])
	var rear := Vector2(float(wpos[0][0]), float(wpos[0][1]))
	var front := Vector2(float(wpos[min(1, wpos.size() - 1)][0]), float(wpos[min(1, wpos.size() - 1)][1]))
	var pin_spots := {
		"engine": Vector2(front.x + 22.0, front.y - 44.0),
		"gearbox": Vector2((rear.x + front.x) * 0.5 + 6.0, front.y + 14.0),
		"tires": Vector2(front.x, front.y + 4.0),
		"body": Vector2(rear.x - 8.0, rear.y - 50.0),
	}
	var pins := PinLayer.new()
	pins.position = Vector2.ZERO
	pins.size = Vector2(480, 200)
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["engine", "gearbox", "tires", "body"]:
		pins.spots.append({"pos": pin_spots[s], "color": _wear_color(float(cond.get(s, 0.0))), "selected": s == _sys})
	_car_view.add_child(pins)

	# ---------------- left: system selector row
	var sx := 16.0
	var sw := (570.0 - 3.0 * 6.0) / 4.0
	for s in ["body", "tires", "gearbox", "engine"]:
		var wear := float(cond.get(s, 0.0))
		var active: bool = s == _sys
		var b := UiKit.btn(GameData.tr_key("sys_" + s) + "  " + GameData.percent(wear / 100.0), "select_active" if active else "select", "", Vector2(sw, 34), 13)
		b.position = Vector2(sx, 332); b.size = Vector2(sw, 34)
		if not active:
			b.add_theme_color_override("font_color", _wear_color(wear))
			b.add_theme_color_override("font_hover_color", UiKit.WHITE)
		var sys2: String = s
		b.pressed.connect(func(): _refresh(sys2))
		add_child(b)
		sx += sw + 6.0

	# ---------------- left: car selector
	var cw := (570.0 - 2.0 * 8.0) / 3.0
	var cx := 16.0
	for c_id in GameData.car_order:
		var c: Dictionary = GameData.cars[c_id]
		var owned: bool = app.profile.owns_car(c_id)
		var txt := GameData.car_name(c_id) + "\n" + (GameData.tr_key("car_owned") if owned else GameData.money(int(c["price"])))
		var b := UiKit.btn(txt, "select_active" if c_id == cid else "select", "", Vector2(cw, 46), 12)
		b.position = Vector2(cx, 372); b.size = Vector2(cw, 46)
		if c_id != cid and not owned:
			b.add_theme_color_override("font_color", UiKit.DIM)
		var cid2: String = c_id
		b.pressed.connect(func(): _car_clicked(cid2))
		add_child(b)
		cx += cw + 8.0

	# ---------------- left: paint swatches
	var paints: Array = car.get("paints", [])
	var pw := (570.0 - 4.0 * 6.0) / 5.0
	var px := 16.0
	for pid in paints:
		var has: bool = pid != "midnight" or app.profile.owns_part("cos_paint_midnight")
		var active: bool = paint == pid
		var col := GameData.paint_hex(str(pid))
		var b := UiKit.btn("", "select_active" if active else "select", "", Vector2(pw, 28), 12)
		b.position = Vector2(px, 434); b.size = Vector2(pw, 28)
		b.clip_text = false
		var dot := Panel.new()
		var ds := StyleBoxFlat.new()
		ds.bg_color = col if has else Color(col.r, col.g, col.b, 0.3)
		ds.border_color = Color(1, 1, 1, 0.75 if has else 0.2)
		ds.set_border_width_all(1)
		ds.set_corner_radius_all(7)
		dot.add_theme_stylebox_override("panel", ds)
		dot.position = Vector2(8, 7); dot.size = Vector2(14, 14)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(dot)
		var nm := UiKit.lbl(GameData.tr_key("paint_short_" + str(pid)), 11.5, UiKit.CREAM if has else UiKit.MUTED, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
		nm.position = Vector2(24, 0); nm.size = Vector2(pw - 31, 28)
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nm)
		if not has:
			b.tooltip_text = GameData.tr_key("garage_paint_midnight_locked")
		var pid2: String = pid
		b.pressed.connect(func(): _paint_clicked(pid2))
		add_child(b)
		px += pw + 6.0

	# ---------------- left: overall health strip
	var health := 0.0
	for s in ["engine", "gearbox", "tires", "body"]:
		health += 100.0 - float(cond.get(s, 0.0))
	health /= 4.0
	var hcol := _wear_color(100.0 - health)
	var hp := UiKit.panel("ui_card_soft")
	hp.position = Vector2(16, 468); hp.size = Vector2(570, 56)
	add_child(hp)
	var hv := UiKit.vbox(4)
	hp.add_child(hv)
	var hrow := UiKit.hbox(6)
	hrow.add_child(UiKit.icon("grip", 16))
	hrow.add_child(UiKit.lbl(GameData.tr_key("garage_health"), 12.5, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	hrow.add_child(UiKit.spacer(0, 0, true, false))
	hrow.add_child(UiKit.lbl(GameData.percent(health / 100.0), 14, hcol, "semi", HORIZONTAL_ALIGNMENT_LEFT))
	hv.add_child(hrow)
	var hbar := PixelBar.new()
	hbar.custom_minimum_size = Vector2(0, 11)
	hbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbar.value = health / 100.0
	hbar.fill_color = hcol
	hv.add_child(hbar)

	# ---------------- right: stats + inspection panel
	var rp := UiKit.panel("ui_panel")
	rp.position = Vector2(598, 62); rp.size = Vector2(346, 462)
	add_child(rp)
	var rv := UiKit.vbox(6)
	rp.add_child(rv)

	var headrow := UiKit.hbox(8)
	var hv2 := UiKit.vbox(0)
	hv2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv2.add_child(UiKit.title(GameData.car_name(cid), 22, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	headrow.add_child(hv2)
	headrow.add_child(UiKit.tile("car", 22, 38, "ui_icon_tile_amber"))
	rv.add_child(headrow)

	var desc := UiKit.lbl(GameData.tr_key(car["desc_key"]), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	desc.add_theme_constant_override("line_spacing", 1)
	rv.add_child(desc)
	rv.add_child(UiKit.divider())

	# stats: two columns of compact label/value rows
	var stats_left := [
		["stat_power", GameData.num(summary["peak_power_hp"], 0) + " " + GameData.tr_key("unit_hp")],
		["stat_torque", GameData.num(summary["peak_torque_nm"], 0) + " " + GameData.tr_key("unit_nm")],
		["stat_weight", GameData.num(summary["weight_kg"], 0) + " " + GameData.tr_key("unit_kg")],
	]
	var stats_right := [
		["stat_grip", GameData.num(summary["grip"], 2)],
		["stat_zero_hundred", GameData.num(summary["zero_hundred_s"], 2) + " " + GameData.tr_key("unit_sec")],
		["stat_quarter", GameData.num(summary["quarter_et_s"], 2) + " " + GameData.tr_key("unit_sec")],
	]
	var cols := UiKit.hbox(12)
	for col_items in [stats_left, stats_right]:
		var col := UiKit.vbox(3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for st in col_items:
			var row := UiKit.hbox(4)
			row.add_child(UiKit.lbl(GameData.tr_key(st[0]), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
			row.add_child(UiKit.spacer(0, 0, true, false))
			row.add_child(UiKit.lbl(st[1], 12.5, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT))
			col.add_child(row)
		cols.add_child(col)
	rv.add_child(cols)
	rv.add_child(UiKit.divider())

	# before / after repair estimate
	var repaired: Dictionary = BuildCalc.summary(cid, installed, app.profile.tuning(cid), {"engine": 0.0, "gearbox": 0.0, "tires": 0.0, "body": 0.0})
	rv.add_child(UiKit.section_label(GameData.tr_key("garage_before") + "  ←  " + GameData.tr_key("garage_after")))
	for pair in [["stat_zero_hundred", "zero_hundred_s"], ["stat_quarter", "quarter_et_s"]]:
		var row := UiKit.hbox(6)
		row.add_child(UiKit.lbl(GameData.tr_key(pair[0]), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		row.add_child(UiKit.spacer(0, 0, true, false))
		var now_v := GameData.num(summary[pair[1]], 2)
		var after_v := GameData.num(repaired[pair[1]], 2)
		var same := near(float(summary[pair[1]]), float(repaired[pair[1]]), 0.005)
		row.add_child(UiKit.lbl(now_v, 13.5, UiKit.CREAM if same else UiKit.RED, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(UiKit.lbl("←", 13, UiKit.MUTED, "regular", HORIZONTAL_ALIGNMENT_CENTER))
		row.add_child(UiKit.lbl(after_v, 13.5, UiKit.DIM if same else UiKit.GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		rv.add_child(row)

	# inspection card for the selected system
	var sys := _sys
	var wear := float(cond.get(sys, 0.0))
	var cost: int = app.profile.repair_cost(cid, sys)
	var icard := UiKit.panel("ui_card_soft")
	icard.add_theme_stylebox_override("panel", UiKit._flat(Color(0.052, 0.072, 0.118, 0.92), Color("#2b3b56"), 9, 9, 7))
	rv.add_child(icard)
	var ih := UiKit.hbox(8)
	icard.add_child(ih)
	var iv := UiKit.vbox(3)
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ih.add_child(iv)
	var top := UiKit.hbox(6)
	top.add_child(UiKit.lbl(GameData.tr_key("garage_inspect") + ": " + GameData.tr_key("sys_" + sys), 13, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	top.add_child(UiKit.spacer(0, 0, true, false))
	top.add_child(UiKit.lbl(GameData.tr_key("garage_repair_cost") + ": " + (GameData.money(cost) if cost > 0 else GameData.tr_key("free")), 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_LEFT))
	iv.add_child(top)
	var wbar := PixelBar.new()
	wbar.custom_minimum_size = Vector2(0, 9)
	wbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wbar.value = 1.0 - wear / 100.0
	wbar.fill_color = _wear_color(wear)
	iv.add_child(wbar)
	var eff := UiKit.lbl(GameData.tr_key("garage_effect") + ": " + _effect_text(sys, wear), 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	iv.add_child(eff)
	var rbtn := UiKit.btn(GameData.tr_key("btn_repair"), "accent" if cost > 0 else "normal", "wrench", Vector2(84, 38), 13)
	rbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rbtn.disabled = cost <= 0
	rbtn.pressed.connect(func(): _repair(sys))
	ih.add_child(rbtn)

	rv.add_child(UiKit.spacer(0, 0, false, true))

	# bottom actions: shop + repair all
	var total_cost: int = app.profile.repair_all_cost(cid)
	var brow := UiKit.hbox(6)
	var all_btn := UiKit.btn(GameData.tr_key("btn_repair_all") + "  " + (GameData.money(total_cost) if total_cost > 0 else GameData.tr_key("free")), "accent" if total_cost > 0 else "normal", "wrench", Vector2(0, 40), 13)
	all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all_btn.disabled = total_cost <= 0
	all_btn.pressed.connect(func(): _repair_all())
	brow.add_child(all_btn)
	var gotoshop := UiKit.btn(GameData.tr_key("menu_shop") + " (" + GameData.num(float(installed.size())) + ")", "normal", "shop", Vector2(108, 40), 13)
	gotoshop.pressed.connect(func(): app.show_screen("shop", {}, true))
	brow.add_child(gotoshop)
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
