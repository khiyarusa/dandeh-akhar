extends Control
## Main menu: hero car on the workshop stage + navigation column.

class FadeRect extends Control:
	var top_col := Color(0.02, 0.028, 0.045, 0.0)
	var bot_col := Color(0.02, 0.028, 0.045, 0.6)
	func _draw() -> void:
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(0, size.y)]),
			PackedColorArray([top_col, top_col, bot_col, bot_col])
		)

var app
var params: Dictionary = {}
var _car: CarView
var _glow: TextureRect


func _ready() -> void:
	_build()


func _draw() -> void:
	# readability gradient on the right, light floor shade on the left
	draw_polygon(
		PackedVector2Array([Vector2(556, 0), Vector2(960, 0), Vector2(960, 540), Vector2(556, 540)]),
		PackedColorArray([Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.93), Color(0.02, 0.03, 0.05, 0.96), Color(0.02, 0.03, 0.05, 0.0)])
	)
	draw_polygon(
		PackedVector2Array([Vector2(0, 430), Vector2(580, 430), Vector2(580, 540), Vector2(0, 540)]),
		PackedColorArray([Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.72), Color(0.02, 0.03, 0.05, 0.72)])
	)


func _build() -> void:
	var cid: String = app.profile.selected_car()
	var inst: Array = app.profile.installed(cid)
	var cond: Dictionary = app.profile.condition(cid)
	var summary: Dictionary = app.profile.summary(cid)

	# floor shadow + warm halo + hero car
	var shadow := TextureRect.new()
	shadow.texture = UiKit.tex("ui/ui_glow.png")
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.stretch_mode = TextureRect.STRETCH_SCALE
	shadow.position = Vector2(64, 420); shadow.size = Vector2(420, 56)
	shadow.modulate = Color(0.0, 0.0, 0.0, 0.62)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow)
	_glow = TextureRect.new()
	_glow.texture = UiKit.tex("ui/ui_glow.png")
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.position = Vector2(30, 250); _glow.size = Vector2(490, 230)
	_glow.modulate = Color(1, 0.82, 0.56, 0.26)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	# glossy floor reflection (mirror clone below the ground line, faded out)
	var look := CarView.look_from_profile(cid, inst, app.profile.paint(cid), cond)
	var refl := CarView.new()
	refl.position = Vector2(28, 246 + 182 * 2)
	refl.scale = Vector2(1, -1)
	refl.bob_amp = 0.0
	refl.wheel_blur = false
	refl.modulate = Color(1, 1, 1, 0.16)
	refl.apply_look(look)
	add_child(refl)
	# fade the reflection out towards the bottom of the stage
	var lower_shade := FadeRect.new()
	lower_shade.position = Vector2(0, 424); lower_shade.size = Vector2(590, 116)
	lower_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lower_shade)

	# spotlight cone from above
	var cone := Polygon2D.new()
	cone.polygon = PackedVector2Array([Vector2(150, 0), Vector2(420, 0), Vector2(560, 470), Vector2(10, 470)])
	var cols := PackedColorArray([Color(1.0, 0.86, 0.62, 0.07), Color(1.0, 0.86, 0.62, 0.07), Color(1.0, 0.86, 0.62, 0.0), Color(1.0, 0.86, 0.62, 0.0)])
	cone.vertex_colors = cols
	add_child(cone)

	_car = CarView.new()
	_car.position = Vector2(28, 246)
	_car.bob_amp = 1.2
	_car.bob_speed = 1.5
	_car.lights_on = true
	_car.idle_puffs = true
	_car.apply_look(look)
	add_child(_car)

	# ---------------- active car card (top-left)
	var card := UiKit.panel("ui_panel_soft")
	card.position = Vector2(16, 64)
	card.custom_minimum_size = Vector2(322, 0)
	card.size = Vector2(322, 0)
	add_child(card)
	var v := UiKit.vbox(6)
	card.add_child(v)
	var head := UiKit.hbox(6)
	head.add_child(UiKit.lbl(GameData.tr_key("select_car"), 11.5, UiKit.DIM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(UiKit.spacer(0, 0, true, false))
	head.add_child(UiKit.icon("car", 18))
	v.add_child(head)
	v.add_child(UiKit.title(GameData.car_name(cid), 23, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))

	var health := 0.0
	for s in ["engine", "gearbox", "tires", "body"]:
		health += 100.0 - float(cond.get(s, 0.0))
	health /= 4.0
	var hcol := UiKit.GREEN if health > 65.0 else (UiKit.AMBER if health > 40.0 else UiKit.RED)
	var row := UiKit.hbox(8)
	row.add_child(UiKit.icon("wrench", 16))
	row.add_child(UiKit.lbl(GameData.tr_key("garage_health") + " " + GameData.percent(health / 100.0), 12.5, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT))
	var bar := PixelBar.new()
	bar.custom_minimum_size = Vector2(110, 9)
	bar.segments = 16
	bar.value = health / 100.0
	bar.fill_color = hcol
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	v.add_child(row)

	var stats := UiKit.hbox(6)
	var b1 := UiKit.stat_box(GameData.tr_key("stat_power"), GameData.num(summary["peak_power_hp"], 0) + " " + GameData.tr_key("unit_hp"), UiKit.CREAM, 14, 10.5)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b2 := UiKit.stat_box(GameData.tr_key("stat_zero_hundred"), GameData.num(summary["zero_hundred_s"], 2) + " " + GameData.tr_key("unit_sec"), UiKit.AMBER_BRIGHT, 14, 10.5)
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(b1)
	stats.add_child(b2)
	v.add_child(stats)
	card.reset_size()
	card.position = Vector2(16, 64)

	# ---------------- brand block (right column)
	var rx := 598.0
	var rw := 348.0
	var title := UiKit.title(GameData.tr_key("app_name"), 44, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	title.position = Vector2(rx, 60); title.size = Vector2(rw, 58)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	title.add_theme_constant_override("shadow_offset_y", 3)
	add_child(title)
	var sub := UiKit.lbl(GameData.tr_key("subtitle"), 14.5, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	sub.position = Vector2(rx, 118); sub.size = Vector2(rw, 24)
	add_child(sub)
	var rule := ColorRect.new()
	rule.color = UiKit.AMBER
	rule.position = Vector2(rx + rw - 56, 148); rule.size = Vector2(56, 3)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
	var rule2 := ColorRect.new()
	rule2.color = Color(1, 1, 1, 0.08)
	rule2.position = Vector2(rx, 149); rule2.size = Vector2(rw - 64, 1)
	rule2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule2)

	# primary CTA
	var race := UiKit.btn(GameData.tr_key("menu_race"), "accent", "race", Vector2(rw, 54), 21)
	race.position = Vector2(rx, 164); race.size = Vector2(rw, 54)
	race.add_theme_constant_override("icon_max_width", 28)
	race.pressed.connect(func(): app.show_screen("events", {}, true))
	add_child(race)

	# navigation rows
	var rows := [
		["menu_garage", "garage", "car"],
		["menu_shop", "shop", "shop"],
		["menu_tuning", "tuning", "tune"],
		["menu_events", "events", "event"],
	]
	var y := 230.0
	for it in rows:
		add_child(_nav_row(rx, y, rw, 44, GameData.tr_key(it[0]), str(it[2]), str(it[1])))
		y += 52.0

	# utility row: test lane / settings / about
	var uy := 444.0
	var uw := (rw - 14.0) / 3.0
	var utility := [
		["menu_test", "flag"],
		["menu_settings", "settings"],
		["menu_about", "info"],
	]
	var ux := rx
	for j in range(utility.size() - 1, -1, -1):
		var it2: Array = utility[j]
		var ub := UiKit.btn(GameData.tr_key(it2[0]), "pill", str(it2[1]), Vector2(uw, 40), 13)
		ub.position = Vector2(ux, uy); ub.size = Vector2(uw, 40)
		ub.add_theme_constant_override("icon_max_width", 17)
		ub.add_theme_color_override("font_color", UiKit.DIM)
		ub.add_theme_color_override("icon_normal_color", UiKit.DIM)
		ub.add_theme_color_override("font_hover_color", UiKit.WHITE)
		var key := str(it2[0])
		if key == "menu_test":
			ub.pressed.connect(func(): app.start_race({"test": true}))
		elif key == "menu_settings":
			ub.pressed.connect(func(): app.show_screen("settings", {}, true))
		else:
			ub.pressed.connect(func(): app.show_screen("about", {}, true))
		add_child(ub)
		ux += uw + 7.0

	# footer hint (right column, under buttons)
	var hint := UiKit.lbl(GameData.tr_key("menu_footer_hint"), 12.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	hint.position = Vector2(rx, 496); hint.size = Vector2(rw, 34)
	add_child(hint)


func _nav_row(x: float, y: float, w: float, h: float, label: String, icon_name: String, target: String) -> Button:
	var b := Button.new()
	b.position = Vector2(x, y); b.size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UiKit.apply_button_style(b, "select")
	b.pressed.connect(func(): app.show_screen(target, {}, true))
	if UiKit.on_click.is_valid():
		b.pressed.connect(UiKit.on_click)
	var tile := UiKit.tile(icon_name, 22, 34)
	tile.position = Vector2(w - 34 - 8, (h - 34) * 0.5)
	tile.size = Vector2(34, 34)
	b.add_child(tile)
	var l := UiKit.lbl(label, 15.5, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	l.position = Vector2(36, 0); l.size = Vector2(w - 84, h)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	var chev := UiKit.icon("back", 15)
	chev.position = Vector2(16, (h - 15) * 0.5)
	chev.size = Vector2(15, 15)
	chev.modulate = Color(1, 1, 1, 0.34)
	b.add_child(chev)
	return b


func _process(_delta: float) -> void:
	if _glow != null and not bool(app.profile.setting("reduce_motion")):
		_glow.modulate.a = 0.24 + 0.05 * sin(Time.get_ticks_msec() * 0.0016)
