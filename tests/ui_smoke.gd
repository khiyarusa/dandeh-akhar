extends SceneTree
## Runtime UI smoke test. Run with:
##   godot --headless --path . --script res://tests/ui_smoke.gd
## Instantiates every screen, exercises data-bound lists, drives a full test-lane
## race with the simulation and opens the result screen. Exits non-zero on failure.

var fails := 0
var checks := 0
var main_ref: Node
const TEST_SAVE := "user://test_ui_smoke"


func _init() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("  UI FAIL: ", msg)


func _run() -> void:
	await process_frame
	SaveSystem.clear_all(TEST_SAVE)
	var scene: PackedScene = load("res://scenes/main.tscn")
	check(scene != null, "main scene loads")
	if scene == null:
		quit(1)
		return
	var main = scene.instantiate()
	main.set("_save_dir", TEST_SAVE)
	root.add_child(main)
	main_ref = main
	await process_frame
	await process_frame
	check(main.get("_data_ok") == true, "data loaded")
	main.close_modal()
	if main.profile != null:
		main.profile.set_flag("tutorial_seen", true)
	await process_frame
	check(main.current_name == "menu", "starts on menu")
	check(main.current_screen != null, "menu screen built")

	# every screen instantiates
	for sname in ["garage", "shop", "tuning", "events", "settings", "about"]:
		main.show_screen(sname, {}, false)
		await process_frame
		await process_frame
		check(main.current_name == sname, "screen %s active" % sname)
		check(main.current_screen != null, "screen %s built" % sname)
		check(main.current_screen.get_child_count() > 0, "screen %s has content" % sname)

	# shop: walk every category and every part detail
	main.show_screen("shop", {}, false)
	await process_frame
	var shop = main.current_screen
	for cat in GameData.categories:
		var cat_id: String = str(cat["id"])
		for pid in GameData.category_parts(cat_id):
			shop._refresh(cat_id, pid)
			check(shop.get_child_count() > 0, "shop detail builds for %s" % pid)
	await process_frame
	check(GameData.category_parts("turbo").size() >= 3, "turbo category populated")

	# events: switch series (rookie), select each event card
	main.show_screen("events", {}, false)
	await process_frame
	var ev = main.current_screen
	for eid in GameData.series_events("rookie"):
		ev._refresh("rookie", eid)
		check(ev._event == eid, "event selected %s" % eid)
	await process_frame

	# garage: inspect all systems and paint swatches
	main.show_screen("garage", {}, false)
	await process_frame
	var gar = main.current_screen
	for sys in ["engine", "gearbox", "tires", "body"]:
		gar._refresh(sys)
		await process_frame
		check(gar._sys == sys, "garage system %s" % sys)
	gar._paint_clicked("teal")
	await process_frame
	check(main.profile.paint(main.profile.selected_car()) == "teal", "paint applied from garage")
	gar._repair_all()
	await process_frame
	check(main.profile.repair_all_cost(main.profile.selected_car()) == 0, "repair all from garage")
	check(main.profile.currency() < 1500, "repair charged currency")

	# tuning: move sliders, check live recompute
	main.show_screen("tuning", {}, false)
	await process_frame
	var tun = main.current_screen
	var fd_slider = tun._sliders["final_drive"]
	fd_slider.value = 4.5
	await process_frame
	check(absf(float(main.profile.tuning(main.profile.selected_car())["final_drive"]) - 4.5) < 0.001, "tuning slider updates profile")
	check(tun._summary.has("quarter_et_s"), "tuning summary computed")

	# modal + toast
	main.show_modal("تست", "متن تست", [{"text": "باشه", "style": "accent"}])
	await process_frame
	check(main._modal != null, "modal opens")
	main.close_modal()
	main.toast("سلام")
	await process_frame
	check(main._toast.visible, "toast shows")

	# full test-lane race driven synchronously with auto-shift + launch assist
	main.profile.set_setting("auto_shift", true)
	main.profile.set_setting("auto_launch", true)
	main.start_race({"test": true})
	await process_frame
	await process_frame
	check(main.current_name == "race", "race screen active")
	var race = main.current_screen
	check(race != null and race._psim != null, "race simulation created")
	race._slider.value = 1.0
	var guard := 0
	var finished_ok := false
	while guard < 4000 and main.current_name == "race":
		race._process(0.02)
		guard += 1
		if race._phase == "finish":
			finished_ok = true
	await process_frame
	await process_frame
	check(finished_ok, "test-lane race reached finish phase")
	check(main.current_name == "result", "result screen opens after race")
	check(main.current_screen != null, "result screen built")
	if main.current_screen != null and main.current_screen.get("params") != null:
		var res: Dictionary = main.current_screen.params
		check(bool(res.get("test", false)), "result is flagged test")
		check(float(res.get("time", 0.0)) > 3.0 and float(res.get("time", 0.0)) < 40.0, "result time plausible (%.2f)" % float(res.get("time", 0.0)))
		check(str(res.get("why_key", "")) != "", "why key present")
	await process_frame
	# save survived the race
	var saved: Dictionary = SaveSystem.load_profile(TEST_SAVE)
	check(str(saved.get("status", "")) == "ok", "test save status ok after race")
	check(int(saved["profile"]["stats"]["test_runs"]) == 1, "test run persisted")

	# event race against the local AI (opponent path, payout, result)
	main.profile.add_currency(1500)
	main.profile.apply_race_result({"event_id": "rookie_01", "win": true, "time": 12.9, "trap_speed": 120.0})
	main.save_game()
	check(main.profile.event_unlocked("rookie_02"), "rookie_02 unlocked for event race test")
	check(main.profile.start_event("rookie_02"), "event race entry accepted")
	main.save_game()
	main.start_race({"event_id": "rookie_02", "test": false, "series": "rookie"})
	await process_frame
	await process_frame
	check(main.current_name == "race", "event race screen active")
	var erace = main.current_screen
	check(erace != null and erace._osim != null, "event race has an opponent simulation")
	if erace != null:
		erace._slider.value = 1.0
		var guard2 := 0
		while guard2 < 5000 and main.current_name == "race":
			erace._process(0.02)
			guard2 += 1
	await process_frame
	await process_frame
	check(main.current_name == "result", "result screen opens after event race")
	if main.current_screen != null and main.current_screen.get("params") != null and main.current_name == "result":
		var eres: Dictionary = main.current_screen.params
		check(not bool(eres.get("test", true)), "event result is not test")
		check(float(eres.get("opp_time", 0.0)) > 5.0, "opponent ET present (%.2f)" % float(eres.get("opp_time", 0.0)))
		var epay: Dictionary = eres.get("payout", {})
		check(epay.has("reward") and epay.has("total"), "event payout present")
		check(int(main.profile.event_state("rookie_02")["attempts"]) == 1, "event attempt recorded once")
		check(int(main.profile.event_state("rookie_02")["wins"]) == (1 if bool(eres.get("win", false)) else 0), "event win recorded iff player won")
	await process_frame

	# aspect scaling sanity: stage stays inside viewport at 16:9, 20:9, 4:3
	for vs in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(960, 720)]:
		root.size = vs
		await process_frame
		main._layout_stage()
		var vp: Vector2 = main.get_viewport_rect().size
		var sc: float = float(main.stage.scale.x)
		var pos: Vector2 = main.stage.position
		check(absf(sc - minf(vp.x / 960.0, vp.y / 540.0)) < 0.001, "stage scale fits %s (canvas %s, scale %.3f)" % [str(vs), str(vp), sc])
		check(pos.x >= -0.5 and pos.y >= -0.5, "stage origin inside viewport %s" % str(vs))
		check(pos.x + 960.0 * sc <= vp.x + 0.5 and pos.y + 540.0 * sc <= vp.y + 0.5, "stage fits viewport %s" % str(vs))

	# localization & glyph coverage
	check(GameData.missing_keys.is_empty(), "no missing localization keys during UI run: %s" % str(GameData.missing_keys))
	var glyph_fonts: Array = []
	for fp in ["res://assets/fonts/Vazirmatn-Regular.ttf", "res://assets/fonts/Vazirmatn-SemiBold.ttf", "res://assets/fonts/Vazirmatn-Bold.ttf"]:
		glyph_fonts.append(load(fp))
	var missing_glyphs: Array = []
	for k in GameData.loc.keys():
		var sv: String = str(GameData.loc[k])
		for i in sv.length():
			var cp := sv.unicode_at(i)
			if cp < 32 or cp == 0x200E or cp == 0x200F or (cp >= 0x202A and cp <= 0x202E) or (cp >= 0x2066 and cp <= 0x2069):
				continue
			for f in glyph_fonts:
				if not f.has_char(cp):
					var tag := "U+%04X in %s" % [cp, k]
					if not missing_glyphs.has(tag):
						missing_glyphs.append(tag)
					break
	check(missing_glyphs.is_empty(), "Vazirmatn covers every player-facing glyph: %s" % str(missing_glyphs.slice(0, 6)))
	await process_frame
	SaveSystem.clear_all(TEST_SAVE)
	print("UI smoke: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
