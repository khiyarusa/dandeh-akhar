extends Control
## Parts shop: category tabs, cards with icons, detail panel with buy/install/remove.

var app
var params: Dictionary = {}
var _cat := "body"
var _sel := ""
var _msg := ""


func _ready() -> void:
	_cat = str(params.get("cat", "body"))
	_sel = str(params.get("part", ""))
	_build()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _refresh(cat: String = "", sel: String = "") -> void:
	if cat != "":
		_cat = cat
	if sel != "":
		_sel = sel
	_clear()
	_build()


func _build() -> void:
	var cid: String = app.profile.selected_car()
	var parts_in_cat: Array = GameData.category_parts(_cat)
	if _sel == "" or not parts_in_cat.has(_sel):
		_sel = str(parts_in_cat[0]) if parts_in_cat.size() > 0 else ""
	# ---------------- category tabs (2 rows x 6)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.position = Vector2(16, 64)
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	add_child(grid)
	for cat in GameData.categories:
		var cid_cat := str(cat["id"])
		var active := cid_cat == _cat
		var b := UiKit.btn(GameData.category_name(cid_cat), "tab_active" if active else "tab", "", Vector2(150, 34), 14)
		b.pressed.connect(func(): _refresh(cid_cat, ""))
		grid.add_child(b)
	# count + current car
	var info := UiKit.lbl(GameData.tr_key("select_car") + ": " + GameData.car_name(cid) + "   •   " + GameData.tr_key("shop_hint"), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	info.position = Vector2(316, 140); info.size = Vector2(628, 20)
	add_child(info)

	# ---------------- part cards (dark backing so empty grid slots stay readable)
	var backing := Panel.new()
	backing.add_theme_stylebox_override("panel", UiKit.sbox("ui_panel_soft"))
	backing.position = Vector2(10, 160); backing.size = Vector2(586, 232)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backing)
	var area_x := 16.0
	var area_y := 164.0
	var card_w := 282.0
	var card_h := 100.0
	var idx := 0
	for pid in parts_in_cat:
		var p: Dictionary = GameData.parts[pid]
		var col := idx % 2
		var row := idx / 2
		var x := area_x + col * (card_w + 10.0)
		var y := area_y + row * (card_h + 9.0)
		add_child(_part_card(pid, p, x, y, card_w, card_h))
		idx += 1
	if parts_in_cat.is_empty():
		var nl := UiKit.lbl(GameData.tr_key("no_parts_in_category"), 16, UiKit.DIM)
		nl.position = Vector2(16, 190); nl.size = Vector2(500, 30)
		add_child(nl)

	# guided action hint under the cards
	var tip_panel := UiKit.panel("ui_panel_soft")
	tip_panel.position = Vector2(16, 396); tip_panel.size = Vector2(574, 130)
	add_child(tip_panel)
	var tv := UiKit.vbox(6)
	tip_panel.add_child(tv)
	tv.add_child(UiKit.lbl(GameData.tr_key("shop_section_tradeoff"), 14, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	if _sel != "" and GameData.parts.has(_sel):
		tv.add_child(UiKit.lbl(GameData.tr_key(GameData.parts[_sel]["tradeoff_key"]), 15, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
		var lines := BuildCalc.modifier_lines(GameData.parts[_sel])
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		for ln in lines:
			flow.add_child(UiKit.chip(ln, "ui_chip_teal", 12, UiKit.CREAM))
		tv.add_child(flow)
	tv.add_child(UiKit.lbl(GameData.tr_key("shop_uninstall_note"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))

	# ---------------- detail panel
	var dp := UiKit.panel("ui_panel")
	dp.position = Vector2(604, 164); dp.size = Vector2(340, 362)
	add_child(dp)
	var dv := UiKit.vbox(7)
	dp.add_child(dv)
	if _sel == "" or not GameData.parts.has(_sel):
		dv.add_child(UiKit.lbl(GameData.tr_key("no_parts_in_category"), 16, UiKit.DIM))
		return
	var part: Dictionary = GameData.parts[_sel]
	var is_owned: bool = app.profile.owns_part(_sel)
	var installed_here: bool = app.profile.installed(cid).has(_sel)
	var other: String = app.profile.part_installed_anywhere(_sel)
	var top := UiKit.hbox(10)
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", UiKit.sbox("ui_icon_tile"))
	tile.add_child(UiKit.part_icon(str(part["icon"]), 64))
	top.add_child(tile)
	var tv2 := UiKit.vbox(2)
	tv2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv2.add_child(UiKit.title(GameData.tr_key(part["name_key"]), 20, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	var chips := UiKit.hbox(5)
	chips.add_child(UiKit.chip(GameData.category_name(str(part["category"])), "ui_chip", 12, UiKit.CREAM))
	var rstyle := "ui_chip"
	match str(part["rarity"]):
		"uncommon": rstyle = "ui_chip_teal"
		"rare": rstyle = "ui_chip_amber"
		"epic": rstyle = "ui_chip_red"
	chips.add_child(UiKit.chip(GameData.tr_key("rarity_" + str(part["rarity"])), rstyle, 12, UiKit.CREAM))
	tv2.add_child(chips)
	top.add_child(tv2)
	dv.add_child(top)
	dv.add_child(UiKit.divider())
	dv.add_child(UiKit.lbl(GameData.tr_key("shop_section_desc"), 13, UiKit.AMBER, "semi", HORIZONTAL_ALIGNMENT_RIGHT))
	dv.add_child(UiKit.lbl(GameData.tr_key(part["desc_key"]), 14, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	dv.add_child(UiKit.lbl(GameData.tr_key("shop_section_tradeoff") + ": " + GameData.tr_key(part["tradeoff_key"]), 13, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true))
	dv.add_child(UiKit.divider())
	var flow2 := HFlowContainer.new()
	flow2.add_theme_constant_override("h_separation", 5)
	flow2.add_theme_constant_override("v_separation", 5)
	for ln in BuildCalc.modifier_lines(part):
		flow2.add_child(UiKit.chip(ln, "ui_chip_teal", 12, UiKit.CREAM))
	dv.add_child(flow2)
	dv.add_child(UiKit.spacer(0, 0, false, true))

	# status / action
	var reason: Dictionary = app.profile.install_block_reason(_sel, cid)
	var code := str(reason.get("code", ""))
	var msg := ""
	var action_style := "normal"
	var action_text := ""
	var action_kind := ""
	var can := false
	if not is_owned:
		action_kind = "buy"
		action_text = GameData.tr_key("btn_buy") + "  •  " + GameData.money(int(part["price"]))
		action_style = "accent" if app.profile.currency() >= int(part["price"]) else "normal"
		can = true
		msg = GameData.tr_key("price") + ": " + GameData.money(int(part["price"]))
	elif installed_here:
		action_kind = "uninstall"
		action_text = GameData.tr_key("btn_uninstall")
		action_style = "normal"
		can = true
		msg = GameData.tr_key("installed")
		action_style = "danger"
	elif code == "":
		action_kind = "install"
		action_text = GameData.tr_key("btn_install")
		action_style = "accent"
		can = true
		msg = GameData.tr_key("owned")
	else:
		action_text = GameData.tr_key("locked")
		action_style = "normal"
		can = false
		match code:
			"not_owned":
				msg = GameData.tr_key("locked")
			"other_car":
				msg = GameData.tr_key("shop_other_car") + ": " + GameData.car_name(str(reason.get("names", [""])[0] if reason.get("names", []).size() > 0 else ""))
			"prereq":
				msg = GameData.tr_key("shop_need_prereq", [GameData.part_names(reason.get("names", []))])
			"requires_any":
				msg = GameData.tr_key("shop_requires_any", [GameData.part_names(reason.get("names", []))])
			"conflict":
				msg = GameData.tr_key("shop_conflict", [GameData.part_names(reason.get("names", []))])
			_:
				msg = GameData.tr_key("locked")
	if msg != "":
		dv.add_child(UiKit.lbl(msg, 13, UiKit.AMBER if can else UiKit.RED, "medium", HORIZONTAL_ALIGNMENT_RIGHT, true))
	var action := UiKit.btn(action_text, action_style, "shop" if action_kind == "buy" else ("wrench" if action_kind == "install" else "close"), Vector2(0, 46), 16)
	action.disabled = not can
	if can:
		action.pressed.connect(func(): _do_action(action_kind))
	dv.add_child(action)


func _part_card(pid: String, p: Dictionary, x: float, y: float, w: float, h: float) -> Button:
	var b := Button.new()
	b.position = Vector2(x, y); b.size = Vector2(w, h)
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var selected := pid == _sel
	b.add_theme_stylebox_override("normal", UiKit.sbox("ui_card_selected" if selected else "ui_card"))
	b.add_theme_stylebox_override("hover", UiKit.sbox("ui_card_selected" if selected else "ui_card_hover"))
	b.add_theme_stylebox_override("pressed", UiKit.sbox("ui_card_selected"))
	b.add_theme_stylebox_override("focus", UiKit.sbox("ui_card_selected" if selected else "ui_card_hover"))
	b.pressed.connect(func(): _refresh("", pid))
	# icon tile
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", UiKit.sbox("ui_icon_tile"))
	tile.position = Vector2(8, 14); tile.size = Vector2(72, 72)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(UiKit.part_icon(str(p["icon"]), 64))
	b.add_child(tile)
	# name
	var nm := UiKit.lbl(GameData.tr_key(p["name_key"]), 15, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	nm.position = Vector2(86, 8); nm.size = Vector2(188, 24)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	# status line
	var cid: String = app.profile.selected_car()
	var status := ""
	var col := UiKit.AMBER
	if app.profile.installed(cid).has(pid):
		status = GameData.tr_key("installed"); col = UiKit.GREEN
	elif app.profile.owns_part(pid):
		status = GameData.tr_key("owned"); col = UiKit.TEAL
	else:
		status = GameData.money(int(p["price"])); col = UiKit.AMBER
	var st := UiKit.lbl(status, 14, col, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	st.position = Vector2(86, 31); st.size = Vector2(188, 20)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(st)
	# one-line trade-off
	var tr := UiKit.lbl(GameData.tr_key(p["tradeoff_key"]), 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	tr.position = Vector2(86, 52); tr.size = Vector2(188, 42)
	tr.clip_text = true
	tr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tr)
	# category dot strip
	var strip := ColorRect.new()
	strip.color = UiKit.AMBER if selected else Color(0, 0, 0, 0)
	strip.position = Vector2(0, 12); strip.size = Vector2(3, h - 24)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(strip)
	if UiKit.on_click.is_valid():
		b.pressed.connect(UiKit.on_click)
	return b


func _do_action(kind: String) -> void:
	var cid: String = app.profile.selected_car()
	match kind:
		"buy":
			if app.profile.buy_part(_sel):
				app.save_game(); app.toast(GameData.tr_key("shop_bought")); _refresh()
			else:
				app.toast(GameData.tr_key("shop_not_enough"), "ui_chip_red")
		"install":
			if app.profile.install_part(_sel, cid):
				app.save_game(); app.toast(GameData.tr_key("shop_install_ok")); _refresh()
			else:
				app.toast(GameData.tr_key("error_generic"), "ui_chip_red")
		"uninstall":
			if app.profile.uninstall_part(_sel, cid):
				app.save_game(); app.toast(GameData.tr_key("shop_uninstall_ok")); _refresh()
