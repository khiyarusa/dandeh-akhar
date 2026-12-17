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
	lp.position = Vector2(16, 64); lp.size = Vector2(566, 468)
	add_child(lp)
	var lv := UiKit.vbox(6)
	lp.add_child(lv)
	lv.add_child(UiKit.title(GameData.tr_key("settings_title"), 23, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(UiKit.lbl(GameData.tr_key("settings_hint"), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(UiKit.divider())
	var items := [
		["auto_shift", "settings_auto_shift", "settings_auto_shift_desc", "auto"],
		["auto_launch", "settings_auto_launch", "settings_auto_launch_desc", "flag"],
		["left_hand", "settings_left_hand", "settings_left_hand_desc", "lefty"],
		["sound", "settings_sound", "settings_sound_desc", "sound"],
		["music", "settings_music", "settings_music_desc", "music"],
		["reduce_motion", "settings_reduce_motion", "settings_reduce_motion_desc", "speed"],
	]
	for it in items:
		var key := str(it[0])
		var on: bool = app.profile.setting(key)
		var rowp := PanelContainer.new()
		rowp.add_theme_stylebox_override("panel", UiKit.tight_card())
		rowp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := UiKit.hbox(8)
		rowp.add_child(h)
		h.add_child(UiKit.icon(str(it[3]), 28))
		var v := UiKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UiKit.lbl(GameData.tr_key(it[1]), 15, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
		var d := UiKit.lbl(GameData.tr_key(it[2]), 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
		d.custom_minimum_size = Vector2(360, 0)
		v.add_child(d)
		h.add_child(v)
		var b := UiKit.btn(GameData.tr_key("yes") if on else GameData.tr_key("no"), "accent" if on else "normal", "", Vector2(84, 36), 14)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var key2: String = key
		b.pressed.connect(func(): _toggle(key2))
		h.add_child(b)
		lv.add_child(rowp)

	# ---------------- right: help + reset
	var rp := UiKit.panel("ui_panel_soft")
	rp.position = Vector2(596, 64); rp.size = Vector2(348, 468)
	add_child(rp)
	var rv := UiKit.vbox(8)
	rp.add_child(rv)
	rv.add_child(UiKit.title(GameData.tr_key("about_controls_title"), 20, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
	rv.add_child(UiKit.lbl(GameData.tr_key("about_controls"), 13, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	rv.add_child(UiKit.divider())
	rv.add_child(UiKit.title(GameData.tr_key("about_tips_title"), 18, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
	rv.add_child(UiKit.lbl(GameData.tr_key("about_tips"), 13, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	rv.add_child(UiKit.spacer(0, 0, false, true))
	rv.add_child(UiKit.divider())
	rv.add_child(UiKit.lbl(GameData.tr_key("settings_reset_desc"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	var resetb := UiKit.btn(GameData.tr_key("settings_reset"), "danger", "close", Vector2(0, 44), 16)
	resetb.pressed.connect(_ask_reset)
	rv.add_child(resetb)


func _toggle(key: String) -> void:
	app.profile.set_setting(key, not app.profile.setting(key))
	app.audio.apply_settings(app.profile.settings())
	app.save_game()
	app.toast(GameData.tr_key("settings_saved"))
	_refresh()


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
