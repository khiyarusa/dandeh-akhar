class_name UiKit
extends RefCounted
## Central colours, fonts, theme, flat style boxes and small UI builders.
## UI chrome is drawn with anti-aliased StyleBoxFlat primitives so it stays
## crisp at every resolution; generated pixel art is reserved for the cars,
## scenery, part and UI icons.

const CREAM := Color("#f4efe3")
const WHITE := Color("#ffffff")
const DIM := Color("#a6b0c2")
const MUTED := Color("#76829a")
const AMBER := Color("#ffb347")
const AMBER_BRIGHT := Color("#ffd58c")
const ORANGE := Color("#ff7a2f")
const TEAL := Color("#4fd1c5")
const RED := Color("#ff5d52")
const GREEN := Color("#6bdc7a")
const GOLD := Color("#f2c14e")
const BLUE := Color("#6fb8ff")
const BG := Color("#070a10")
const PANEL := Color("#131a29")
const PANEL_DARK := Color("#0b111c")
const ELEVATED := Color("#1c2638")
const LINE := Color("#253248")
const LINE_STRONG := Color("#3a4c69")
const DARK := Color("#0c1017")
const INK := Color("#221305")

const PAGE_W := 960.0
const PAGE_H := 540.0
const HEADER_H := 50.0

static var fonts: Dictionary = {}
static var theme: Theme
static var _sb: Dictionary = {}
static var _tex: Dictionary = {}
static var on_click: Callable


class ToggleSwitch extends Control:
	signal toggled(on: bool)
	var on := false:
		set(v):
			if on != v:
				on = v
				queue_redraw()

	func _init(p_on: bool = false) -> void:
		on = p_on
		custom_minimum_size = Vector2(50, 28)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL

	func _gui_input(event: InputEvent) -> void:
		var fire := false
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			fire = true
			accept_event()
		elif event is InputEventKey and event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
			fire = true
			accept_event()
		if fire:
			on = not on
			toggled.emit(on)

	func _draw() -> void:
		var w := size.x if size.x > 1.0 else 50.0
		var h := size.y if size.y > 1.0 else 28.0
		var track := StyleBoxFlat.new()
		track.anti_aliasing = true
		track.bg_color = Color("#f0a03c") if on else Color("#17202f")
		track.border_color = Color("#ffd58c") if on else Color("#3a4c69")
		track.set_border_width_all(1)
		track.set_corner_radius_all(int(h * 0.5))
		draw_style_box(track, Rect2(0, 0, w, h))
		var r := h * 0.5 - 4.5
		var cx := w - h * 0.5 if on else h * 0.5
		draw_circle(Vector2(cx, h * 0.5 + 1.2), r + 0.8, Color(0, 0, 0, 0.4))
		draw_circle(Vector2(cx, h * 0.5), r, Color("#fff8ea") if on else Color("#aab6c8"))
		if has_focus():
			draw_arc(Vector2(w * 0.5, h * 0.5), int(h * 0.5) + 2.0, 0.0, TAU, 28, Color(1.0, 0.72, 0.3, 0.75), 1.5, true)


