extends Control
## Root application: save/profile, stage scaling, header, navigation, modals, toast, audio.

const SCREEN_TITLES := {
	"menu": "title_menu", "garage": "title_garage", "shop": "title_shop", "tuning": "title_tuning",
	"events": "title_events", "result": "title_result", "settings": "title_settings", "about": "title_about"
}
const USE_PERSISTENT_SAVE := true

var profile: GameProfile
var audio: Sfx
var stage: Control
var screen_root: Control
var current_screen: Control
var current_name := ""
var current_params: Dictionary = {}
var _stack: Array = []

var _full_bg: TextureRect
var _backdrop: AppBackdrop
var _header: Control
var _currency_lbl: Label
var _car_lbl: Label
var _title_lbl: Label
var _back_btn: Button
var _toast: PanelContainer
var _toast_lbl: Label
var _toast_timer := 0.0
var _modal: Control
var _fade: ColorRect
var _save_status := "new"
var _data_ok := true
var _last_size := Vector2.ZERO
var _stage_scale := 1.0
var _save_dir := "user://"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_data_ok = GameData.load_all(true)
	UiKit.init()
	theme = UiKit.theme
	_build_backdrop()
	audio = Sfx.new()
	add_child(audio)
	UiKit.on_click = Callable(self, "_on_any_click")
	_load_game()
	_build_stage()
	_build_header()
	_build_overlays()
	resized.connect(_layout_stage)
	get_viewport().size_changed.connect(_layout_stage)
	_layout_stage()
	if not _data_ok:
		show_modal(GameData.tr_key("error_generic"), GameData.tr_key("error_data") + " (" + GameData.load_error + ")", [{"text": GameData.tr_key("btn_ok"), "style": "accent"}])
		return
	audio.apply_settings(profile.settings())
	show_screen("menu", {}, false)
	audio.play_music("garage")
	if _save_status == "recovered_backup" or _save_status == "corrupt":
		var body := GameData.tr_key("save_recovery_backup") if _save_status == "recovered_backup" else GameData.tr_key("save_recovery_fresh")
		show_modal(GameData.tr_key("save_recovery_title"), body, [{"text": GameData.tr_key("btn_ok"), "style": "accent"}])
	elif not profile.flag("tutorial_seen"):
		_show_tutorial()


func _build_backdrop() -> void:
	# fills the letterbox area on tall/wide devices
	_full_bg = TextureRect.new()
	_full_bg.texture = UiKit.tex("bg/garage.png")
	_full_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_full_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_full_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_full_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_bg.modulate = Color(0.1, 0.12, 0.17)
	add_child(_full_bg)


func _load_game() -> void:
	var res: Dictionary = SaveSystem.load_profile(_save_dir)
	_save_status = str(res.get("status", "new"))
	profile = GameProfile.new(res.get("profile", {}))


