extends Control
## Championship / events ladder for the three leagues.

var app
var params: Dictionary = {}
var _series := "rookie"
var _event := ""


func _ready() -> void:
	_series = str(params.get("series", "rookie"))
	_event = str(params.get("event", ""))
	if not GameData.series.has(_series):
		_series = "rookie"
	if _event == "":
		_event = _default_event()
	_build()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _refresh(series: String = "", event: String = "") -> void:
	if series != "":
		_series = series
	if event != "":
		_event = event
	if _event == "" or not GameData.events.has(_event) or GameData.events[_event]["series"] != _series:
		_event = _default_event()
	_clear()
	_build()


func _default_event() -> String:
	var evs: Array = GameData.series_events(_series)
	for eid in evs:
		if app.profile.event_unlocked(eid) and not app.profile.event_won(eid):
			return eid
	return str(evs[0])


func _prev_series(sid: String) -> String:
	var order := int(GameData.series[sid].get("order", 1))
	for s in GameData.series_list:
		if int(GameData.series[s].get("order", 0)) == order - 1:
			return s
	return ""


func _series_lock_text(sid: String) -> String:
	var prev := _prev_series(sid)
	if prev == "":
		return ""
	var need := int(GameData.balance.get("series_unlock_wins", {}).get(sid, 0))
	var have: int = app.profile.series_wins(prev)
	if have >= need:
		return ""
	return GameData.tr_key("events_locked_series", [GameData.num(float(need - have))])


func _event_lock_text(eid: String) -> String:
	var ev: Dictionary = GameData.events[eid]
	if not app.profile.series_unlocked(str(ev["series"])):
		return _series_lock_text(str(ev["series"]))
	var req := str(ev.get("requires", ""))
	if req != "" and not app.profile.event_won(req):
		return GameData.tr_key("events_locked_event")
	return ""


