extends Control
## Parts shop: category tabs, part cards, detail panel with buy/install/remove.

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

	# ---------------- category tabs (2 rows x 6, full width)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.position = Vector2(16, 62)
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	add_child(grid)
	for row_i in 2:
		for col_i in 6:
			var ci: int = row_i * 6 + (5 - col_i)
			if ci >= GameData.categories.size():
				continue
			var cat: Dictionary = GameData.categories[ci]
			var cid_cat := str(cat["id"])
			var active := cid_cat == _cat
			var b := UiKit.btn(GameData.category_name(cid_cat), "tab_active" if active else "tab", "", Vector2(150, 29), 13)
			b.pressed.connect(func(): _refresh(cid_cat, ""))
			grid.add_child(b)

	# ---------------- left: collection panel
	var lp := UiKit.panel("ui_panel")
	lp.position = Vector2(16, 130); lp.size = Vector2(570, 394)
	add_child(lp)
	var lv := UiKit.vbox(7)
	lp.add_child(lv)
	var lhead := UiKit.hbox(8)
	lhead.add_child(UiKit.title(GameData.category_name(_cat), 17, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT))
	lhead.add_child(UiKit.spacer(0, 0, true, false))
	lhead.add_child(UiKit.icon("car", 16))
	lhead.add_child(UiKit.lbl(GameData.tr_key("select_car") + ": " + GameData.car_name(cid), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
	lv.add_child(lhead)
	lv.add_child(UiKit.divider())

	var pgrid := GridContainer.new()
	pgrid.columns = 2
	pgrid.add_theme_constant_override("h_separation", 8)
	pgrid.add_theme_constant_override("v_separation", 8)
	pgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_child(pgrid)
	for pid in parts_in_cat:
		var p: Dictionary = GameData.parts[pid]
		pgrid.add_child(_part_card(pid, p))
	if parts_in_cat.is_empty():
		var nl := UiKit.lbl(GameData.tr_key("no_parts_in_category"), 15, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
		nl.custom_minimum_size = Vector2(500, 60)
		lv.add_child(nl)

	lv.add_child(UiKit.spacer(0, 0, false, true))

	# footnote panel (how uninstalling works)
	var note := UiKit.panel("ui_card_soft")
	lv.add_child(note)
	var nh := UiKit.hbox(10)
	note.add_child(nh)
	var ntile := UiKit.tile("info", 20, 34)
	ntile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nh.add_child(ntile)
	var ntxt := UiKit.lbl(GameData.tr_key("shop_uninstall_note"), 12, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	ntxt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ntxt.add_theme_constant_override("line_spacing", 2)
	nh.add_child(ntxt)

	# ---------------- right: detail panel
	var dp := UiKit.panel("ui_panel")
	dp.position = Vector2(598, 130); dp.size = Vector2(346, 394)
	add_child(dp)
	var dv := UiKit.vbox(6)
	dp.add_child(dv)
	if _sel == "" or not GameData.parts.has(_sel):
		dv.add_child(UiKit.lbl(GameData.tr_key("no_parts_in_category"), 15, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT))
		return
	var part: Dictionary = GameData.parts[_sel]
	var is_owned: bool = app.profile.owns_part(_sel)
	var installed_here: bool = app.profile.installed(cid).has(_sel)

	var top := UiKit.hbox(10)
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", UiKit.sbox("ui_icon_tile"))
	tile.custom_minimum_size = Vector2(62, 62)
	tile.add_child(UiKit.part_icon(str(part["icon"]), 52))
	top.add_child(tile)
	var tv2 := UiKit.vbox(3)
	tv2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_l := UiKit.lbl(GameData.tr_key(part["name_key"]), 19, UiKit.CREAM, "bold", HORIZONTAL_ALIGNMENT_RIGHT, true)
	name_l.add_theme_constant_override("line_spacing", 0)
	tv2.add_child(name_l)
	var chips := UiKit.hbox(5)
	chips.add_child(UiKit.chip(GameData.category_name(str(part["category"])), "ui_chip", 11, UiKit.CREAM))
	var rstyle := "ui_chip"
	match str(part["rarity"]):
		"uncommon": rstyle = "ui_chip_teal"
		"rare": rstyle = "ui_chip_amber"
		"epic": rstyle = "ui_chip_red"
	chips.add_child(UiKit.chip(GameData.tr_key("rarity_" + str(part["rarity"])), rstyle, 11, UiKit.CREAM))
	tv2.add_child(chips)
	top.add_child(tv2)
	dv.add_child(top)
	dv.add_child(UiKit.divider())

	dv.add_child(UiKit.section_label(GameData.tr_key("shop_section_desc")))
	var desc_l := UiKit.lbl(GameData.tr_key(part["desc_key"]), 13, UiKit.CREAM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	desc_l.add_theme_constant_override("line_spacing", 2)
	dv.add_child(desc_l)
	dv.add_child(UiKit.divider())

	var trade := UiKit.hbox(6)
	trade.add_child(UiKit.section_label(GameData.tr_key("shop_section_tradeoff")))
	trade.add_child(UiKit.spacer(0, 0, true, false))
	dv.add_child(trade)
	var tr_l := UiKit.lbl(GameData.tr_key(part["tradeoff_key"]), 12.5, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	tr_l.add_theme_constant_override("line_spacing", 2)
	dv.add_child(tr_l)
	var flow2 := HFlowContainer.new()
	flow2.add_theme_constant_override("h_separation", 5)
	flow2.add_theme_constant_override("v_separation", 5)
	for ln in BuildCalc.modifier_lines(part):
		flow2.add_child(UiKit.chip(ln, "ui_chip_teal", 11.5, UiKit.CREAM))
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
		action_style = "danger"
		can = true
		msg = GameData.tr_key("installed")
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
		var ml := UiKit.lbl(msg, 12.5, UiKit.AMBER if can else UiKit.RED, "medium", HORIZONTAL_ALIGNMENT_RIGHT, true)
		dv.add_child(ml)
	var action := UiKit.btn(action_text, action_style, "shop" if action_kind == "buy" else ("wrench" if action_kind == "install" else "close"), Vector2(0, 44), 15)
	action.disabled = not can
	if can:
		action.pressed.connect(func(): _do_action(action_kind))
	dv.add_child(action)


func _part_card(pid: String, p: Dictionary) -> Button:
	var w := 267.5
	var h := 100.0
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var selected := pid == _sel
	b.add_theme_stylebox_override("normal", UiKit.sbox("ui_card_selected" if selected else "ui_card"))
	b.add_theme_stylebox_override("hover", UiKit.sbox("ui_card_selected" if selected else "ui_card_hover"))
	b.add_theme_stylebox_override("pressed", UiKit.sbox("ui_card_selected"))
	b.add_theme_stylebox_override("focus", UiKit.focus_ring())
	b.pressed.connect(func(): _refresh("", pid))
	if UiKit.on_click.is_valid():
		b.pressed.connect(UiKit.on_click)
	# icon tile on the right
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", UiKit.sbox("ui_icon_tile_amber" if selected else "ui_icon_tile"))
	tile.position = Vector2(w - 8 - 60, 20); tile.size = Vector2(60, 60)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(UiKit.part_icon(str(p["icon"]), 50))
	b.add_child(tile)
	# texts, right-aligned next to the tile
	var text_w := w - 8 - 60 - 10 - 10
	var nm := UiKit.lbl(GameData.tr_key(p["name_key"]), 14.5, UiKit.CREAM, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	nm.position = Vector2(10, 8); nm.size = Vector2(text_w, 24)
	nm.clip_text = true
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var cid: String = app.profile.selected_car()
	var status := ""
	var col := UiKit.AMBER
	if app.profile.installed(cid).has(pid):
		status = GameData.tr_key("installed"); col = UiKit.GREEN
	elif app.profile.owns_part(pid):
		status = GameData.tr_key("owned"); col = UiKit.TEAL
	else:
		status = GameData.money(int(p["price"])); col = UiKit.AMBER
	var st := UiKit.lbl(status, 13, col, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	st.position = Vector2(10, 30); st.size = Vector2(text_w, 20)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(st)
	var tr := UiKit.lbl(GameData.tr_key(p["tradeoff_key"]), 11, UiKit.DIM, "regular", HORIZONTAL_ALIGNMENT_RIGHT, true)
	tr.position = Vector2(10, 52); tr.size = Vector2(text_w, 40)
	tr.clip_text = true
	tr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr.add_theme_constant_override("line_spacing", 1)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tr)
	# selected accent bar on the right edge
	if selected:
		var strip := Panel.new()
		var ss := StyleBoxFlat.new()
		ss.bg_color = UiKit.AMBER
		ss.set_corner_radius_all(2)
		strip.add_theme_stylebox_override("panel", ss)
		strip.position = Vector2(w - 3.0, 12); strip.size = Vector2(3, h - 24)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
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
			else:
				app.toast(GameData.tr_key("error_generic"), "ui_chip_red")
