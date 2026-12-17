extends Control
## About, controls, tuning tips and credits. The creator credit lives here.

var app
var params: Dictionary = {}


func _ready() -> void:
	_build()


func _build() -> void:
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 58); lp.size = Vector2(570, 468)
	add_child(lp)
	var lv := UiKit.vbox(6)
	lp.add_child(lv)
	var head := UiKit.hbox(8)
	head.add_child(UiKit.title(GameData.tr_key("about_title"), 21, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(UiKit.spacer(0, 0, true, false))
	head.add_child(UiKit.icon("info", 20))
	lv.add_child(head)
	var body := UiKit.lbl(GameData.tr_key("about_body"), 13.5, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	body.add_theme_constant_override("line_spacing", 3)
	lv.add_child(body)
	lv.add_child(UiKit.divider())
	var c1 := UiKit.hbox(7)
	var t1 := UiKit.tile("speed", 18, 30, "ui_icon_tile_amber")
	c1.add_child(t1)
	c1.add_child(UiKit.lbl(GameData.tr_key("about_controls_title"), 16.5, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(c1)
	var controls := UiKit.lbl(GameData.tr_key("about_controls"), 13.5, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	controls.add_theme_constant_override("line_spacing", 3)
	lv.add_child(controls)
	lv.add_child(UiKit.divider())
	var c2 := UiKit.hbox(7)
	var t2 := UiKit.tile("tune", 18, 30, "ui_icon_tile_amber")
	c2.add_child(t2)
	c2.add_child(UiKit.lbl(GameData.tr_key("about_tips_title"), 16.5, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(c2)
	var tips := UiKit.lbl(GameData.tr_key("about_tips"), 13, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	tips.add_theme_constant_override("line_spacing", 4)
	lv.add_child(tips)

	# ---------------- right: app + credits
	var rp := UiKit.panel("ui_panel_soft")
	rp.position = Vector2(598, 58); rp.size = Vector2(346, 468)
	add_child(rp)
	var rv := UiKit.vbox(8)
	rp.add_child(rv)
	var top := UiKit.hbox(10)
	var icon := TextureRect.new()
	icon.texture = UiKit.tex("icons/candidate_2_512.png")
	icon.custom_minimum_size = Vector2(78, 78)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(icon)
	var tv := UiKit.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UiKit.title(GameData.tr_key("app_name"), 25, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT))
	var sub := UiKit.lbl(GameData.tr_key("subtitle"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	tv.add_child(sub)
	tv.add_child(UiKit.lbl(GameData.tr_key("about_version", ["۰٫۱٫۰"]), 11.5, UiKit.MUTED, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	top.add_child(tv)
	rv.add_child(top)
	rv.add_child(UiKit.divider())
	rv.add_child(UiKit.section_label(GameData.tr_key("about_credits_title")))
	var credits := UiKit.lbl(GameData.tr_key("about_credits"), 12.5, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	credits.add_theme_constant_override("line_spacing", 3)
	rv.add_child(credits)
	rv.add_child(UiKit.spacer(0, 0, false, true))

	# offline note
	var note := UiKit.panel("ui_card_soft")
	rv.add_child(note)
	var nh := UiKit.hbox(8)
	note.add_child(nh)
	var ntile := UiKit.tile("check", 18, 30, "ui_icon_tile_green")
	ntile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nh.add_child(ntile)
	var nl := UiKit.lbl(GameData.tr_key("about_offline_note"), 11.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	nl.add_theme_constant_override("line_spacing", 1)
	nh.add_child(nl)

	# discreet creator credit pill at the bottom
	var credit_box := UiKit.chip(GameData.tr_key("credit_line"), "ui_chip_amber", 13, UiKit.AMBER_BRIGHT)
	credit_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credit_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var crow := UiKit.hbox(0)
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_child(credit_box)
	rv.add_child(crow)
