class_name UiKit
extends RefCounted
## Central colours, fonts, theme, style boxes and tiny UI builders.

const CREAM := Color("#f2ead8")
const WHITE := Color("#fffdf7")
const DIM := Color("#a9a293")
const MUTED := Color("#7a8597")
const AMBER := Color("#ffb347")
const ORANGE := Color("#ff7a2f")
const TEAL := Color("#4fd1c5")
const RED := Color("#ff5a4f")
const GREEN := Color("#7ddc6a")
const GOLD := Color("#f2c14e")
const BLUE := Color("#6fb8ff")
const BG := Color("#0b0e14")
const PANEL := Color("#151b26")
const PANEL_DARK := Color("#0d1119")
const LINE := Color("#2c3749")
const DARK := Color("#0c1017")
const INK := Color("#1b1206")

const PAGE_W := 960.0
const PAGE_H := 540.0
const HEADER_H := 56.0

# asset key -> [texture_margin, content_left, content_top, content_right, content_bottom]
const SB_DEFS := {
	"ui_panel": [16, 14, 14, 14, 14], "ui_panel_soft": [16, 14, 12, 14, 12], "ui_panel_light": [16, 14, 14, 14, 14],
	"ui_card": [12, 12, 10, 12, 10], "ui_card_hover": [12, 12, 10, 12, 10], "ui_card_selected": [12, 12, 10, 12, 10],
	"ui_button": [14, 16, 8, 16, 10], "ui_button_hover": [14, 16, 8, 16, 10], "ui_button_pressed": [14, 16, 10, 16, 8],
	"ui_button_disabled": [14, 16, 8, 16, 10],
	"ui_button_accent": [14, 16, 8, 16, 10], "ui_button_accent_hover": [14, 16, 8, 16, 10],
	"ui_button_accent_pressed": [14, 16, 10, 16, 8], "ui_button_accent_disabled": [14, 16, 8, 16, 10],
	"ui_tab": [12, 12, 6, 12, 8], "ui_tab_active": [12, 12, 6, 12, 8],
	"ui_chip": [8, 10, 4, 10, 4], "ui_chip_amber": [8, 10, 4, 10, 4], "ui_chip_teal": [8, 10, 4, 10, 4],
	"ui_chip_red": [8, 10, 4, 10, 4], "ui_chip_green": [8, 10, 4, 10, 4],
	"ui_bar_bg": [4, 0, 0, 0, 0], "ui_bar_fill": [4, 0, 0, 0, 0], "ui_slider_track": [10, 0, 4, 0, 4], "ui_slider_fill": [10, 0, 4, 0, 4]
}

