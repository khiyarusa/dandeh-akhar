extends SceneTree
## Headless layout audit: builds every screen and state, then checks that no
## visible control leaves the 960x540 stage and that top-level blocks of a
## screen never overlap each other. Complements ui_smoke.gd (which checks that
## screens build and flows work). Run with:
##   godot --headless --path . --script res://tests/layout_audit.gd

const TEST_SAVE := "user://test_layout_audit"
const STAGE := Rect2(0, 0, 960, 540)
var fails := 0
var checks := 0
var main: Node


func _init() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("  LAYOUT FAIL: ", msg)


func _prepare_profile() -> void:
	SaveSystem.clear_all(TEST_SAVE)
	main.profile = GameProfile.new(GameProfile.new_profile())
	main.profile.set_flag("tutorial_seen", true)
	main.profile.add_currency(9000)
	var p: GameProfile = main.profile
	p.repair_system("coupe_01", "engine")
	p.repair_system("coupe_01", "gearbox")
	for pid in ["tire_street", "wheels_forged", "body_aero_kit", "body_rear_wing", "cos_stripes", "engine_cam",
			"intake_cai", "intake_injectors", "exhaust_catback", "drive_shifter", "ecu_piggyback",
			"turbo_small", "turbo_intercooler"]:
		if p.buy_part(pid):
			p.install_part(pid, "coupe_01")
	p.set_paint("coupe_01", "teal")
	p.apply_race_result({"event_id": "rookie_01", "win": true, "time": 13.42, "trap_speed": 118.0})
	p.apply_race_result({"event_id": "rookie_02", "win": true, "time": 13.18, "trap_speed": 121.0})
	main.save_game()
	main.refresh_header()


func _run() -> void:
	await process_frame
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	main.set("_save_dir", TEST_SAVE)
	root.add_child(main)
	await process_frame
	await process_frame
	main.close_modal()
	_prepare_profile()
	await process_frame

	# content screens
	for sname in ["menu", "garage", "shop", "tuning", "events", "settings", "about"]:
		main.show_screen(sname, {}, false)
		await process_frame
		await process_frame
		await _audit(sname)

	# garage: every inspected system
	for sys in ["engine", "gearbox", "tires", "body"]:
		main.show_screen("garage", {"sys": sys}, false)
		await process_frame
		await process_frame
		await _audit("garage:" + sys)

	# shop: every category and every part detail
	for cat in GameData.categories:
		var cid: String = str(cat["id"])
		var pids: Array = GameData.category_parts(cid)
		var sel: String = str(pids[0]) if pids.size() > 0 else ""
		main.show_screen("shop", {"cat": cid, "part": sel}, false)
		await process_frame
		await process_frame
		await _audit("shop:" + cid)
		for pid in pids:
			main.current_screen._refresh(cid, str(pid))
			await process_frame
			await _audit("shop:%s/%s" % [cid, str(pid)])

	# events: every unlocked/visible event card per series
	for sid in GameData.series_list:
		main.show_screen("events", {"series": sid}, false)
		await process_frame
		await process_frame
		await _audit("events:" + str(sid))
		for eid in GameData.series_events(sid):
			main.current_screen._refresh(str(sid), str(eid))
			await process_frame
			await _audit("events:%s/%s" % [str(sid), str(eid)])

	# race: countdown and mid-race (test lane, no opponent)
	main.start_race({"test": true})
	await process_frame
	await process_frame
	await _audit("race:countdown")
	var race = main.current_screen
	race._slider.value = 1.0
	for i in 20:
		race._process(0.05)
	await process_frame
	await _audit("race:mid")

	# results: win, lose, test
	for case in [
		{"test": true, "win": false, "event_id": "", "series": "", "time": 12.21, "distance_m": 402, "new_best": true,
			"launch_quality": "perfect", "reaction": 0.0, "trap_speed": 55.0, "why_key": "why_clean", "why_args": [], "payout": {"new_best": true}},
		{"test": false, "win": true, "event_id": "rookie_03", "series": "rookie", "time": 12.21, "opp_time": 13.83, "distance_m": 402,
			"new_best": true, "launch_quality": "perfect", "reaction": 0.0, "trap_speed": 55.0, "why_key": "why_clean", "why_args": [],
			"payout": {"reward": 320, "entry_fee": 0, "total": 320, "new_best": true, "first_win": true, "series_bonus": 450}},
		{"test": false, "win": false, "event_id": "rookie_02", "series": "rookie", "time": 13.9, "opp_time": 13.1, "distance_m": 402,
			"new_best": false, "launch_quality": "spin", "reaction": 0.32, "trap_speed": 50.0, "why_key": "why_clean", "why_args": [],
			"payout": {"reward": 0, "entry_fee": 250, "total": -250, "new_best": false, "first_win": false}},
	]:
		main.open_result(case)
		await process_frame
		await process_frame
		await _audit("result:%s" % ("test" if case["test"] else ("win" if case["win"] else "lose")))

	SaveSystem.clear_all(TEST_SAVE)
	print("Layout audit: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)


func _audit(label: String) -> void:
	var head: Control = main.stage
	var bad_bounds: Array = []
	_walk_bounds(head, bad_bounds)
	for b in bad_bounds:
		check(false, "%s: control outside stage: %s" % [label, str(b)])

	# top-level block overlap (screens and header are audited separately)
	var host: Control = main.current_screen if main.current_screen != null else head
	if main.current_name != "race":
		await _audit_blocks(label, host)
	check(bad_bounds.is_empty(), "%s bounds ok (%d)" % [label, bad_bounds.size()])


func _to_stage(r: Rect2) -> Rect2:
	var inv: Transform2D = main.stage.get_global_transform().affine_inverse()
	var p0: Vector2 = inv * r.position
	var p1: Vector2 = inv * r.end
	return Rect2(p0, p1 - p0)


func _walk_bounds(node: Node, out: Array) -> void:
	if node is Control:
		var c := node as Control
		if not c.is_visible_in_tree():
			return
		# cars are allowed to slide partly off-screen in the race
		if c is CarView:
			return
		var r := _to_stage(c.get_global_rect())
		if r.size.x > 0.5 and r.size.y > 0.5:
			if r.position.x < STAGE.position.x - 1.0 or r.position.y < STAGE.position.y - 1.0 \
					or r.end.x > STAGE.end.x + 1.0 or r.end.y > STAGE.end.y + 1.0:
				var nm := c.name
				if nm == "":
					nm = c.get_class()
				out.append("%s %s rect=%s" % [c.get_class(), nm, str(r)])
	for ch in node.get_children():
		_walk_bounds(ch, out)


func _audit_blocks(label: String, host: Control) -> void:
	var blocks: Array = []
	for ch in host.get_children():
		if ch is Control and (ch as Control).visible and not (ch is CarView):
			var c := ch as Control
			if not (c is Button or c is Panel or c is PanelContainer):
				continue
			var r := _to_stage(c.get_global_rect())
			if r.size.x >= 90.0 and r.size.y >= 26.0:
				blocks.append({"name": "%s@%s" % [c.get_class(), str(c.name)], "rect": r})
	for i in blocks.size():
		for j in range(i + 1, blocks.size()):
			var inter: Rect2 = (blocks[i]["rect"] as Rect2).intersection(blocks[j]["rect"] as Rect2)
			var area := inter.size.x * inter.size.y
			if area > 16.0:
				check(false, "%s: blocks overlap: %s %s vs %s %s" % [label, str(blocks[i]["name"]), str(blocks[i]["rect"]), str(blocks[j]["name"]), str(blocks[j]["rect"])])
	await process_frame