static func init() -> void:
	if theme != null:
		return
	fonts = {
		"regular": load("res://assets/fonts/Vazirmatn-Regular.ttf"),
		"medium": load("res://assets/fonts/Vazirmatn-Medium.ttf"),
		"semi": load("res://assets/fonts/Vazirmatn-SemiBold.ttf"),
		"bold": load("res://assets/fonts/Vazirmatn-Bold.ttf"),
	}
	theme = Theme.new()
	theme.default_font = fonts.regular
	theme.default_font_size = 15
	# ---- labels
	theme.set_font("font", "Label", fonts.regular)
	theme.set_font_size("font_size", "Label", 15)
	theme.set_color("font_color", "Label", CREAM)
	# ---- buttons
	theme.set_font("font", "Button", fonts.semi)
	theme.set_font_size("font_size", "Button", 15)
	theme.set_stylebox("normal", "Button", sbox("ui_button"))
	theme.set_stylebox("hover", "Button", sbox("ui_button_hover"))
	theme.set_stylebox("pressed", "Button", sbox("ui_button_pressed"))
	theme.set_stylebox("disabled", "Button", sbox("ui_button_disabled"))
	theme.set_stylebox("focus", "Button", focus_ring())
	theme.set_constant("h_separation", "Button", 8)
	theme.set_constant("outline_size", "Button", 0)
	# ---- panels
	theme.set_stylebox("panel", "PanelContainer", sbox("ui_panel"))
	theme.set_stylebox("panel", "Panel", sbox("ui_panel_soft"))
	# ---- sliders (plain HSlider fallback; the game uses SliderBar)
	var hs_track := StyleBoxFlat.new()
	hs_track.bg_color = Color("#0b111c"); hs_track.border_color = Color("#2b3a54")
	hs_track.set_border_width_all(1); hs_track.set_corner_radius_all(5)
	hs_track.content_margin_top = 5; hs_track.content_margin_bottom = 5
	var hs_fill := StyleBoxFlat.new()
	hs_fill.bg_color = AMBER; hs_fill.set_corner_radius_all(5)
	hs_fill.content_margin_top = 5; hs_fill.content_margin_bottom = 5
	theme.set_stylebox("slider", "HSlider", hs_track)
	theme.set_stylebox("grabber_area", "HSlider", hs_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", hs_fill)
	# ---- scroll bars
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color("#0b111c"); sc.set_corner_radius_all(4)
	sc.content_margin_left = 4; sc.content_margin_right = 4
	theme.set_stylebox("scroll", "VScrollBar", sc)
	var scg := StyleBoxFlat.new(); scg.bg_color = Color("#3a4c69"); scg.set_corner_radius_all(4)
	theme.set_stylebox("grabber", "VScrollBar", scg)
	var scg2 := StyleBoxFlat.new(); scg2.bg_color = Color("#55698c"); scg2.set_corner_radius_all(4)
	theme.set_stylebox("grabber_highlight", "VScrollBar", scg2)
	theme.set_stylebox("grabber_pressed", "VScrollBar", scg2)
	# ---- tooltips
	theme.set_stylebox("panel", "TooltipPanel", sbox("ui_tooltip"))
	theme.set_color("font_color", "TooltipLabel", CREAM)
	theme.set_font_size("font_size", "TooltipLabel", 13)


static func _flat(bg: Color, border: Color, radius: int, pad_h: int, pad_v: int, bw: int = 1, shadow: int = 0, shadow_col: Color = Color(0, 0, 0, 0.35)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.anti_aliasing = true
	s.bg_color = bg
	s.border_color = border
	if border.a > 0.0:
		s.set_border_width_all(bw)
	else:
		s.set_border_width_all(0)
	s.set_corner_radius_all(radius)
	s.corner_detail = 6
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	if shadow > 0:
		s.shadow_color = shadow_col
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, 3)
	return s


static func focus_ring(color: Color = AMBER) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.anti_aliasing = true
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = Color(color.r, color.g, color.b, 0.9)
	s.set_border_width_all(2)
	s.set_corner_radius_all(11)
	s.expand_margin_left = 2.0
	s.expand_margin_right = 2.0
	s.expand_margin_top = 2.0
	s.expand_margin_bottom = 2.0
	return s


static func _make_sbox(key: String) -> StyleBox:
	match key:
		# ---------------- panels
		"ui_panel":
			return _flat(Color(0.072, 0.098, 0.155, 0.96), Color("#2a3850"), 12, 14, 13, 1, 10)
		"ui_panel_soft":
			return _flat(Color(0.058, 0.08, 0.13, 0.9), Color("#223049"), 12, 12, 10, 1, 0)
		"ui_panel_light":
			return _flat(Color(0.09, 0.122, 0.19, 0.985), Color("#3d506f"), 14, 16, 14, 1, 16, Color(0, 0, 0, 0.5))
		"ui_tooltip":
			return _flat(Color(0.09, 0.122, 0.19, 0.98), Color("#3d506f"), 8, 8, 5, 1, 6)
		"ui_card":
			return _flat(Color(0.082, 0.115, 0.178, 0.95), Color("#27364f"), 10, 10, 8, 1, 3)
		"ui_card_hover":
			return _flat(Color(0.098, 0.14, 0.22, 0.98), Color("#465c80"), 10, 10, 8, 1, 5)
		"ui_card_selected":
			return _flat(Color(0.118, 0.148, 0.205, 0.98), AMBER, 10, 10, 8, 1, 8, Color(1.0, 0.62, 0.22, 0.22))
		"ui_card_soft":
			return _flat(Color(0.048, 0.068, 0.11, 0.88), Color("#1f2c42"), 9, 10, 8, 1, 0)
		"ui_card_danger":
			return _flat(Color(0.085, 0.062, 0.072, 0.92), Color("#5c2d35"), 12, 14, 12, 1, 0)
		"ui_stage":
			return _flat(Color(0.04, 0.055, 0.09, 0.72), Color("#2b3b56"), 14, 0, 0, 1, 10)
		"ui_stat_tile":
			return _flat(Color(0.048, 0.068, 0.112, 0.82), Color(0.15, 0.2, 0.29, 0.9), 8, 9, 5, 1, 0)
		"ui_icon_tile":
			return _flat(Color(0.085, 0.115, 0.175, 0.96), Color("#2f3f5a"), 10, 5, 5, 1, 0)
		"ui_icon_tile_amber":
			return _flat(Color(0.24, 0.17, 0.085, 0.96), Color(0.66, 0.45, 0.19, 0.85), 10, 5, 5, 1, 0)
		"ui_icon_tile_green":
			return _flat(Color(0.07, 0.18, 0.11, 0.96), Color(0.3, 0.62, 0.36, 0.8), 10, 5, 5, 1, 0)
		"ui_icon_tile_red":
			return _flat(Color(0.22, 0.085, 0.085, 0.96), Color(0.66, 0.31, 0.3, 0.8), 10, 5, 5, 1, 0)
		"ui_icon_tile_teal":
			return _flat(Color(0.065, 0.16, 0.17, 0.96), Color(0.26, 0.58, 0.57, 0.8), 10, 5, 5, 1, 0)
		"ui_callout":
			return _flat(Color(0.105, 0.088, 0.055, 0.86), Color(0.5, 0.36, 0.16, 0.85), 8, 10, 8, 1, 0)
		"ui_banner_win":
			return _flat(Color(0.06, 0.13, 0.09, 0.96), Color(0.3, 0.62, 0.37, 0.85), 12, 12, 8, 1, 8)
		"ui_banner_lose":
			return _flat(Color(0.145, 0.07, 0.078, 0.96), Color(0.62, 0.3, 0.32, 0.85), 12, 12, 8, 1, 8)
		"ui_banner_test":
			return _flat(Color(0.055, 0.11, 0.135, 0.96), Color(0.26, 0.58, 0.57, 0.85), 12, 12, 8, 1, 8)
		"ui_header":
			var hdr := _flat(Color(0.028, 0.04, 0.066, 0.93), Color(0.17, 0.23, 0.33, 0.9), 0, 0, 0, 1, 0)
			hdr.border_width_top = 0; hdr.border_width_left = 0; hdr.border_width_right = 0; hdr.border_width_bottom = 1
			return hdr
		"ui_header_solid":
			var hd2 := _flat(Color("#0a0f19"), Color("#1d283a"), 0, 0, 0, 1, 0)
			hd2.border_width_top = 0; hd2.border_width_left = 0; hd2.border_width_right = 0; hd2.border_width_bottom = 1
			return hd2
		# ---------------- buttons
		"ui_button":
			return _flat(Color("#1a2436"), Color("#34455f"), 9, 16, 8)
		"ui_button_hover":
			return _flat(Color("#22304a"), Color("#f0a03c"), 9, 16, 8)
		"ui_button_pressed":
			return _flat(Color("#121a28"), Color("#d08830"), 9, 16, 8)
		"ui_button_disabled":
			return _flat(Color("#111823"), Color("#202b3c"), 9, 16, 8)
		"ui_button_accent":
			return _flat(Color("#f3a03c"), Color("#ffd28c"), 9, 16, 8, 1, 6, Color(1.0, 0.55, 0.15, 0.22))
		"ui_button_accent_hover":
			return _flat(Color("#ffb455"), Color("#fff0cf"), 9, 16, 8, 1, 8, Color(1.0, 0.55, 0.15, 0.3))
		"ui_button_accent_pressed":
			return _flat(Color("#cf7d22"), Color("#ffc06a"), 9, 16, 8)
		"ui_button_accent_disabled":
			return _flat(Color("#3a3022"), Color("#4b3d2a"), 9, 16, 8)
		"ui_button_ghost":
			return _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 9, 12, 6, 0, 0)
		"ui_button_ghost_hover":
			return _flat(Color("#1a2436"), Color("#34455f"), 9, 12, 6)
		"ui_button_ghost_pressed":
			return _flat(Color("#101722"), Color("#26354c"), 9, 12, 6)
		"ui_button_danger":
			return _flat(Color("#25171d"), Color("#63313a"), 9, 16, 8)
		"ui_button_danger_hover":
			return _flat(Color("#341c24"), Color("#ff6b60"), 9, 16, 8)
		"ui_button_danger_pressed":
			return _flat(Color("#1a1015"), Color("#c24a42"), 9, 16, 8)
		"ui_tab":
			return _flat(Color(0.06, 0.085, 0.135, 0.75), Color("#1f2c41"), 8, 10, 4)
		"ui_tab_hover":
			return _flat(Color(0.085, 0.118, 0.18, 0.92), Color("#3c4f6e"), 8, 10, 4)
		"ui_tab_active":
			return _flat(Color("#23304a"), AMBER, 8, 10, 4, 1, 6, Color(1.0, 0.62, 0.22, 0.16))
		"ui_select":
			return _flat(Color(0.065, 0.09, 0.142, 0.92), Color("#26354d"), 10, 10, 6)
		"ui_select_hover":
			return _flat(Color(0.09, 0.125, 0.19, 0.98), Color("#485f84"), 10, 10, 6)
		"ui_select_active":
			return _flat(Color(0.12, 0.15, 0.21, 0.98), AMBER, 10, 10, 6, 1, 6, Color(1.0, 0.62, 0.22, 0.16))
		"ui_pill":
			return _flat(Color(0.075, 0.1, 0.155, 0.85), Color("#2a3953"), 15, 12, 4)
		"ui_pill_hover":
			return _flat(Color(0.105, 0.14, 0.21, 0.95), Color("#f0a03c"), 15, 12, 4)
		"ui_pill_active":
			return _flat(Color(0.22, 0.165, 0.085, 0.95), AMBER, 15, 12, 4)
		"ui_pill_icon":
			return _flat(Color(0.06, 0.082, 0.13, 0.86), Color("#283752"), 15, 11, 4)
		# ---------------- chips (pills)
		"ui_chip":
			return _flat(Color(0.09, 0.12, 0.18, 0.92), Color("#3a4c69"), 12, 10, 3)
		"ui_chip_amber":
			return _flat(Color(0.30, 0.2, 0.075, 0.85), Color(0.78, 0.54, 0.22, 0.9), 12, 10, 3)
		"ui_chip_teal":
			return _flat(Color(0.06, 0.2, 0.2, 0.82), Color(0.3, 0.67, 0.65, 0.85), 12, 10, 3)
		"ui_chip_red":
			return _flat(Color(0.26, 0.085, 0.085, 0.86), Color(0.75, 0.35, 0.34, 0.88), 12, 10, 3)
		"ui_chip_green":
			return _flat(Color(0.075, 0.21, 0.12, 0.86), Color(0.33, 0.68, 0.39, 0.88), 12, 10, 3)
		"ui_bar_bg":
			return _flat(Color("#0b111c"), Color("#2a3850"), 4, 0, 0)
		"ui_bar_fill":
			return _flat(AMBER, Color(0, 0, 0, 0), 4, 0, 0, 0, 0)
	push_warning("UiKit: unknown style '%s'" % key)
	return _flat(Color("#131a29"), Color("#2a3850"), 8, 10, 8)


