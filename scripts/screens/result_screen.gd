extends Control
## Post-race result: times, launch quality, "why" explanation, payouts and next steps.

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

	# ---------------- banner
	var banner_color := UiKit.GREEN if win else UiKit.RED
	var banner_key := "result_win" if win else "result_lose"
	if is_test:
		banner_color = UiKit.TEAL
		banner_key = "result_test"
	var title := UiKit.title(GameData.tr_key(banner_key), 40, banner_color, HORIZONTAL_ALIGNMENT_RIGHT)
	title.position = Vector2(18, 58); title.size = Vector2(470, 48)
	title.add_theme_constant_override("shadow_offset_y", 3)
	add_child(title)
	var sub := ""
	if is_test:
		sub = GameData.tr_key("test_lane_title") + "  •  " + GameData.event_distance_text(int(res.get("distance_m", 402)))
	else:
		sub = event_title + "  •  " + GameData.tr_key("label_opponent") + ": " + opp_name
	var subl := UiKit.lbl(sub, 15, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	subl.position = Vector2(18, 108); subl.size = Vector2(700, 24)
	add_child(subl)
	var icon_big := UiKit.icon("trophy" if win and not is_test else ("check" if is_test else "flag"), 46)
	icon_big.position = Vector2(884, 60); icon_big.size = Vector2(46, 46)
	add_child(icon_big)

	# ---------------- left panel: numbers + why
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 144); lp.size = Vector2(500, 388)
	add_child(lp)
	var lv := UiKit.vbox(6)
	lp.add_child(lv)

	# ET row: value on the left, label on the right (RTL reading order)
	var etrow := UiKit.hbox(8)
	var et := UiKit.lbl(GameData.num(time_s, 2), 42, UiKit.AMBER, "bold", HORIZONTAL_ALIGNMENT_LEFT)
	etrow.add_child(et)
	etrow.add_child(UiKit.lbl(GameData.tr_key("unit_sec"), 14, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_LEFT))
	etrow.add_child(UiKit.spacer(0, 0, true, false))
	etrow.add_child(UiKit.lbl(GameData.tr_key("result_et"), 15, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(etrow)
	if not is_test:
		var oprow := UiKit.hbox(6)
		var diff := time_s - opp_time
		oprow.add_child(UiKit.chip(("−" if diff < 0.0 else "+") + GameData.num(absf(diff), 2), "ui_chip_green" if diff < 0.0 else "ui_chip_red", 12, UiKit.GREEN if diff < 0.0 else UiKit.RED))
		oprow.add_child(UiKit.lbl(GameData.num(opp_time, 2), 19, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_LEFT))
		oprow.add_child(UiKit.lbl(GameData.tr_key("unit_sec"), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_LEFT))
		oprow.add_child(UiKit.spacer(0, 0, true, false))
		oprow.add_child(UiKit.lbl(GameData.tr_key("result_opp_et"), 14, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		lv.add_child(oprow)
	lv.add_child(UiKit.divider())

	# 2x2 fact cells (fixed min widths, wrap-safe)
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
		["result_reaction", GameData.num(float(res.get("reaction", 0.0)), 2) + " " + GameData.tr_key("unit_sec")],
		["result_top_speed", GameData.num(float(res.get("trap_speed", 0.0)) * 3.6, 0) + " " + GameData.tr_key("unit_kmh")],
		["result_launch", GameData.tr_key(launch_key)],
		["events_best", best_val],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(grid)
	for c in cells:
		var cell := UiKit.vbox(0)
		cell.custom_minimum_size = Vector2(222, 0)
		cell.add_child(UiKit.lbl(GameData.tr_key(c[0]), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		cell.add_child(UiKit.lbl(c[1], 15, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(cell)
	lv.add_child(UiKit.divider())
	lv.add_child(UiKit.lbl(GameData.tr_key("why_title"), 15, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	var why_panel := UiKit.panel("ui_panel_soft", 0)
	why_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var why_text := GameData.tr_key(str(res.get("why_key", "why_clean")), res.get("why_args", []))
	if is_test and str(res.get("why_key", "why_clean")) == "why_clean":
		why_text = GameData.tr_key("result_no_opponent")
	var wl := UiKit.lbl(why_text, 14, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why_panel.add_child(wl)
	lv.add_child(why_panel)

	# ---------------- right panel: payout + actions
	var rp := UiKit.panel("ui_panel")
	rp.position = Vector2(530, 144); rp.size = Vector2(414, 388)
	add_child(rp)
	var rv := UiKit.vbox(4)
	rp.add_child(rv)
	if is_test:
		rv.add_child(UiKit.title(GameData.tr_key("test_lane_title"), 21, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
		rv.add_child(UiKit.lbl(GameData.tr_key("result_no_opponent"), 14, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
		rv.add_child(UiKit.divider())
		var best := float(app.profile.stats().get("best_et", 0.0))
		rv.add_child(UiKit.lbl(GameData.tr_key("best_et_label"), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		rv.add_child(UiKit.title(GameData.num(best, 2) + " " + GameData.tr_key("unit_sec"), 30, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
		if bool(payout.get("new_best", false)):
			rv.add_child(UiKit.chip(GameData.tr_key("result_new_best"), "ui_chip_green", 13, UiKit.GREEN))
		rv.add_child(UiKit.lbl(GameData.tr_key("result_test_wear_note"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
		rv.add_child(UiKit.spacer(0, 0, false, true))
		var again := UiKit.btn(GameData.tr_key("result_test_again"), "accent", "play", Vector2(0, 44), 17)
		again.pressed.connect(func(): app.start_race({"test": true}))
		rv.add_child(again)
		var backt := UiKit.btn(GameData.tr_key("result_to_tuning"), "normal", "tune", Vector2(0, 40), 16)
		backt.pressed.connect(func(): app.show_screen("tuning", {}, false))
		rv.add_child(backt)
	else:
		var headrow := UiKit.hbox(8)
		headrow.add_child(UiKit.lbl(GameData.tr_key("result_reward"), 17, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
		headrow.add_child(UiKit.spacer(0, 0, true, false))
		headrow.add_child(UiKit.icon("coin", 24))
		rv.add_child(headrow)
		var reward := int(payout.get("reward", 0))
		var bonus := int(payout.get("series_bonus", 0))
		var fee := int(payout.get("entry_fee", 0))
		rv.add_child(_money_row(GameData.tr_key("result_reward"), "+" + GameData.money(reward), UiKit.CREAM if reward > 0 else UiKit.MUTED))
		if fee > 0:
			rv.add_child(_money_row(GameData.tr_key("result_entry"), "−" + GameData.money(fee) + "  (" + GameData.tr_key("result_entry_paid") + ")", UiKit.MUTED))
		if bonus > 0:
			rv.add_child(_money_row(GameData.tr_key("result_series_bonus"), "+" + GameData.money(bonus), UiKit.GREEN))
		rv.add_child(UiKit.divider())
		var total_row := UiKit.hbox(8)
		total_row.add_child(UiKit.lbl(GameData.tr_key("result_total"), 14, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
		total_row.add_child(UiKit.spacer(0, 0, true, false))
		total_row.add_child(UiKit.lbl("+" + GameData.money(int(payout.get("total", 0))), 23, UiKit.AMBER, "bold", HORIZONTAL_ALIGNMENT_LEFT))
		rv.add_child(total_row)
		if bool(payout.get("new_best", false)):
			var nb := UiKit.lbl(GameData.tr_key("result_new_best") + "  •  " + GameData.num(time_s, 2) + " " + GameData.tr_key("unit_sec"), 13, UiKit.GREEN, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
			rv.add_child(nb)
		if bool(payout.get("series_completed", false)) and sid != "":
			rv.add_child(UiKit.lbl(GameData.tr_key("result_series_champion", [GameData.series_name(sid)]), 14, UiKit.GOLD, "semi", HORIZONTAL_ALIGNMENT_RIGHT, true))
		elif bool(payout.get("first_win", false)):
			rv.add_child(UiKit.lbl(GameData.tr_key("result_first_win_note"), 12, UiKit.GREEN, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
		var unlocked: Array = res.get("unlocked_series", [])
		for us in unlocked:
			rv.add_child(UiKit.lbl(GameData.tr_key("result_unlocked_series", [GameData.series_name(str(us))]), 12, UiKit.TEAL, "semi", HORIZONTAL_ALIGNMENT_RIGHT, true))
		rv.add_child(UiKit.spacer(0, 0, false, true))
		var retry := UiKit.btn(GameData.tr_key("result_again"), "accent", "play", Vector2(0, 44), 17)
		retry.pressed.connect(func(): _retry(eid, sid))
		rv.add_child(retry)
		var toev := UiKit.btn(GameData.tr_key("result_to_events"), "normal", "event", Vector2(0, 40), 16)
		toev.pressed.connect(func(): app.show_screen("events", {"series": sid, "event": eid}, false))
		rv.add_child(toev)


func _money_row(label: String, value: String, col: Color) -> HBoxContainer:
	var r := UiKit.hbox(8)
	r.add_child(UiKit.lbl(label, 14, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	r.add_child(UiKit.spacer(0, 0, true, false))
	r.add_child(UiKit.lbl(value, 15, col, "semi", HORIZONTAL_ALIGNMENT_LEFT))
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
