extends Control
## Post-race result: verdict banner, times, launch quality, "why" explanation,
## payouts and next steps.

var app
var params: Dictionary = {}


func _ready() -> void:
	_build()


func _build() -> void:
	var res: Dictionary = params
	var is_test := bool(res.get("test", false))
	var win := bool(res.get("win", false))
	var time_s := float(res.get("time", 0.0))
	var opp_time := float(res.get("opp_time", 0.0))
	var eid := str(res.get("event_id", ""))
	var sid := str(res.get("series", ""))
	if sid == "" and eid != "" and GameData.events.has(eid):
		sid = str(GameData.events[eid]["series"])
	var payout: Dictionary = res.get("payout", {})
	var event_title := ""
	if eid != "" and GameData.events.has(eid):
		event_title = GameData.tr_key(GameData.events[eid]["name_key"])
	var opp_name := ""
	if res.has("opponent_id") and GameData.opponents.has(str(res["opponent_id"])):
		opp_name = GameData.tr_key(GameData.opponents[str(res["opponent_id"])]["name_key"])

	# ---------------- verdict banner
	var banner_color := UiKit.GREEN if win else UiKit.RED
	var banner_key := "result_win" if win else "result_lose"
	var banner_style := "ui_banner_win" if win else "ui_banner_lose"
	var tile_style := "ui_icon_tile_green" if win else "ui_icon_tile_red"
	var tile_icon := "trophy" if win else "flag"
	if is_test:
		banner_color = UiKit.TEAL
		banner_key = "result_test"
		banner_style = "ui_banner_test"
		tile_style = "ui_icon_tile_teal"
		tile_icon = "check"
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UiKit.sbox(banner_style))
	banner.position = Vector2(16, 58); banner.size = Vector2(928, 74)
	add_child(banner)
	var bh := UiKit.hbox(12)
	banner.add_child(bh)
	var btile := UiKit.tile(tile_icon, 28, 48, tile_style)
	btile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(btile)
	var bv := UiKit.vbox(0)
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := UiKit.title(GameData.tr_key(banner_key), 30, banner_color, HORIZONTAL_ALIGNMENT_RIGHT)
	title.add_theme_constant_override("shadow_offset_y", 2)
	bv.add_child(title)
	var sub := ""
	if is_test:
		sub = GameData.tr_key("test_lane_title") + "  •  " + GameData.event_distance_text(int(res.get("distance_m", 402)))
	else:
		sub = event_title + "  •  " + GameData.tr_key("label_opponent") + ": " + opp_name
	bv.add_child(UiKit.lbl(sub, 12.5, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	bh.add_child(bv)
	if bool(payout.get("new_best", false)):
		var nb_chip := UiKit.chip(GameData.tr_key("result_new_best"), "ui_chip_green", 12, UiKit.GREEN)
		bh.add_child(nb_chip)

	# ---------------- left panel: numbers + why
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 142); lp.size = Vector2(540, 382)
	add_child(lp)
	var lv := UiKit.vbox(7)
	lp.add_child(lv)

	var times := UiKit.hbox(10)
	var et_cell := UiKit.vbox(0)
	et_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	et_cell.add_child(UiKit.lbl(GameData.tr_key("result_et"), 11.5, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	var etrow := UiKit.hbox(6)
	etrow.add_child(UiKit.lbl(GameData.num(time_s, 2), 36, UiKit.AMBER, "bold", HORIZONTAL_ALIGNMENT_LEFT))
	etrow.add_child(UiKit.lbl(GameData.tr_key("unit_sec"), 13, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_LEFT))
	et_cell.add_child(etrow)
	times.add_child(et_cell)
	if not is_test:
		var op_cell := UiKit.vbox(0)
		op_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		op_cell.add_child(UiKit.lbl(GameData.tr_key("result_opp_et"), 11.5, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
		var oprow := UiKit.hbox(6)
		oprow.alignment = BoxContainer.ALIGNMENT_END
		var diff := time_s - opp_time
		oprow.add_child(UiKit.lbl(GameData.num(opp_time, 2), 22, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		oprow.add_child(UiKit.lbl(GameData.tr_key("unit_sec"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_LEFT))
		var diff_val := ("−" if diff < 0.0 else "+") + GameData.num(absf(diff), 2)
		var diff_chip := UiKit.chip(diff_val, "ui_chip_green" if diff < 0.0 else "ui_chip_red", 11.5, UiKit.GREEN if diff < 0.0 else UiKit.RED)
		(diff_chip.get_child(0) as Label).text_direction = Control.TEXT_DIRECTION_LTR
		oprow.add_child(diff_chip)
		op_cell.add_child(oprow)
		times.add_child(op_cell)
	lv.add_child(times)
	lv.add_child(UiKit.divider())

	# 2x2 fact tiles
	var launch_key := "opp_launch_good"
	var lq := str(res.get("launch_quality", "good"))
	if lq == "perfect": launch_key = "race_launch_perfect"
	elif lq == "spin": launch_key = "race_launch_spin"
	elif lq == "bog": launch_key = "race_launch_bog"
	var best_val := "—"
	if not is_test:
		var be := float(payout.get("event_best_et", _best_for(eid)))
		if be > 0.0:
			best_val = GameData.num(be, 2) + " " + GameData.tr_key("unit_sec")
	elif float(app.profile.stats().get("best_et", 0.0)) > 0.0:
		best_val = GameData.num(float(app.profile.stats().get("best_et", 0.0)), 2) + " " + GameData.tr_key("unit_sec")
	var cells := [
		["result_reaction", GameData.num(float(res.get("reaction", 0.0)), 2) + " " + GameData.tr_key("unit_sec"), UiKit.CREAM],
		["result_top_speed", GameData.num(float(res.get("trap_speed", 0.0)) * 3.6, 0) + " " + GameData.tr_key("unit_kmh"), UiKit.CREAM],
		["result_launch", GameData.tr_key(launch_key), UiKit.GREEN if lq == "perfect" else (UiKit.RED if lq in ["spin", "bog"] else UiKit.CREAM)],
		["events_best", best_val, UiKit.TEAL],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 6)
	lv.add_child(grid)
	for c in cells:
		var box := UiKit.stat_box(GameData.tr_key(c[0]), str(c[1]), c[2], 14, 10.5)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(box)
	lv.add_child(UiKit.divider())

	var why_head := UiKit.hbox(6)
	why_head.add_child(UiKit.icon("info", 16))
	why_head.add_child(UiKit.lbl(GameData.tr_key("why_title"), 14, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(why_head)
	var why_panel := UiKit.panel("ui_callout")
	why_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var why_text := GameData.tr_key(str(res.get("why_key", "why_clean")), res.get("why_args", []))
	if is_test and str(res.get("why_key", "why_clean")) == "why_clean":
		why_text = GameData.tr_key("result_no_opponent")
	var wl := UiKit.lbl(why_text, 13, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wl.add_theme_constant_override("line_spacing", 2)
	why_panel.add_child(wl)
	lv.add_child(why_panel)

	# ---------------- right panel: payout + actions
	var rp := UiKit.panel("ui_panel")
	rp.position = Vector2(568, 142); rp.size = Vector2(376, 382)
	add_child(rp)
	var rv := UiKit.vbox(6)
	rp.add_child(rv)
	if is_test:
		rv.add_child(UiKit.section_label(GameData.tr_key("test_lane_title")))
		rv.add_child(UiKit.lbl(GameData.tr_key("result_no_opponent"), 12.5, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
		rv.add_child(UiKit.divider())
		rv.add_child(UiKit.lbl(GameData.tr_key("best_et_label"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		rv.add_child(UiKit.title(GameData.num(float(app.profile.stats().get("best_et", 0.0)), 2) + " " + GameData.tr_key("unit_sec"), 30, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
		if bool(payout.get("new_best", false)):
			var nbc := UiKit.chip(GameData.tr_key("result_new_best"), "ui_chip_green", 12.5, UiKit.GREEN)
			rv.add_child(nbc)
		var wear := UiKit.lbl(GameData.tr_key("result_test_wear_note"), 11.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
		rv.add_child(wear)
		rv.add_child(UiKit.spacer(0, 0, false, true))
		var again := UiKit.btn(GameData.tr_key("result_test_again"), "accent", "play", Vector2(0, 46), 16)
		again.pressed.connect(func(): app.start_race({"test": true}))
		rv.add_child(again)
		var backt := UiKit.btn(GameData.tr_key("result_to_tuning"), "normal", "tune", Vector2(0, 42), 14.5)
		backt.pressed.connect(func(): app.show_screen("tuning", {}, false))
		rv.add_child(backt)
	else:
		var headrow := UiKit.hbox(8)
		headrow.add_child(UiKit.icon("coin", 22))
		headrow.add_child(UiKit.lbl(GameData.tr_key("result_reward"), 16, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
		headrow.add_child(UiKit.spacer(0, 0, true, false))
		rv.add_child(headrow)
		var reward := int(payout.get("reward", 0))
		var bonus := int(payout.get("series_bonus", 0))
		var fee := int(payout.get("entry_fee", 0))
		rv.add_child(_money_row(GameData.tr_key("result_reward"), "+" + GameData.money(reward), UiKit.CREAM if reward > 0 else UiKit.MUTED, true))
		if fee > 0:
			rv.add_child(_money_row(GameData.tr_key("result_entry") + " (" + GameData.tr_key("result_entry_paid") + ")", "−" + GameData.money(fee), UiKit.MUTED, true))
		if bonus > 0:
			rv.add_child(_money_row(GameData.tr_key("result_series_bonus"), "+" + GameData.money(bonus), UiKit.GREEN, true))
		rv.add_child(UiKit.divider())
		var total_row := UiKit.hbox(8)
		total_row.add_child(UiKit.lbl(GameData.tr_key("result_total"), 13, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
		total_row.add_child(UiKit.spacer(0, 0, true, false))
		var total_lbl := UiKit.lbl("+" + GameData.money(int(payout.get("total", 0))), 24, UiKit.AMBER, "bold", HORIZONTAL_ALIGNMENT_LEFT)
		total_lbl.text_direction = Control.TEXT_DIRECTION_LTR
		total_row.add_child(total_lbl)
		rv.add_child(total_row)
		if bool(payout.get("new_best", false)):
			rv.add_child(UiKit.lbl(GameData.tr_key("result_new_best") + "  •  " + GameData.num(time_s, 2) + " " + GameData.tr_key("unit_sec"), 12.5, UiKit.GREEN, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
		if bool(payout.get("series_completed", false)) and sid != "":
			rv.add_child(UiKit.lbl(GameData.tr_key("result_series_champion", [GameData.series_name(sid)]), 13, UiKit.GOLD, "semi", HORIZONTAL_ALIGNMENT_RIGHT, true))
		elif bool(payout.get("first_win", false)):
			rv.add_child(UiKit.lbl(GameData.tr_key("result_first_win_note"), 11.5, UiKit.GREEN, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
		var unlocked: Array = res.get("unlocked_series", [])
		for us in unlocked:
			rv.add_child(UiKit.lbl(GameData.tr_key("result_unlocked_series", [GameData.series_name(str(us))]), 11.5, UiKit.TEAL, "semi", HORIZONTAL_ALIGNMENT_RIGHT, true))
		rv.add_child(UiKit.spacer(0, 0, false, true))
		var retry := UiKit.btn(GameData.tr_key("result_again"), "accent", "play", Vector2(0, 46), 16)
		retry.pressed.connect(func(): _retry(eid, sid))
		rv.add_child(retry)
		var toev := UiKit.btn(GameData.tr_key("result_to_events"), "normal", "event", Vector2(0, 42), 14.5)
		toev.pressed.connect(func(): app.show_screen("events", {"series": sid, "event": eid}, false))
		rv.add_child(toev)


func _money_row(label: String, value: String, col: Color, ltr: bool = false) -> HBoxContainer:
	var r := UiKit.hbox(8)
	r.add_child(UiKit.lbl(label, 12.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	r.add_child(UiKit.spacer(0, 0, true, false))
	var vl := UiKit.lbl(value, 13.5, col, "semi", HORIZONTAL_ALIGNMENT_LEFT)
	if ltr:
		vl.text_direction = Control.TEXT_DIRECTION_LTR
	r.add_child(vl)
	return r


func _best_for(eid: String) -> float:
	if eid == "" or not GameData.events.has(eid):
		return float(app.profile.stats().get("best_et", 0.0))
	return float(app.profile.event_state(eid).get("best_et", 0.0))


func _retry(eid: String, sid: String) -> void:
	if eid == "":
		app.start_race({"test": true})
		return
	if not app.profile.event_unlocked(eid):
		app.toast(GameData.tr_key("events_locked_event"), "ui_chip_amber")
		return
	var ev: Dictionary = GameData.events[eid]
	if app.profile.currency() < int(ev["entry_fee"]):
		app.toast(GameData.tr_key("events_need_money"), "ui_chip_red")
		return
	if app.profile.start_event(eid):
		app.save_game()
		app.start_race({"event_id": eid, "test": false, "series": sid})
