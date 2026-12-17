extends Control
## Main menu: hero car on the workshop stage + navigation column.

var app
var params: Dictionary = {}
var _car: CarView
var _glow: TextureRect


func _ready() -> void:
	_build()


func _build() -> void:
	# readability gradient on the right
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.033, 0.05, 0.58)
	shade.position = Vector2(588, 56); shade.size = Vector2(372, 484)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var shade2 := ColorRect.new()
	shade2.color = Color(0.025, 0.033, 0.05, 0.25)
	shade2.position = Vector2(0, 460); shade2.size = Vector2(588, 80)
	shade2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade2)

	# active car hero
	var cid: String = app.profile.selected_car()
	var inst: Array = app.profile.installed(cid)
	var cond: Dictionary = app.profile.condition(cid)
	_glow = TextureRect.new()
	_glow.texture = UiKit.tex("ui/ui_glow.png")
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.position = Vector2(52, 258); _glow.size = Vector2(440, 240)
	_glow.modulate = Color(1, 0.85, 0.62, 0.32)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	_car = CarView.new()
	_car.position = Vector2(24, 262)
	_car.bob_amp = 1.2
	_car.bob_speed = 1.5
	_car.apply_look(CarView.look_from_profile(cid, inst, app.profile.paint(cid), cond))
	add_child(_car)

	# title block
	var title := UiKit.title(GameData.tr_key("app_name"), 60, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	title.position = Vector2(600, 68); title.size = Vector2(344, 70)
	title.add_theme_constant_override("shadow_offset_y", 3)
	add_child(title)
	var sub := UiKit.lbl(GameData.tr_key("subtitle"), 17, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	sub.position = Vector2(600, 136); sub.size = Vector2(344, 26)
	add_child(sub)
	var tag := UiKit.lbl(GameData.tr_key("tagline"), 15, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	tag.position = Vector2(600, 160); tag.size = Vector2(344, 24)
	add_child(tag)

	# navigation buttons
	var items := [
		["menu_race", "race", "accent", "race"],
		["menu_garage", "garage", "normal", "car"],
		["menu_shop", "shop", "normal", "shop"],
		["menu_tuning", "tuning", "normal", "tune"],
		["menu_events", "events", "normal", "event"],
		["menu_test", "race", "normal", "flag"],
		["menu_settings", "settings", "normal", "settings"],
		["menu_about", "about", "normal", "info"],
	]
	var y := 190.0
	for it in items:
		var label := GameData.tr_key(it[0])
		var style := str(it[2])
		var b := UiKit.btn(label, style, str(it[3]), Vector2(344, 40), 17)
		b.position = Vector2(600, y); b.size = Vector2(344, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var target := str(it[1])
		if target == "race":
			if it[0] == "menu_test":
				b.pressed.connect(func(): app.start_race({"test": true}))
			else:
				b.pressed.connect(func(): app.show_screen("events", {}, true))
		else:
			b.pressed.connect(func(): app.show_screen(target, {}, true))
		add_child(b)
		y += 43.0

	# active car info card (top-left)
	var card := UiKit.panel("ui_panel_soft")
	card.position = Vector2(18, 70)
	card.custom_minimum_size = Vector2(318, 0)
	add_child(card)
	var v := UiKit.vbox(5)
	card.add_child(v)
	var head := UiKit.hbox(6)
	head.add_child(UiKit.lbl(GameData.tr_key("select_car"), 13, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(UiKit.icon("car", 22))
	v.add_child(head)
	v.add_child(UiKit.title(GameData.car_name(cid), 22, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	var health := 0.0
	for s in ["engine", "gearbox", "tires", "body"]:
		health += 100.0 - float(cond.get(s, 0.0))
	health /= 4.0
	var row := UiKit.hbox(8)
	row.add_child(UiKit.lbl(GameData.tr_key("garage_health") + " " + GameData.percent(health / 100.0), 14, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	var bar := PixelBar.new()
	bar.custom_minimum_size = Vector2(110, 12)
	bar.value = health / 100.0
	bar.fill_color = UiKit.GREEN if health > 65.0 else (UiKit.AMBER if health > 40.0 else UiKit.RED)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	v.add_child(row)
	card.reset_size()
	card.position = Vector2(18, 70)

	# bottom hint on the left
	var hint := UiKit.lbl(GameData.tr_key("menu_footer_hint"), 14, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	hint.position = Vector2(20, 496); hint.size = Vector2(560, 24)
	add_child(hint)


func _process(_delta: float) -> void:
	if _glow != null and not bool(app.profile.setting("reduce_motion")):
		_glow.modulate.a = 0.28 + 0.06 * sin(Time.get_ticks_msec() * 0.0016)