func _build_stage() -> void:
	stage = Control.new()
	stage.name = "Stage"
	stage.size = Vector2(960, 540)
	stage.clip_contents = false
	add_child(stage)
	var bg := TextureRect.new()
	bg.texture = UiKit.tex("bg/garage.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(960, 540)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bg)
	_backdrop = AppBackdrop.new()
	_backdrop.name = "Backdrop"
	stage.add_child(_backdrop)
	screen_root = Control.new()
	screen_root.name = "Screens"
	screen_root.size = Vector2(960, 540)
	stage.add_child(screen_root)


func _build_header() -> void:
	_header = Control.new()
	_header.name = "Header"
	_header.position = Vector2(0, 0)
	_header.size = Vector2(960, 50)
	_header.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.add_child(_header)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", UiKit.sbox("ui_header"))
	bar.position = Vector2(0, 0); bar.size = Vector2(960, 50)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(bar)
	# ---------------- right: brand mark + title
	var mark := UiKit.tile("speed", 20, 30, "ui_icon_tile_amber")
	mark.position = Vector2(916, 10)
	mark.size = Vector2(30, 30)
	_header.add_child(mark)
	var brand := UiKit.title(GameData.tr_key("app_name"), 18, UiKit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	brand.position = Vector2(786, 8); brand.size = Vector2(122, 34)
	_header.add_child(brand)
	var vsep := ColorRect.new()
	vsep.color = UiKit.LINE
	vsep.position = Vector2(774, 14); vsep.size = Vector2(1, 22)
	vsep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(vsep)
	_title_lbl = UiKit.lbl("", 15, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	_title_lbl.position = Vector2(590, 8); _title_lbl.size = Vector2(178, 34)
	_header.add_child(_title_lbl)
	# ---------------- left: back + car + currency
	_back_btn = UiKit.btn(GameData.tr_key("btn_back"), "ghost", "back", Vector2(96, 34), 14)
	_back_btn.position = Vector2(8, 8)
	_back_btn.size = Vector2(96, 34)
	_back_btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_back_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_back_btn.add_theme_constant_override("icon_max_width", 18)
	_back_btn.pressed.connect(back)
	_header.add_child(_back_btn)

	var carp := UiKit.panel("ui_pill_icon")
	carp.position = Vector2(108, 9)
	carp.custom_minimum_size = Vector2(150, 32)
	carp.size = Vector2(150, 32)
	var ch := UiKit.hbox(5)
	ch.add_child(UiKit.icon("car", 18))
	_car_lbl = UiKit.lbl("", 13, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_RIGHT)
	_car_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_car_lbl.clip_text = true
	ch.add_child(_car_lbl)
	carp.add_child(ch)
	_header.add_child(carp)

	var curp := UiKit.panel("ui_pill_active")
	curp.position = Vector2(266, 9)
	curp.custom_minimum_size = Vector2(172, 32)
	curp.size = Vector2(172, 32)
	var ch2 := UiKit.hbox(6)
	ch2.add_child(UiKit.icon("coin", 18))
	_currency_lbl = UiKit.lbl("0", 14, UiKit.AMBER_BRIGHT, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	_currency_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch2.add_child(_currency_lbl)
	curp.add_child(ch2)
	_header.add_child(curp)
	refresh_header()


func _build_overlays() -> void:
	_toast = PanelContainer.new()
	var ts := UiKit._flat(Color(0.085, 0.118, 0.185, 0.98), UiKit.AMBER, 16, 18, 8, 1, 12, Color(0, 0, 0, 0.5))
	_toast.add_theme_stylebox_override("panel", ts)
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.z_index = 40
	stage.add_child(_toast)
	_toast_lbl = UiKit.lbl("", 14, UiKit.CREAM, "medium", HORIZONTAL_ALIGNMENT_CENTER)
	_toast.add_child(_toast_lbl)
	_fade = ColorRect.new()
	_fade.color = Color(0.024, 0.033, 0.052, 1.0)
	_fade.position = Vector2(0, 0); _fade.size = Vector2(960, 540)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_fade.z_index = 30
	stage.add_child(_fade)


func _layout_stage() -> void:
	if stage == null:
		return
	var vs := get_viewport_rect().size
	if vs.x <= 1.0 or vs.y <= 1.0:
		vs = Vector2(960, 540)
	_last_size = vs
	var sc := minf(vs.x / 960.0, vs.y / 540.0)
	_stage_scale = sc
	stage.scale = Vector2(sc, sc)
	stage.position = Vector2((vs.x - 960.0 * sc) * 0.5, (vs.y - 540.0 * sc) * 0.5)
	stage.size = Vector2(960, 540)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.45:
			_toast.modulate.a = clampf(_toast_timer / 0.45, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast.visible = false
			_toast.modulate.a = 1.0


func _on_any_click() -> void:
	if audio != null:
		audio.click()


func refresh_header() -> void:
	if _currency_lbl == null:
		return
	_currency_lbl.text = GameData.int_num(profile.currency(), true) + " " + GameData.tr_key("currency")
	if _car_lbl != null:
		_car_lbl.text = GameData.car_name(profile.selected_car())
	if _title_lbl != null:
		_title_lbl.text = GameData.tr_key(SCREEN_TITLES.get(current_name, "")) if SCREEN_TITLES.has(current_name) else ""


func _on_leave_current() -> void:
	if current_screen != null:
		if current_screen.has_method("on_leave"):
			current_screen.on_leave()
		screen_root.remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null


func show_screen(screen_name: String, params: Dictionary = {}, push: bool = true) -> void:
	if not _data_ok:
		return
	if push and current_name != "":
		_stack.append({"name": current_name, "params": current_params})
	_on_leave_current()
	current_name = screen_name
	current_params = params
	var path := "res://scripts/screens/%s_screen.gd" % screen_name
	if not ResourceLoader.exists(path):
		push_error("screen missing: " + path)
		return
	var scr = load(path).new()
	scr.set("app", self)
	scr.set("params", params)
	current_screen = scr
	screen_root.add_child(scr)
	scr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_header.visible = screen_name != "race"
	_back_btn.visible = screen_name != "menu"
	var bd_mode := "plain"
	if screen_name == "menu":
		bd_mode = "scene"
	elif screen_name == "garage" or screen_name == "tuning":
		bd_mode = "garage"
	_backdrop.set_mode(bd_mode)
	refresh_header()
	if screen_name != "race":
		audio.play_music("garage")
	if bool(profile.setting("reduce_motion")):
		_fade.modulate.a = 0.0
	else:
		_fade.modulate.a = 0.5
		var tw := create_tween()
		tw.tween_property(_fade, "modulate:a", 0.0, 0.16)


func start_race(race_params: Dictionary) -> void:
	_stack.clear()
	show_screen("race", race_params, false)


func open_result(result: Dictionary) -> void:
	_stack.clear()
	show_screen("result", result, false)


func back() -> void:
	if _modal != null:
		return
	if current_name == "race":
		return
	if _stack.size() > 0:
		var prev: Dictionary = _stack.pop_back()
		show_screen(str(prev["name"]), prev.get("params", {}), false)
	else:
		go_home()


func go_home() -> void:
	_stack.clear()
	show_screen("menu", {}, false)


func save_game() -> bool:
	var r := SaveSystem.save_profile(profile.to_dict(), _save_dir)
	if not bool(r.get("ok", false)):
		toast(GameData.tr_key("error_generic") + " — " + str(r.get("error", "")))
		return false
	refresh_header()
	return true


func toast(text: String, _style: String = "ui_panel_light", secs: float = 2.8) -> void:
	_toast_lbl.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_timer = secs
	_toast.reset_size()
	_toast.position = Vector2((960.0 - _toast.size.x) * 0.5, 62.0)


func show_modal(title: String, body: String, buttons: Array = [], _dismissible: bool = true) -> void:
	close_modal()
	_modal = Control.new()
	_modal.z_index = 50
	_modal.size = Vector2(960, 540)
	stage.add_child(_modal)
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.018, 0.032, 0.82)
	dim.size = Vector2(960, 540)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(dim)
	var panel := UiKit.panel("ui_panel_light")
	panel.custom_minimum_size = Vector2(470, 0)
	_modal.add_child(panel)
	var v := UiKit.vbox(12)
	panel.add_child(v)
	v.add_child(UiKit.title(title, 21, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	v.add_child(UiKit.divider())
	var bl := UiKit.lbl(body, 14, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	bl.custom_minimum_size = Vector2(438, 0)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_constant_override("line_spacing", 4)
	v.add_child(bl)
	if buttons.is_empty():
		buttons = [{"text": GameData.tr_key("btn_ok"), "style": "accent"}]
	var row := UiKit.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for b in buttons:
		var st := str(b.get("style", "normal"))
		var btn := UiKit.btn(str(b.get("text", GameData.tr_key("btn_ok"))), st, "", Vector2(150, 44), 15)
		var act = b.get("action", null)
		btn.pressed.connect(func():
			close_modal()
			if act is Callable and act.is_valid():
				act.call()
		)
		row.add_child(btn)
	v.add_child(UiKit.spacer(0, 2))
	v.add_child(row)
	panel.reset_size()
	var pw: float = maxf(470.0, panel.size.x)
	panel.size = Vector2(pw, panel.size.y)
	panel.reset_size()
	panel.position = Vector2((960.0 - panel.size.x) * 0.5, maxf(80.0, (540.0 - panel.size.y) * 0.5))


func close_modal() -> void:
	if _modal != null:
		_modal.queue_free()
		_modal = null


func _show_tutorial() -> void:
	show_modal(GameData.tr_key("tutorial_title"), GameData.tr_key("tutorial_body"), [
		{"text": GameData.tr_key("tutorial_start"), "style": "accent", "action": Callable(self, "_finish_tutorial")}
	], false)


func _finish_tutorial() -> void:
	profile.set_flag("tutorial_seen", true)
	save_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _modal != null:
			return
		if current_name != "race" and current_name != "menu":
			back()