static func sbox(key: String) -> StyleBox:
	init()
	if _sb.has(key):
		return _sb[key]
	var s := _make_sbox(key)
	_sb[key] = s
	return s


static func tex(rel: String) -> Texture2D:
	if _tex.has(rel):
		return _tex[rel]
	var t: Texture2D = load("res://assets/generated/" + rel)
	_tex[rel] = t
	return t


static func clear_caches() -> void:
	_sb.clear()
	_tex.clear()


static func lbl(text: String, size: int = 15, color: Color = CREAM, font: String = "regular", align: int = HORIZONTAL_ALIGNMENT_RIGHT, wrap: bool = false, width: float = 0.0) -> Label:
	init()
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", fonts.get(font, fonts.regular))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.28))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.language = "fa"
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if width > 0.0:
		l.custom_minimum_size.x = width
	return l


static func title(text: String, size: int = 24, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	return lbl(text, size, color, "bold", align)


static func icon(name: String, pixels: int = 26) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex("ui/ic_" + name + ".png")
	t.custom_minimum_size = Vector2(pixels, pixels)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func part_icon(name: String, pixels: int = 64) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex("parts/part_" + name + ".png")
	t.custom_minimum_size = Vector2(pixels, pixels)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func tile(icon_name: String, icon_px: int = 22, tile_px: int = 36, style: String = "ui_icon_tile") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(style))
	var ic := icon(icon_name, icon_px)
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(ic)
	p.custom_minimum_size = Vector2(tile_px, tile_px)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func icon_tile(rel_tex: String, icon_px: int = 44, tile_px: int = 56, style: String = "ui_icon_tile") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(style))
	var t := TextureRect.new()
	t.texture = tex(rel_tex)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(icon_px, icon_px)
	p.add_child(t)
	p.custom_minimum_size = Vector2(tile_px, tile_px)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func btn(text: String, style: String = "normal", icon_name: String = "", min_size: Vector2 = Vector2(0, 42), font_size: int = 15) -> Button:
	init()
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.text_direction = Control.TEXT_DIRECTION_RTL
	b.language = "fa"
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.clip_text = true
	b.add_theme_font_size_override("font_size", font_size)
	apply_button_style(b, style)
	if icon_name != "":
		b.icon = tex("ui/ic_" + icon_name + ".png")
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", int(font_size * 1.45))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if on_click.is_valid():
		b.pressed.connect(on_click)
	return b