static var fonts: Dictionary = {}
static var theme: Theme
static var _sb: Dictionary = {}
static var _tex: Dictionary = {}
static var on_click: Callable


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
	theme.default_font_size = 16
	theme.set_font("font", "Button", fonts.semi)
	theme.set_font_size("font_size", "Button", 17)
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_hover_color", "Button", WHITE)
	theme.set_color("font_pressed_color", "Button", AMBER)
	theme.set_color("font_focus_color", "Button", WHITE)
	theme.set_color("font_disabled_color", "Button", Color("#66707f"))
	theme.set_stylebox("normal", "Button", sbox("ui_button"))
	theme.set_stylebox("hover", "Button", sbox("ui_button_hover"))
	theme.set_stylebox("pressed", "Button", sbox("ui_button_pressed"))
	theme.set_stylebox("disabled", "Button", sbox("ui_button_disabled"))
	theme.set_stylebox("focus", "Button", sbox("ui_button_hover"))
	theme.set_constant("h_separation", "Button", 8)
	theme.set_constant("outline_size", "Button", 0)
	theme.set_font("font", "Label", fonts.regular)
	theme.set_font_size("font_size", "Label", 16)
	theme.set_color("font_color", "Label", CREAM)
	theme.set_stylebox("panel", "PanelContainer", sbox("ui_panel"))
	theme.set_stylebox("panel", "Panel", sbox("ui_panel"))
	# sliders (flat bars render reliably at every container height)
	var hs_track := StyleBoxFlat.new()
	hs_track.bg_color = Color("#0b0f16"); hs_track.border_color = Color("#3a4860"); hs_track.set_border_width_all(1)
	hs_track.set_corner_radius_all(5); hs_track.content_margin_top = 6; hs_track.content_margin_bottom = 6
	var hs_fill := StyleBoxFlat.new()
	hs_fill.bg_color = Color("#e0902f"); hs_fill.border_color = Color("#ffd58c"); hs_fill.border_width_top = 1
	hs_fill.set_corner_radius_all(5); hs_fill.content_margin_top = 6; hs_fill.content_margin_bottom = 6
	theme.set_stylebox("slider", "HSlider", hs_track)
	theme.set_stylebox("grabber_area", "HSlider", hs_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", hs_fill)
	var grab: Texture2D = load("res://assets/generated/ui/ui_slider_grabber.png")
	theme.set_icon("grabber", "HSlider", grab)
	theme.set_icon("grabber_highlight", "HSlider", grab)
	theme.set_icon("grabber_disabled", "HSlider", grab)
	# scroll bars
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color("#0c1017"); sc.set_corner_radius_all(4); sc.content_margin_left = 4; sc.content_margin_right = 4
	theme.set_stylebox("scroll", "VScrollBar", sc)
	var scg := StyleBoxFlat.new(); scg.bg_color = Color("#40506a"); scg.set_corner_radius_all(4)
	theme.set_stylebox("grabber", "VScrollBar", scg)
	var scg2 := StyleBoxFlat.new(); scg2.bg_color = Color("#5c7090"); scg2.set_corner_radius_all(4)
	theme.set_stylebox("grabber_highlight", "VScrollBar", scg2)
	theme.set_stylebox("grabber_pressed", "VScrollBar", scg2)
	# tooltip
	theme.set_stylebox("panel", "TooltipPanel", sbox("ui_panel_soft"))
	theme.set_color("font_color", "TooltipLabel", CREAM)


static func sbox(key: String) -> StyleBoxTexture:
	init()
	if _sb.has(key):
		return _sb[key]
	var def: Array = SB_DEFS.get(key, [12, 10, 8, 10, 8])
	var s := StyleBoxTexture.new()
	s.texture = tex("ui/" + key + ".png")
	var m: int = def[0]
	s.texture_margin_left = m; s.texture_margin_right = m; s.texture_margin_top = m; s.texture_margin_bottom = m
	s.content_margin_left = def[1]; s.content_margin_top = def[2]; s.content_margin_right = def[3]; s.content_margin_bottom = def[4]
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


static func lbl(text: String, size: int = 16, color: Color = CREAM, font: String = "regular", align: int = HORIZONTAL_ALIGNMENT_RIGHT, wrap: bool = false, width: float = 0.0) -> Label:
	init()
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", fonts.get(font, fonts.regular))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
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


static func title(text: String, size: int = 26, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	return lbl(text, size, color, "bold", align)


static func icon(name: String, pixels: int = 28) -> TextureRect:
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


static func btn(text: String, style: String = "normal", icon_name: String = "", min_size: Vector2 = Vector2(0, 46), font_size: int = 17) -> Button:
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
		b.add_theme_constant_override("icon_max_width", int(font_size * 1.5))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if on_click.is_valid():
		b.pressed.connect(on_click)
	return b


static func tight_card() -> StyleBoxTexture:
	init()
	if not _sb.has("ui_card_tight"):
		var s: StyleBoxTexture = sbox("ui_card").duplicate()
		s.content_margin_top = 4
		s.content_margin_bottom = 4
		_sb["ui_card_tight"] = s
	return _sb["ui_card_tight"]


static func apply_button_style(b: Button, style: String) -> void:
	init()
	match style:
		"accent":
			b.add_theme_stylebox_override("normal", sbox("ui_button_accent"))
			b.add_theme_stylebox_override("hover", sbox("ui_button_accent_hover"))
			b.add_theme_stylebox_override("pressed", sbox("ui_button_accent_pressed"))
			b.add_theme_stylebox_override("disabled", sbox("ui_button_accent_disabled"))
			b.add_theme_stylebox_override("focus", sbox("ui_button_accent_hover"))
			b.add_theme_color_override("font_color", INK)
			b.add_theme_color_override("font_hover_color", Color("#120c04"))
			b.add_theme_color_override("font_focus_color", Color("#120c04"))
			b.add_theme_color_override("font_pressed_color", Color("#fff3dd"))
			b.add_theme_color_override("font_disabled_color", Color("#9c8a70"))
		"tab":
			b.add_theme_stylebox_override("normal", sbox("ui_tab"))
			b.add_theme_stylebox_override("hover", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("pressed", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("focus", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("disabled", sbox("ui_button_disabled"))
			b.add_theme_font_size_override("font_size", 15)
		"tab_active":
			b.add_theme_stylebox_override("normal", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("hover", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("pressed", sbox("ui_tab_active"))
			b.add_theme_stylebox_override("focus", sbox("ui_tab_active"))
			b.add_theme_color_override("font_color", AMBER)
			b.add_theme_color_override("font_hover_color", Color("#ffd58c"))
			b.add_theme_stylebox_override("disabled", sbox("ui_button_disabled"))
			b.add_theme_font_size_override("font_size", 15)
		"danger":
			_apply_normal_styles(b)
			b.add_theme_color_override("font_color", Color("#ff8a80"))
			b.add_theme_color_override("font_hover_color", Color("#ffd0c8"))
			b.add_theme_color_override("font_pressed_color", Color("#ffb0a8"))
		"small":
			_apply_normal_styles(b)
			b.add_theme_font_size_override("font_size", 14)
		_:
			_apply_normal_styles(b)


static func _apply_normal_styles(b: Button) -> void:
	b.add_theme_stylebox_override("normal", sbox("ui_button"))
	b.add_theme_stylebox_override("hover", sbox("ui_button_hover"))
	b.add_theme_stylebox_override("pressed", sbox("ui_button_pressed"))
	b.add_theme_stylebox_override("disabled", sbox("ui_button_disabled"))
	b.add_theme_stylebox_override("focus", sbox("ui_button_hover"))
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", WHITE)
	b.add_theme_color_override("font_focus_color", WHITE)
	b.add_theme_color_override("font_pressed_color", AMBER)
	b.add_theme_color_override("font_disabled_color", Color("#66707f"))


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


static func chip(text: String, style: String = "ui_chip", size: int = 13, color: Color = CREAM) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(style))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var l := lbl(text, size, color, "medium", HORIZONTAL_ALIGNMENT_CENTER)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
