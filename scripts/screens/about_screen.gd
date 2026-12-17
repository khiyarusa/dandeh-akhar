extends Control
## About, controls, tuning tips and credits. The creator credit lives here.

var app
var params: Dictionary = {}


func _ready() -> void:
	_build()


func _build() -> void:
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 64); lp.size = Vector2(566, 468)
	add_child(lp)
	var lv := UiKit.vbox(8)
	lp.add_child(lv)
	lv.add_child(UiKit.title(GameData.tr_key("about_title"), 24, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(UiKit.lbl(GameData.tr_key("about_body"), 14, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	lv.add_child(UiKit.divider())
	lv.add_child(UiKit.title(GameData.tr_key("about_controls_title"), 18, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(UiKit.lbl(GameData.tr_key("about_controls"), 14, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	lv.add_child(UiKit.divider())
	lv.add_child(UiKit.title(GameData.tr_key("about_tips_title"), 18, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(UiKit.lbl(GameData.tr_key("about_tips"), 14, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))

	var rp := UiKit.panel("ui_panel_soft")
	rp.position = Vector2(596, 64); rp.size = Vector2(348, 468)
	add_child(rp)
	var rv := UiKit.vbox(8)
	rp.add_child(rv)
	var top := UiKit.hbox(10)
	var icon := TextureRect.new()
	icon.texture = UiKit.tex("icons/candidate_2_512.png")
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(icon)
	var tv := UiKit.vbox(2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UiKit.title(GameData.tr_key("app_name"), 26, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
	tv.add_child(UiKit.lbl(GameData.tr_key("subtitle"), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	tv.add_child(UiKit.lbl(GameData.tr_key("about_version", ["۰٫۱٫۰"]), 12, UiKit.MUTED, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	top.add_child(tv)
	rv.add_child(top)
	rv.add_child(UiKit.divider())
	rv.add_child(UiKit.title(GameData.tr_key("about_credits_title"), 18, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
	rv.add_child(UiKit.lbl(GameData.tr_key("about_credits"), 13, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	rv.add_child(UiKit.spacer(0, 0, false, true))
	rv.add_child(UiKit.lbl(GameData.tr_key("about_offline_note"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))

	# discreet creator credit in the footer
	var credit := UiKit.lbl(GameData.tr_key("credit_line"), 13, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_CENTER)
	credit.position = Vector2(300, 506); credit.size = Vector2(360, 22)
	add_child(credit)
