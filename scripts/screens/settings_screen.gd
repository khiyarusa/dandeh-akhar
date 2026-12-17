extends Control
## Settings: accessibility, audio, left-hand mode, reduce motion, reset.

var app
var params: Dictionary = {}


func _ready() -> void:
	_build()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _refresh() -> void:
	_clear()
	_build()


func _build() -> void:
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 58); lp.size = Vector2(570, 468)
	add_child(lp)
	var lv := UiKit.vbox(7)
	lp.add_child(lv)
	var head := UiKit.hbox(8)
	head.add_child(UiKit.title(GameData.tr_key("settings_title"), 21, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(UiKit.spacer(0, 0, true, false))
	head.add_child(UiKit.icon("settings", 20))
	lv.add_child(head)
	lv.add_child(UiKit.lbl(GameData.tr_key("settings_hint"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(UiKit.divider())

	var items := [
		["auto_shift", "settings_auto_shift", "settings_auto_shift_desc", "auto"],
		["auto_launch", "settings_auto_launch", "settings_auto_launch_desc", "race"],
		["left_hand", "settings_left_hand", "settings_left_hand_desc", "lefty"],
		["sound", "settings_sound", "settings_sound_desc", "sound"],
		["music", "settings_music", "settings_music_desc", "music"],
		["reduce_motion", "settings_reduce_motion", "settings_reduce_motion_desc", "speed"],
	]
	for it in items:
		var key := str(it[0])
		var on: bool = app.profile.setting(key)
		var rowp := PanelContainer.new()
		rowp.add_theme_stylebox_override("panel", UiKit._flat(Color(0.048, 0.068, 0.11, 0.9), Color("#22314a") if not on else Color(0.45, 0.36, 0.2, 0.85), 10, 10, 6))
		rowp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := UiKit.hbox(8)
		rowp.add_child(h)
		var tile := UiKit.tile(str(it[3]), 20, 34, "ui_icon_tile_amber" if on else "ui_icon_tile")
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(tile)
		var v := UiKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UiKit.lbl(GameData.tr_key(it[1]), 14.5, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
		var d := UiKit.lbl(GameData.tr_key(it[2]), 10.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
		d.add_theme_constant_override("line_spacing", 0)
		v.add_child(d)
		h.add_child(v)
		var state_l := UiKit.lbl(GameData.tr_key("yes") if on else GameData.tr_key("no"), 12, UiKit.AMBER_BRIGHT if on else UiKit.MUTED, "semi", HORIZONTAL_ALIGNMENT_CENTER)
		state_l.custom_minimum_size.x = 42
		h.add_child(state_l)
		var sw := UiKit.ToggleSwitch.new(on)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var key2: String = key
		sw.toggled.connect(func(v_on: bool): _set_setting(key2, v_on))
		h.add_child(sw)
		lv.add_child(rowp)

	# ---------------- right: help card
	var rp := UiKit.panel("ui_panel_soft")
	rp.position = Vector2(598, 58); rp.size = Vector2(346, 320)
	add_child(rp)
	var rv := UiKit.vbox(5)
	rp.add_child(rv)
	var ct := UiKit.hbox(6)
	ct.add_child(UiKit.icon("info", 18))
	ct.add_child(UiKit.lbl(GameData.tr_key("about_controls_title"), 16, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	rv.add_child(ct)
	var controls := UiKit.lbl(GameData.tr_key("about_controls"), 12, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	controls.add_theme_constant_override("line_spacing", 2)
	rv.add_child(controls)
	rv.add_child(UiKit.divider())
	var tt := UiKit.hbox(6)
	tt.add_child(UiKit.icon("tune", 18))
	tt.add_child(UiKit.lbl(GameData.tr_key("about_tips_title"), 15.5, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	rv.add_child(tt)
	var tips := UiKit.lbl(GameData.tr_key("about_tips"), 11.5, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	tips.add_theme_constant_override("line_spacing", 2)
	rv.add_child(tips)

	# ---------------- right: danger card
	var dp := UiKit.panel("ui_card_danger")
	dp.position = Vector2(598, 386); dp.size = Vector2(346, 140)
	add_child(dp)
	var dv := UiKit.vbox(8)
	dp.add_child(dv)
	dv.add_child(UiKit.lbl(GameData.tr_key("settings_reset_desc"), 11.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	dv.add_child(UiKit.spacer(0, 0, false, true))
	var resetb := UiKit.btn(GameData.tr_key("settings_reset"), "danger", "close", Vector2(0, 40), 14.5)
	resetb.pressed.connect(_ask_reset)
	dv.add_child(resetb)


func _set_setting(key: String, on: bool) -> void:
	app.profile.set_setting(key, on)
	app.audio.apply_settings(app.profile.settings())
	app.save_game()
	app.toast(GameData.tr_key("settings_saved"))
	_refresh()


func _toggle(key: String) -> void:
	_set_setting(key, not app.profile.setting(key))


func _ask_reset() -> void:
	app.show_modal(GameData.tr_key("settings_reset"), GameData.tr_key("settings_reset_confirm"), [
		{"text": GameData.tr_key("btn_cancel"), "style": "normal"},
		{"text": GameData.tr_key("btn_confirm"), "style": "danger", "action": Callable(self, "_do_reset")}
	])


func _do_reset() -> void:
	SaveSystem.clear_all(app._save_dir)
	app.profile = GameProfile.new(GameProfile.new_profile())
	app.profile.set_flag("tutorial_seen", true)
	app.save_game()
	app.audio.apply_settings(app.profile.settings())
	app.audio.play_music("garage")
	app.toast(GameData.tr_key("settings_reset_done"))
	_refresh()
