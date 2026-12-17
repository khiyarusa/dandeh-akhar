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
	# ---------------- series tabs (right to left, above the event list column only)
	var tab_w := (540.0 - 16.0) / 3.0
	var n := GameData.series_list.size()
	for i in n:
		var sid: String = str(GameData.series_list[i])
		var s: Dictionary = GameData.series[sid]
		var unlocked: bool = app.profile.series_unlocked(sid)
		var txt := GameData.tr_key(s["name_key"])
		if not unlocked:
			txt += "  •  " + GameData.tr_key("locked")
		var b := UiKit.btn(txt, "tab_active" if sid == _series else "tab", "", Vector2(tab_w, 34), 13)
		b.position = Vector2(16.0 + float(n - 1 - i) * (tab_w + 8.0), 58)
		b.size = Vector2(tab_w, 34)
		if not unlocked and sid != _series:
			b.add_theme_color_override("font_color", UiKit.MUTED)
		var sid2: String = sid
		b.pressed.connect(func():
			if not app.profile.series_unlocked(sid2):
				app.toast(_series_lock_text(sid2), "ui_chip_amber")
			else:
				_refresh(sid2, "")
		)
		add_child(b)

	# ---------------- event list (left)
	var evs: Array = GameData.series_events(_series)
	for i in evs.size():
		var eid: String = str(evs[i])
		add_child(_event_card(eid, i))

	# ---------------- detail panel (right)
	var dp := UiKit.panel("ui_panel")
	dp.position = Vector2(568, 58); dp.size = Vector2(376, 478)
	add_child(dp)
	var dv := UiKit.vbox(4)
	dp.add_child(dv)
	var ev: Dictionary = GameData.events[_event]
	var unlock_text := _event_lock_text(_event)
	var unlocked := unlock_text == ""
	var st: Dictionary = app.profile.event_state(_event)
	dv.add_child(UiKit.title(GameData.tr_key(ev["name_key"]), 20, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	var desc := UiKit.lbl(GameData.tr_key(ev["desc_key"]), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	desc.add_theme_constant_override("line_spacing", 1)
	dv.add_child(desc)
	dv.add_child(UiKit.divider())

	# opponent card
	var opp: Dictionary = GameData.opponents[ev["opponent"]]
	var ocard := UiKit.panel("ui_card_soft")
	ocard.add_theme_stylebox_override("panel", UiKit._flat(Color(0.048, 0.068, 0.11, 0.88), Color("#1f2c42"), 9, 9, 6))
	dv.add_child(ocard)
	var ovbox := UiKit.vbox(5)
	ocard.add_child(ovbox)
	var orow := UiKit.hbox(8)
	var otile := UiKit.tile("race", 22, 38, "ui_icon_tile_amber")
	orow.add_child(otile)
	var ov := UiKit.vbox(0)
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov.add_child(UiKit.lbl(GameData.tr_key("events_opponent"), 10.5, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	ov.add_child(UiKit.lbl(GameData.tr_key(opp["name_key"]), 15.5, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	var car_name := GameData.car_name(str(opp["car_id"])) + " • " + GameData.paint_name(str(opp["paint"]))
	ov.add_child(UiKit.lbl(car_name, 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	orow.add_child(ov)
	ovbox.add_child(orow)
	var traits := HFlowContainer.new()
	traits.add_theme_constant_override("h_separation", 5)
	traits.add_theme_constant_override("v_separation", 4)
	var ai: Dictionary = opp["ai"]
	var launch_txt := GameData.tr_key("opp_launch_good")
	if float(ai.get("launch_offset", 0.0)) > 150.0:
		launch_txt = GameData.tr_key("opp_launch_hot")
	elif float(ai.get("launch_offset", 0.0)) < -150.0:
		launch_txt = GameData.tr_key("opp_launch_careful")
	traits.add_child(UiKit.chip(GameData.tr_key("opp_traits_reaction") + " " + GameData.num(float(ai.get("reaction", 0.2)), 2), "ui_chip", 10.5, UiKit.CREAM))
	traits.add_child(UiKit.chip(GameData.tr_key("opp_traits_launch") + " " + launch_txt, "ui_chip", 10.5, UiKit.CREAM))
	traits.add_child(UiKit.chip(GameData.tr_key("opp_traits_shift") + " " + GameData.percent(float(ai.get("shift_frac", 0.94))), "ui_chip", 10.5, UiKit.CREAM))
	ovbox.add_child(traits)
	var opp_desc := UiKit.lbl(GameData.tr_key(opp["desc_key"]), 11.5, UiKit.MUTED, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	opp_desc.add_theme_constant_override("line_spacing", 1)
	ovbox.add_child(opp_desc)
	dv.add_child(UiKit.divider())

	# facts
	var reward_txt := GameData.money(int(ev["reward_win"])) + "  (" + GameData.tr_key("events_repeat_reward") + ": " + GameData.money(int(ev["reward_repeat"])) + ")"
	var best_val := (GameData.num(float(st.get("best_et", 0.0)), 2) + " " + GameData.tr_key("unit_sec")) if float(st.get("best_et", 0.0)) > 0.0 else GameData.tr_key("events_not_won")
	var rows := [
		["events_distance", GameData.event_distance_text(int(ev["distance_m"])), UiKit.CREAM],
		["events_entry", GameData.money(int(ev["entry_fee"])) if int(ev["entry_fee"]) > 0 else GameData.tr_key("free"), UiKit.CREAM],
		["events_reward", reward_txt, UiKit.AMBER_BRIGHT],
		["events_best", best_val, UiKit.TEAL],
	]
	for r in rows:
		dv.add_child(_fact_row(GameData.tr_key(r[0]), str(r[1]), r[2]))

	# series progress + bonus
	var wins: int = app.profile.series_wins(_series)
	var total_ev: int = GameData.series_events(_series).size()
	var prow := UiKit.hbox(6)
	prow.add_child(UiKit.lbl(GameData.tr_key("events_progress"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	prow.add_child(UiKit.lbl(GameData.num(float(wins)) + "/" + GameData.num(float(total_ev)), 12.5, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	prow.add_child(UiKit.spacer(0, 0, true, false))
	prow.add_child(UiKit.icon("trophy", 18))
	prow.add_child(UiKit.lbl(GameData.money(int(GameData.balance["economy"]["series_bonus"].get(_series, 0))), 12.5, UiKit.GOLD, "semi", HORIZONTAL_ALIGNMENT_LEFT))
	dv.add_child(prow)
	var pb := PixelBar.new()
	pb.custom_minimum_size = Vector2(0, 10)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.value = float(wins) / maxf(1.0, float(total_ev))
	pb.fill_color = UiKit.GREEN if app.profile.series_claimed(_series) else UiKit.AMBER
	dv.add_child(pb)
	if app.profile.series_claimed(_series):
		dv.add_child(UiKit.lbl(GameData.tr_key("events_series_claimed"), 11.5, UiKit.GREEN, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	dv.add_child(UiKit.spacer(0, 0, false, true))
	if not unlocked:
		var ul := UiKit.lbl(unlock_text, 12, UiKit.RED, "medium", HORIZONTAL_ALIGNMENT_RIGHT, true)
		dv.add_child(ul)
	var start := UiKit.btn(GameData.tr_key("btn_start_race"), "accent", "play", Vector2(0, 44), 17)
	start.add_theme_constant_override("icon_max_width", 22)
	start.disabled = not unlocked
	start.pressed.connect(func(): _start_event(_event))
	dv.add_child(start)


func _fact_row(label_text: String, value_text: String, value_color: Color) -> HBoxContainer:
	var row := UiKit.hbox(6)
	var kl := UiKit.lbl(label_text, 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	kl.custom_minimum_size.x = 92
	row.add_child(kl)
	var vl := UiKit.lbl(value_text, 12, value_color, "semi", HORIZONTAL_ALIGNMENT_RIGHT, true)
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vl.add_theme_constant_override("line_spacing", 1)
	row.add_child(vl)
	return row


func _event_card(eid: String, idx: int) -> Button:
	var ev: Dictionary = GameData.events[eid]
	var sel := eid == _event
	var w := 540.0
	var h := 98.0
	var b := Button.new()
	b.position = Vector2(16, 98.0 + float(idx) * 105.0)
	b.size = Vector2(w, h)
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", UiKit.sbox("ui_card_selected" if sel else "ui_card"))
	b.add_theme_stylebox_override("hover", UiKit.sbox("ui_card_selected" if sel else "ui_card_hover"))
	b.add_theme_stylebox_override("pressed", UiKit.sbox("ui_card_selected"))
	b.add_theme_stylebox_override("focus", UiKit.focus_ring())
	b.pressed.connect(func(): _refresh("", eid))
	if UiKit.on_click.is_valid():
		b.pressed.connect(UiKit.on_click)

	# order badge (right)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UiKit.sbox("ui_icon_tile_amber" if sel else "ui_icon_tile"))
	badge.position = Vector2(w - 12 - 40, 12); badge.size = Vector2(40, 40)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ordl := UiKit.lbl(GameData.num(float(ev["order"])), 18, UiKit.AMBER_BRIGHT if sel else UiKit.DIM, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	ordl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(ordl)
	b.add_child(badge)

	# name + description
	var nm := UiKit.lbl(GameData.tr_key(ev["name_key"]), 16, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	nm.position = Vector2(92, 8); nm.size = Vector2(388, 26)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var ds := UiKit.lbl(GameData.tr_key(ev["desc_key"]), 11.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	ds.position = Vector2(92, 36); ds.size = Vector2(388, 32)
	ds.max_lines_visible = 2
	ds.clip_text = true
	ds.add_theme_constant_override("line_spacing", 1)
	ds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ds)

	# footer chips
	var won: bool = app.profile.event_won(eid)
	var lock := _event_lock_text(eid)
	var foot := UiKit.hbox(5)
	foot.position = Vector2(92, 70); foot.size = Vector2(388, 22)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if won:
		foot.add_child(UiKit.chip(GameData.tr_key("events_win"), "ui_chip_green", 11.5, UiKit.GREEN))
		foot.add_child(UiKit.chip(GameData.money(int(ev["reward_win"])), "ui_chip_amber", 11.5, UiKit.AMBER_BRIGHT))
	elif lock != "":
		foot.add_child(UiKit.chip(GameData.tr_key("locked"), "ui_chip", 11.5, UiKit.MUTED))
	else:
		foot.add_child(UiKit.chip(GameData.money(int(ev["reward_win"])), "ui_chip_amber", 11.5, UiKit.AMBER_BRIGHT))
	foot.add_child(UiKit.chip(GameData.event_distance_text(int(ev["distance_m"])), "ui_chip", 11.5, UiKit.CREAM))
	b.add_child(foot)

	# left status column: icon tile + best time
	var ic_name := "play" if lock == "" else "lock"
	var tile_style := "ui_icon_tile_amber"
	if won:
		ic_name = "check"
		tile_style = "ui_icon_tile_green"
	elif lock != "":
		tile_style = "ui_icon_tile"
	var ic := UiKit.tile(ic_name, 22, 38, tile_style)
	ic.position = Vector2(16, 12); ic.size = Vector2(38, 38)
	b.add_child(ic)
	var best := float(app.profile.event_state(eid).get("best_et", 0.0))
	if best > 0.0:
		var bl := UiKit.lbl(GameData.num(best, 2), 12, UiKit.TEAL, "semi", HORIZONTAL_ALIGNMENT_CENTER)
		bl.position = Vector2(8, 58); bl.size = Vector2(54, 20)
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bl)
	if sel:
		var strip := Panel.new()
		var ss := StyleBoxFlat.new()
		ss.bg_color = UiKit.AMBER
		ss.set_corner_radius_all(2)
		strip.add_theme_stylebox_override("panel", ss)
		strip.position = Vector2(w - 3.0, 12); strip.size = Vector2(3, h - 24)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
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