func _build() -> void:
	# ---------------- series tabs
	var sx := 16.0
	for sid in GameData.series_list:
		var s: Dictionary = GameData.series[sid]
		var unlocked: bool = app.profile.series_unlocked(sid)
		var txt := GameData.tr_key(s["name_key"])
		if not unlocked:
			txt += "  •  " + GameData.tr_key("locked")
		var b := UiKit.btn(txt, "tab_active" if sid == _series else "tab", "lock" if not unlocked else "", Vector2(204, 38), 15)
		b.position = Vector2(sx, 64); b.size = Vector2(204, 38)
		var sid2: String = sid
		b.pressed.connect(func():
			if not app.profile.series_unlocked(sid2):
				app.toast(_series_lock_text(sid2), "ui_chip_amber")
			else:
				_refresh(sid2, "")
		)
		add_child(b)
		sx += 210.0

	# ---------------- event list (left)
	var evs: Array = GameData.series_events(_series)
	var y := 112.0
	for i in evs.size():
		var eid: String = evs[i]
		add_child(_event_card(eid, i, y))
		y += 102.0

	# ---------------- detail panel (right)
	var dp := UiKit.panel("ui_panel")
	dp.position = Vector2(566, 112); dp.size = Vector2(378, 420)
	add_child(dp)
	var dv := UiKit.vbox(6)
	dp.add_child(dv)
	var ev: Dictionary = GameData.events[_event]
	var unlock_text := _event_lock_text(_event)
	var unlocked := unlock_text == ""
	var st: Dictionary = app.profile.event_state(_event)
	dv.add_child(UiKit.title(GameData.tr_key(ev["name_key"]), 22, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	var desc := UiKit.lbl(GameData.tr_key(ev["desc_key"]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	desc.custom_minimum_size = Vector2(340, 0)
	dv.add_child(desc)
	dv.add_child(UiKit.divider())

	# opponent
	var opp: Dictionary = GameData.opponents[ev["opponent"]]
	var orow := UiKit.hbox(8)
	var ov := UiKit.vbox(1)
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov.add_child(UiKit.lbl(GameData.tr_key("events_opponent"), 12, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	ov.add_child(UiKit.lbl(GameData.tr_key(opp["name_key"]), 17, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	var car_name := GameData.car_name(str(opp["car_id"])) + " • " + GameData.paint_name(str(opp["paint"]))
	ov.add_child(UiKit.lbl(car_name, 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	orow.add_child(ov)
	orow.add_child(UiKit.icon("race", 34))
	dv.add_child(orow)
	var traits := UiKit.hbox(5)
	var ai: Dictionary = opp["ai"]
	var launch_txt := GameData.tr_key("opp_launch_good")
	if float(ai.get("launch_offset", 0.0)) > 150.0:
		launch_txt = GameData.tr_key("opp_launch_hot")
	elif float(ai.get("launch_offset", 0.0)) < -150.0:
		launch_txt = GameData.tr_key("opp_launch_careful")
	traits.add_child(UiKit.chip(GameData.tr_key("opp_traits_reaction") + " " + GameData.num(float(ai.get("reaction", 0.2)), 2) + " " + GameData.tr_key("unit_sec"), "ui_chip", 11, UiKit.CREAM))
	traits.add_child(UiKit.chip(GameData.tr_key("opp_traits_launch") + " " + launch_txt, "ui_chip", 11, UiKit.CREAM))
	traits.add_child(UiKit.chip(GameData.tr_key("opp_traits_shift") + " " + GameData.percent(float(ai.get("shift_frac", 0.94)), 0), "ui_chip", 11, UiKit.CREAM))
	dv.add_child(traits)
	var opp_desc := UiKit.lbl(GameData.tr_key(opp["desc_key"]), 12, UiKit.MUTED, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	opp_desc.custom_minimum_size = Vector2(340, 0)
	dv.add_child(opp_desc)
	dv.add_child(UiKit.divider())

	# facts: distance, entry fee, reward, best
	var rows := [
		["events_distance", GameData.event_distance_text(int(ev["distance_m"]))],
		["events_entry", GameData.money(int(ev["entry_fee"])) if int(ev["entry_fee"]) > 0 else GameData.tr_key("free")],
		["events_reward", GameData.money(int(ev["reward_win"])) + "  (" + GameData.tr_key("events_repeat_reward") + ": " + GameData.money(int(ev["reward_repeat"])) + ")"],
		["events_best", (GameData.num(float(st.get("best_et", 0.0)), 2) + " " + GameData.tr_key("unit_sec")) if float(st.get("best_et", 0.0)) > 0.0 else GameData.tr_key("events_not_won")],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 3)
	dv.add_child(grid)
	for r in rows:
		var kl := UiKit.lbl(GameData.tr_key(r[0]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
		kl.custom_minimum_size.x = 112
		grid.add_child(kl)
		var vl := UiKit.lbl(r[1], 13, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
		vl.custom_minimum_size.x = 236
		vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(vl)

	# series progress + bonus
	var wins: int = app.profile.series_wins(_series)
	var total_ev: int = GameData.series_events(_series).size()
	var prow := UiKit.hbox(8)
	prow.add_child(UiKit.lbl(GameData.tr_key("events_progress") + " " + GameData.num(float(wins)) + "/" + GameData.num(float(total_ev)), 13, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	prow.add_child(UiKit.spacer(0, 0, true, false))
	prow.add_child(UiKit.icon("trophy", 22))
	prow.add_child(UiKit.lbl(GameData.money(int(GameData.balance["economy"]["series_bonus"].get(_series, 0))), 13, UiKit.GOLD, "semi", HORIZONTAL_ALIGNMENT_LEFT))
	dv.add_child(prow)
	var pb := PixelBar.new()
	pb.custom_minimum_size = Vector2(0, 12)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.value = float(wins) / maxf(1.0, float(total_ev))
	pb.fill_color = UiKit.GREEN if app.profile.series_claimed(_series) else UiKit.AMBER
	dv.add_child(pb)
	if app.profile.series_claimed(_series):
		dv.add_child(UiKit.lbl(GameData.tr_key("events_series_claimed"), 12, UiKit.GREEN, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	dv.add_child(UiKit.spacer(0, 0, false, true))
	if not unlocked:
		dv.add_child(UiKit.lbl(unlock_text, 13, UiKit.RED, "medium", HORIZONTAL_ALIGNMENT_RIGHT, true))
	var start := UiKit.btn(GameData.tr_key("btn_start_race"), "accent", "play", Vector2(0, 46), 18)
	start.disabled = not unlocked
	start.pressed.connect(func(): _start_event(_event))
	dv.add_child(start)


func _event_card(eid: String, idx: int, y: float) -> Button:
	var ev: Dictionary = GameData.events[eid]
	var sel := eid == _event
	var b := Button.new()
	b.position = Vector2(16, y); b.size = Vector2(536, 92); b.custom_minimum_size = Vector2(536, 92)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", UiKit.sbox("ui_card_selected" if sel else "ui_card"))
	b.add_theme_stylebox_override("hover", UiKit.sbox("ui_card_selected" if sel else "ui_card_hover"))
	b.add_theme_stylebox_override("pressed", UiKit.sbox("ui_card_selected"))
	b.add_theme_stylebox_override("focus", UiKit.sbox("ui_card_selected" if sel else "ui_card_hover"))
	b.pressed.connect(func(): _refresh("", eid))
	if UiKit.on_click.is_valid():
		b.pressed.connect(UiKit.on_click)
	# order
	var ordl := UiKit.lbl(GameData.num(float(ev["order"])), 26, UiKit.AMBER if sel else UiKit.MUTED, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	ordl.position = Vector2(484, 10); ordl.size = Vector2(40, 34)
	ordl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ordl)
	# name
	var nm := UiKit.lbl(GameData.tr_key(ev["name_key"]), 18, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	nm.position = Vector2(124, 8); nm.size = Vector2(356, 28)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var ds := UiKit.lbl(GameData.tr_key(ev["desc_key"]), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	ds.position = Vector2(124, 36); ds.size = Vector2(356, 32)
	ds.max_lines_visible = 2
	ds.clip_text = true
	ds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ds)
	# footer: distance + reward/status
	var reward_txt := GameData.money(int(ev["reward_win"])) + " + " + GameData.event_distance_text(int(ev["distance_m"]))
	if app.profile.event_won(eid):
		reward_txt = "✓ " + GameData.tr_key("events_win") + "  •  " + GameData.money(int(ev["reward_win"])) + "  •  " + GameData.event_distance_text(int(ev["distance_m"]))
	elif _event_lock_text(eid) != "":
		reward_txt = GameData.tr_key("locked") + "  •  " + GameData.event_distance_text(int(ev["distance_m"]))
	else:
		reward_txt = GameData.money(int(ev["reward_win"])) + "  •  " + GameData.event_distance_text(int(ev["distance_m"]))
	var ft := UiKit.lbl(reward_txt, 12, UiKit.GREEN if app.profile.event_won(eid) else (UiKit.AMBER if _event_lock_text(eid) == "" else UiKit.MUTED), "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	ft.position = Vector2(124, 68); ft.size = Vector2(382, 18)
	ft.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ft)
	# left icon: lock / trophy / play
	var ic_name := "play" if _event_lock_text(eid) == "" else "lock"
	if app.profile.event_won(eid):
		ic_name = "check"
	var ic := UiKit.icon(ic_name, 34)
	ic.position = Vector2(26, 26); ic.size = Vector2(34, 34)
	b.add_child(ic)
	var best := float(app.profile.event_state(eid).get("best_et", 0.0))
	if best > 0.0:
		var bl := UiKit.lbl(GameData.num(best, 2), 13, UiKit.TEAL, "semi", HORIZONTAL_ALIGNMENT_CENTER)
		bl.position = Vector2(8, 62); bl.size = Vector2(72, 18)
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bl)
	return b


func _start_event(eid: String) -> void:
	var lock := _event_lock_text(eid)
	if lock != "":
		app.toast(lock, "ui_chip_amber")
		return
	var ev: Dictionary = GameData.events[eid]
	var fee := int(ev["entry_fee"])
	if app.profile.currency() < fee:
		app.toast(GameData.tr_key("events_need_money"), "ui_chip_red")
		return
	if app.profile.start_event(eid):
		app.save_game()
		if fee > 0:
			app.toast(GameData.tr_key("events_entry_paid", [GameData.int_num(fee)]))
		app.start_race({"event_id": eid, "test": false, "series": _series})