static func ghost_btn(text: String, icon_name: String = "", min_size: Vector2 = Vector2(0, 36), font_size: int = 14, style: String = "ghost") -> Button:
	var b := btn(text, style, icon_name, min_size, font_size)
	b.add_theme_color_override("font_color", DIM)
	if icon_name != "":
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return b


static func tight_card() -> StyleBox:
	init()
	if not _sb.has("ui_card_tight"):
		_sb["ui_card_tight"] = sbox("ui_card_soft")
	return _sb["ui_card_tight"]


static func apply_button_style(b: Button, style: String) -> void:
	init()
	var ring := focus_ring()
	match style:
		"accent":
			b.add_theme_stylebox_override("normal", sbox("ui_button_accent"))
			b.add_theme_stylebox_override("hover", sbox("ui_button_accent_hover"))
			b.add_theme_stylebox_override("pressed", sbox("ui_button_accent_pressed"))
			b.add_theme_stylebox_override("disabled", sbox("ui_button_accent_disabled"))
			b.add_theme_stylebox_override("focus", ring)
			b.add_theme_color_override("font_color", INK)
			b.add_theme_color_override("font_hover_color", Color("#140b02"))
			b.add_theme_color_override("font_focus_color", Color("#140b02"))
			b.add_theme_color_override("font_pressed_color", Color("#2a1604"))
			b.add_theme_color_override("font_disabled_color", Color("#9a8768"))
			b.add_theme_color_override("icon_normal_color", INK)
			b.add_theme_color_override("icon_hover_color", Color("#140b02"))
			b.add_theme_color_override("icon_pressed_color", Color("#2a1604"))
			b.add_theme_color_override("icon_disabled_color", Color("#9a8768"))
		"tab":
			b.add_theme_stylebox_override("normal", sbox("ui_tab"))
			b.add_theme_stylebox_override("hover", sbox("ui_tab_hover"))
			b.add_theme_stylebox_override("pressed", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("focus", ring)
			b.add_theme_stylebox_override("disabled", sbox("ui_button_disabled"))
			b.add_theme_color_override("font_color", DIM)
			b.add_theme_color_override("font_hover_color", WHITE)
			b.add_theme_color_override("font_focus_color", WHITE)
			b.add_theme_color_override("font_pressed_color", AMBER_BRIGHT)
			b.add_theme_color_override("font_disabled_color", Color("#566176"))
		"tab_active":
			b.add_theme_stylebox_override("normal", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("hover", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("pressed", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("focus", ring)
			b.add_theme_stylebox_override("disabled", sbox("ui_button_disabled"))
			b.add_theme_color_override("font_color", AMBER_BRIGHT)
			b.add_theme_color_override("font_hover_color", WHITE)
			b.add_theme_color_override("font_focus_color", WHITE)
			b.add_theme_color_override("font_pressed_color", WHITE)
			b.add_theme_color_override("font_disabled_color", Color("#566176"))
		"select":
			_apply_style_set(b, "ui_select", "ui_select_hover", "ui_select_active", "ui_button_disabled", CREAM, WHITE, AMBER_BRIGHT)
		"select_active":
			_apply_style_set(b, "ui_select_active", "ui_select_active", "ui_select_active", "ui_button_disabled", AMBER_BRIGHT, WHITE, WHITE)
		"pill":
			_apply_style_set(b, "ui_pill", "ui_pill_hover", "ui_pill_active", "ui_button_disabled", DIM, WHITE, AMBER_BRIGHT)
		"pill_active":
			_apply_style_set(b, "ui_pill_active", "ui_pill_active", "ui_pill_active", "ui_button_disabled", AMBER_BRIGHT, WHITE, WHITE)
		"ghost":
			b.add_theme_stylebox_override("normal", sbox("ui_button_ghost"))
			b.add_theme_stylebox_override("hover", sbox("ui_button_ghost_hover"))
			b.add_theme_stylebox_override("pressed", sbox("ui_button_ghost_pressed"))
			b.add_theme_stylebox_override("disabled", sbox("ui_button_ghost"))
			b.add_theme_stylebox_override("focus", ring)
			b.add_theme_color_override("font_color", DIM)
			b.add_theme_color_override("font_hover_color", WHITE)
			b.add_theme_color_override("font_focus_color", WHITE)
			b.add_theme_color_override("font_pressed_color", AMBER)
			b.add_theme_color_override("font_disabled_color", Color("#566176"))
		"danger":
			_apply_style_set(b, "ui_button_danger", "ui_button_danger_hover", "ui_button_danger_pressed", "ui_button_disabled", Color("#ff8f86"), Color("#ffd2cc"), Color("#ffb3ab"))
		"small":
			_apply_normal_styles(b)
			b.add_theme_font_size_override("font_size", 13)
		"normal", "":
			_apply_normal_styles(b)
		_:
			_apply_normal_styles(b)


static func _apply_style_set(b: Button, n: String, h: String, p: String, d: String, col: Color, hcol: Color, pcol: Color) -> void:
	b.add_theme_stylebox_override("normal", sbox(n))
	b.add_theme_stylebox_override("hover", sbox(h))
	b.add_theme_stylebox_override("pressed", sbox(p))
	b.add_theme_stylebox_override("disabled", sbox(d))
	b.add_theme_stylebox_override("focus", focus_ring())
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", hcol)
	b.add_theme_color_override("font_focus_color", hcol)
	b.add_theme_color_override("font_pressed_color", pcol)
	b.add_theme_color_override("font_disabled_color", Color("#566176"))


static func _apply_normal_styles(b: Button) -> void:
	b.add_theme_stylebox_override("normal", sbox("ui_button"))
	b.add_theme_stylebox_override("hover", sbox("ui_button_hover"))
	b.add_theme_stylebox_override("pressed", sbox("ui_button_pressed"))
	b.add_theme_stylebox_override("disabled", sbox("ui_button_disabled"))
	b.add_theme_stylebox_override("focus", focus_ring())
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", WHITE)
	b.add_theme_color_override("font_focus_color", WHITE)
	b.add_theme_color_override("font_pressed_color", AMBER)
	b.add_theme_color_override("font_disabled_color", Color("#566176"))


static func panel(style: String = "ui_panel", margin: int = -1) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(style))
	return p


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func spacer(w: float = 0.0, h: float = 0.0, expand_h: bool = false, expand_v: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	if expand_h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_v:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func divider(color: Color = LINE, height: float = 1.0) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func margin(child: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	if child != null:
		m.add_child(child)
	return m


static func chip(text: String, style: String = "ui_chip", size: int = 12, color: Color = CREAM) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(style))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := lbl(text, size, color, "medium", HORIZONTAL_ALIGNMENT_CENTER)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func stat_box(label_text: String, value_text: String, value_color: Color = CREAM, value_size: int = 15, label_size: int = 11) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox("ui_stat_tile"))
	var v := vbox(0)
	var ll := lbl(label_text, label_size, DIM, "regular")
	ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ll)
	var val := lbl(value_text, value_size, value_color, "semi")
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(val)
	p.add_child(v)
	return p


static func stat_box_value(box: PanelContainer) -> Label:
	return box.get_child(0).get_child(1)


static func section_label(text: String) -> Label:
	return lbl(text, 12, AMBER, "semi")


static func key_row(key_label: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox("ui_icon_tile"))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var l := lbl(key_label, 12, CREAM, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size = Vector2(26, 0)
	p.add_child(l)
	return p


static func full_rect(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func attach(parent: Node, child: Control) -> Control:
	parent.add_child(child)
	return child


static func place(parent: Control, child: Control, x: float, y: float, w: float = -1.0, h: float = -1.0) -> Control:
	child.position = Vector2(x, y)
	if w > 0.0 or h > 0.0:
		child.size = Vector2(w if w > 0.0 else child.size.x, h if h > 0.0 else child.size.y)
	parent.add_child(child)
	return child
