extends SceneTree
## Headless test harness for Dandeh Akhar. Run with:
##   godot --headless --path . --script res://tests/test_runner.gd

var passed := 0
var failed := 0
var current := ""
var failures: Array = []


func _init() -> void:
	if not GameData.load_all(true):
		print("FATAL: data load failed: ", GameData.load_error)
		quit(1)
		return
	run_all()
	print("")
	print("Dandeh Akhar tests: %d passed, %d failed" % [passed, failed])
	for f in failures:
		print("  FAILED: ", f)
	quit(0 if failed == 0 else 1)


func suite(name: String) -> void:
	current = name
	print("== " + name)


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append("[%s] %s" % [current, msg])
		print("  FAIL [%s] %s" % [current, msg])


func near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func zero_cond() -> Dictionary:
	return {"engine": 0.0, "gearbox": 0.0, "tires": 0.0, "body": 0.0}


func cfg_for(car_id: String = "coupe_01", installed: Array = [], tuning: Dictionary = {}, cond: Dictionary = {}, distance_m: float = 402.0) -> Dictionary:
	return BuildCalc.derive(car_id, installed, tuning, cond if not cond.is_empty() else zero_cond(), distance_m)


func run_sim(cfg: Dictionary, distance_m: float = 402.0, frame_dt: float = 1.0 / 60.0, auto: bool = true, reaction: float = 0.0, launch_rpm_value: float = -1.0, quality: String = "perfect", throttle: float = 1.0, max_time: float = 70.0) -> Dictionary:
	var c := cfg.duplicate(true)
	c["race_distance_m"] = distance_m
	var sim := DragSim.new(c, GameData.balance)
	sim.race_distance_m = distance_m
	sim.auto_shift = auto
	sim.auto_shift_frac = float(GameData.balance.get("sim", {}).get("shift", {}).get("auto_frac", 0.955))
	sim.auto_shift_jitter = 0.0
	sim.auto_shift_seed = 0
	var lr := launch_rpm_value
	if lr < 0.0:
		lr = float(cfg.get("launch_rpm", 3300.0))
	sim.start(reaction, lr, quality)
	var elapsed := 0.0
	while not sim.finished and elapsed < max_time:
		sim.advance(frame_dt, throttle)
		elapsed += frame_dt
	return {"sim": sim, "result": sim.result_dict(), "elapsed": elapsed}


func run_all() -> void:
	test_data()
	test_determinism_and_sim()
	test_save()
	test_economy()
	test_integration()
	test_static_checks()
	test_localization()
	# UI smoke is added by the UI milestone (tests/test_ui.gd)
	if ResourceLoader.exists("res://tests/test_ui.gd"):
		var ui_script = load("res://tests/test_ui.gd")
		if ui_script != null:
			var ui = ui_script.new()
			ui.run(self)
			ui.free()


# ---------------------------------------------------------------- data
func test_data() -> void:
	suite("data")
	check(GameData.cars.size() == 3, "three car bodies")
	check(GameData.parts.size() >= 24 and GameData.parts.size() <= 32, "part catalog 24..32 (got %d)" % GameData.parts.size())
	check(GameData.events.size() >= 10 and GameData.events.size() <= 15, "10..15 events")
	check(GameData.series.size() == 3, "three series")
	check(GameData.opponents.size() == GameData.events.size(), "one opponent per event")
	check(GameData.categories.size() == 12, "12 part categories")
	var cats := {}
	for c in GameData.categories:
		cats[c["id"]] = true
	for pid in GameData.part_order:
		var p: Dictionary = GameData.parts[pid]
		check(cats.has(p["category"]), "part %s has known category" % pid)
		for k in ["id", "name_key", "desc_key", "tradeoff_key", "price", "rarity", "icon", "modifiers"]:
			check(p.has(k), "part %s has field %s" % [pid, k])
		check(GameData.has_key(p["name_key"]), "name key for %s" % pid)
		check(GameData.has_key(p["desc_key"]), "desc key for %s" % pid)
		check(GameData.has_key(p["tradeoff_key"]), "tradeoff key for %s" % pid)
		for pre in p["prerequisites"] + p["requires_any"] + p["conflicts"]:
			check(GameData.parts.has(pre), "part %s references known part %s" % [pid, pre])
		# every part must have a visual or mechanical effect
		check(p["modifiers"].size() > 0 or p["visual_layer"] != "" or p["paint_id"] != "", "part %s has an effect" % pid)
	for eid in GameData.event_order:
		var e: Dictionary = GameData.events[eid]
		check(GameData.opponents.has(e["opponent"]), "event %s opponent exists" % eid)
		check(GameData.series.has(e["series"]), "event %s series exists" % eid)
		check(GameData.has_key(e["name_key"]) and GameData.has_key(e["desc_key"]), "event %s strings" % eid)
		if e["requires"] != "":
			check(GameData.events.has(e["requires"]), "event %s requires known event" % eid)
	for oid in GameData.opponents.keys():
		var o: Dictionary = GameData.opponents[oid]
		check(GameData.cars.has(o["car_id"]), "opponent %s car exists" % oid)
		for pid in o["parts"]:
			check(GameData.parts.has(pid), "opponent %s part %s exists" % [oid, pid])
		check(GameData.has_key(o["name_key"]) and GameData.has_key(o["desc_key"]), "opponent %s strings" % oid)
	for cid in GameData.car_order:
		var c: Dictionary = GameData.cars[cid]
		check(GameData.has_key(c["name_key"]) and GameData.has_key(c["desc_key"]), "car %s strings" % cid)
		check(c["engine"]["torque_curve"].size() >= 4, "car %s torque curve" % cid)


# ---------------------------------------------------------------- simulation
func test_determinism_and_sim() -> void:
	suite("determinism")
	var cfg := cfg_for("coupe_01")
	var a := run_sim(cfg, 402.0, 1.0 / 30.0)
	var b := run_sim(cfg, 402.0, 1.0 / 60.0)
	var c := run_sim(cfg, 402.0, 1.0 / 120.0)
	var a2 := run_sim(cfg, 402.0, 1.0 / 30.0)
	check(a["result"]["finished"] and b["result"]["finished"] and c["result"]["finished"], "runs finish")
	check(near(a["result"]["time"], b["result"]["time"], 0.0005), "30 vs 60 fps same ET (%.5f vs %.5f)" % [a["result"]["time"], b["result"]["time"]])
	check(near(b["result"]["time"], c["result"]["time"], 0.0005), "60 vs 120 fps same ET (%.5f vs %.5f)" % [b["result"]["time"], c["result"]["time"]])
	check(near(a["result"]["trap_speed"], c["result"]["trap_speed"], 0.002), "same trap speed across frame rates")
	check(a["result"]["time"] == a2["result"]["time"], "identical repeat run is bit-identical")
	check(near(float(a["sim"].distance), 402.0, 0.01), "finish distance is reached")

	suite("simulation physics")
	var stock_sum := BuildCalc.summary("coupe_01", [], {}, zero_cond())
	check(stock_sum["peak_power_hp"] > 90.0 and stock_sum["peak_power_hp"] < 240.0, "stock power plausible (%.1f hp)" % stock_sum["peak_power_hp"])
	check(stock_sum["quarter_et_s"] > 9.0 and stock_sum["quarter_et_s"] < 24.0, "stock quarter plausible (%.2f s)" % stock_sum["quarter_et_s"])
	check(stock_sum["zero_hundred_s"] > 3.5 and stock_sum["zero_hundred_s"] < 12.0, "stock 0-100 plausible (%.2f s)" % stock_sum["zero_hundred_s"])
	check(stock_sum["top_speed_kmh"] > 140.0 and stock_sum["top_speed_kmh"] < 320.0, "stock top speed plausible (%.0f)" % stock_sum["top_speed_kmh"])

	var perfect := run_sim(cfg, 402.0, 1.0 / 60.0, true, 0.0, float(cfg["launch_rpm"]), "perfect")
	var bog := run_sim(cfg, 402.0, 1.0 / 60.0, true, 0.0, float(cfg["launch_rpm"]) - float(cfg["launch_window_rpm"]) - 250.0, "bog")
	var spin := run_sim(cfg, 402.0, 1.0 / 60.0, true, 0.0, float(cfg["launch_rpm"]) + float(cfg["launch_window_rpm"]) + 600.0, "spin")
	check(float(bog["result"]["time"]) > float(perfect["result"]["time"]) + 0.05, "bad launch (bog) is slower")
	check(float(spin["result"]["time"]) > float(perfect["result"]["time"]) + 0.05, "bad launch (wheelspin) is slower")
	check(float(bog["result"]["bog_time"]) > 0.3, "bog time recorded")
	check(float(spin["result"]["wheelspin_time"]) > 0.3, "wheelspin time recorded")
	check(BuildCalc.launch_quality(cfg, float(cfg["launch_rpm"])) == "perfect", "launch quality perfect in window")
	check(BuildCalc.launch_quality(cfg, float(cfg["launch_rpm"]) + float(cfg["launch_window_rpm"]) + 10.0) == "spin", "launch quality spin above window")
	check(BuildCalc.launch_quality(cfg, float(cfg["launch_rpm"]) - float(cfg["launch_window_rpm"]) - 10.0) == "bog", "launch quality bog below window")

	# reaction delay costs time
	var slow_react := run_sim(cfg, 402.0, 1.0 / 60.0, true, 0.35, -1.0, "perfect")
	check(float(slow_react["result"]["time"]) > float(perfect["result"]["time"]) + 0.3, "reaction delay is included in ET")
	check(near(float(slow_react["result"]["reaction"]), 0.35, 0.02), "reaction recorded")

	# manual early shift
	var sim := DragSim.new(cfg, GameData.balance)
	sim.race_distance_m = 402.0
	sim.auto_shift = false
	sim.start(0.0, float(cfg["launch_rpm"]), "perfect")
	var t_el := 0.0
	var shifted := false
	while not sim.finished and t_el < 40.0:
		if not shifted and t_el >= 0.45:
			sim.request_shift_up()
			shifted = true
		sim.advance(1.0 / 60.0, 1.0)
		t_el += 1.0 / 60.0
	check(int(sim.early_shifts) >= 1, "early manual shift detected (%d)" % int(sim.early_shifts))
	check(float(sim.early_penalty_time) > 0.0, "early shift penalty time recorded")

	# manual over-rev: hold first gear until limiter, then shift
	var sim2 := DragSim.new(cfg, GameData.balance)
	sim2.race_distance_m = 402.0
	sim2.auto_shift = false
	sim2.start(0.0, float(cfg["launch_rpm"]), "perfect")
	var t2 := 0.0
	var did := false
	while not sim2.finished and t2 < 40.0:
		if not did and sim2.t >= 3.2:
			sim2.request_shift_up()
			did = true
		sim2.advance(1.0 / 60.0, 1.0)
		t2 += 1.0 / 60.0
	check(int(sim2.overrev_events) >= 1, "over-rev shift detected")

	# parts increase performance
	var turbo_inst := ["intake_cai", "intake_injectors", "engine_pistons", "turbo_big", "turbo_intercooler", "exhaust_headers", "exhaust_downpipe", "cooling_radiator", "cooling_oil"]
	var turbo_sum := BuildCalc.summary("coupe_01", turbo_inst, {"boost": 1.0}, zero_cond())
	check(turbo_sum["peak_power_hp"] > stock_sum["peak_power_hp"] * 1.5, "big turbo more than 1.5x power (%.0f vs %.0f)" % [turbo_sum["peak_power_hp"], stock_sum["peak_power_hp"]])
	check(turbo_sum["quarter_et_s"] < stock_sum["quarter_et_s"] - 1.0, "big turbo quarter-mile is faster by >1s (%.2f vs %.2f)" % [turbo_sum["quarter_et_s"], stock_sum["quarter_et_s"]])
	check(turbo_sum["quarter_trap_kmh"] > stock_sum["quarter_trap_kmh"] + 10.0, "big turbo trap speed higher")

	# wear slows the car
	var worn := {"engine": 85.0, "gearbox": 80.0, "tires": 85.0, "body": 85.0}
	var worn_sum := BuildCalc.summary("coupe_01", [], {}, worn)
	check(worn_sum["quarter_et_s"] > stock_sum["quarter_et_s"] + 0.2, "heavy wear costs ET (%.2f vs %.2f)" % [worn_sum["quarter_et_s"], stock_sum["quarter_et_s"]])
	check(worn_sum["peak_power_hp"] < stock_sum["peak_power_hp"], "wear lowers power")
	check(worn_sum["grip"] < stock_sum["grip"], "wear lowers grip")

	# tuning matters
	var short_fd := BuildCalc.summary("coupe_01", [], {"final_drive": 4.7}, zero_cond())
	var long_fd := BuildCalc.summary("coupe_01", [], {"final_drive": 3.3}, zero_cond())
	check(absf(short_fd["quarter_et_s"] - long_fd["quarter_et_s"]) > 0.05, "final drive changes ET")
	check(float(short_fd["quarter_trap_kmh"]) < float(long_fd["quarter_trap_kmh"]), "shorter final drive trades trap speed for acceleration")
	check(float(short_fd["zero_hundred_s"]) < float(long_fd["zero_hundred_s"]), "shorter final drive is quicker to 100")
	var low_p := BuildCalc.summary("coupe_01", [], {"tire_pressure": 0.85}, zero_cond())
	var high_p := BuildCalc.summary("coupe_01", [], {"tire_pressure": 1.15}, zero_cond())
	check(low_p["grip"] > high_p["grip"], "lower tire pressure gives more grip")
	check(absf(low_p["quarter_et_s"] - high_p["quarter_et_s"]) > 0.02, "tire pressure changes ET")

	# heat: sustained boost with no cooling should trigger a penalty
	var hot_cfg := cfg_for("coupe_01", ["intake_injectors", "turbo_big", "turbo_intercooler"], {"boost": 1.0})
	var hot := run_sim(hot_cfg, 804.0, 1.0 / 60.0)
	check(float(hot["result"]["top_rpm"]) <= float(hot_cfg["max_rpm"]) + 1.0, "rev limiter respected")
	check(float(hot["result"]["time"]) > 0.0, "long run finishes")

	# every car and every event opponent can finish its distance
	for eid in GameData.event_order:
		var ev: Dictionary = GameData.events[eid]
		var opp: Dictionary = GameData.opponents[ev["opponent"]]
		var ocfg := BuildCalc.derive(opp["car_id"], opp["parts"], opp["tuning"], zero_cond(), float(ev["distance_m"]))
		var setup := BuildCalc.ai_sim_setup(ocfg, opp["ai"], float(ev["distance_m"]))
		var osim: DragSim = setup["sim"]
		var guard := 0
		while not osim.finished and guard < 60 * 90:
			osim.advance(1.0 / 60.0, 1.0)
			guard += 1
		check(osim.finished and osim.finish_time > 2.0 and osim.finish_time < 60.0, "opponent %s finishes event %s (%.2fs)" % [opp["id"], eid, osim.finish_time])


# ---------------------------------------------------------------- save
func _clean_dir(base: String) -> void:
	var p := SaveSystem.resolve_dir(base)
	if DirAccess.dir_exists_absolute(p):
		for n in [SaveSystem.SAVE_NAME, SaveSystem.BAK_NAME, SaveSystem.TMP_NAME, SaveSystem.CORRUPT_NAME]:
			var f := p.path_join(n)
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(f)


func test_save() -> void:
	suite("save")
	var base := "user://test_save_dir"
	_clean_dir(base)
	var loaded := SaveSystem.load_profile(base)
	check(loaded["status"] == "new" and bool(loaded["ok"]), "missing save starts fresh")
	check(int(loaded["profile"]["currency"]) == int(GameData.balance["economy"]["starting_currency"]), "starting currency")

	var prof := GameProfile.new(loaded["profile"])
	prof.add_currency(123)
	check(prof.buy_part("tire_street"), "buy part before save")
	check(prof.install_part("tire_street", "coupe_01"), "install part before save")
	prof.set_tuning("coupe_01", "final_drive", 4.25)
	prof.set_setting("auto_shift", true)
	var save_res := SaveSystem.save_profile(prof.to_dict(), base)
	check(bool(save_res["ok"]), "save succeeds")
	var re := SaveSystem.load_profile(base)
	check(re["status"] == "ok" and bool(re["ok"]), "roundtrip status ok")
	var p2 := GameProfile.new(re["profile"])
	check(p2.currency() == prof.currency(), "currency roundtrip")
	check(p2.has_installed("tire_street"), "installed part roundtrip")
	check(near(float(p2.tuning("coupe_01")["final_drive"]), 4.25, 0.0001), "tuning roundtrip")
	check(p2.setting("auto_shift"), "setting roundtrip")

	# migration from a legacy v1 profile
	_clean_dir(base)
	var legacy := {"version": 1, "currency": 777, "selected_car": "coupe_01", "owned_cars": {"coupe_01": true}, "parts": ["tire_street"], "car_condition": {"engine": 50, "gearbox": 10, "tires": 20, "body": 5}}
	var sf := FileAccess.open(SaveSystem.save_path(base), FileAccess.WRITE)
	sf.store_string(JSON.stringify(legacy))
	sf.close()
	var mig := SaveSystem.load_profile(base)
	check(mig["status"] == "ok" and int(mig["profile"]["version"]) == GameProfile.CURRENT_VERSION, "v1 save migrates to current version")
	check(mig["profile"]["owned_parts"].has("tire_street"), "legacy parts become owned_parts")
	check(mig["profile"]["owned_parts"].size() == 1, "no duplicate legacy parts")
	check(near(float(mig["profile"]["condition"]["coupe_01"]["engine"]), 50.0, 0.01), "legacy condition migrated")
	check(mig["profile"].has("settings") and mig["profile"]["settings"].has("auto_shift"), "defaults filled during migration")

	# truncated save, no backup: fresh start + preserved corrupt file
	_clean_dir(base)
	var a := GameProfile.new(GameProfile.new_profile())
	a.add_currency(55)
	SaveSystem.save_profile(a.to_dict(), base)
	var sp := SaveSystem.save_path(base)
	var f := FileAccess.open(sp, FileAccess.WRITE)
	f.store_string("{\"version\": 3, \"currency\": 12")  # truncated JSON
	f.close()
	var rec := SaveSystem.load_profile(base)
	check(rec["status"] == "corrupt", "truncated save is reported as corrupt (got %s)" % rec["status"])
	check(FileAccess.file_exists(SaveSystem.resolve_dir(base).path_join(SaveSystem.CORRUPT_NAME)), "corrupt save is preserved")
	var cf := FileAccess.open(SaveSystem.resolve_dir(base).path_join(SaveSystem.CORRUPT_NAME), FileAccess.READ)
	check(cf != null and cf.get_as_text().begins_with("{\"version\": 3, \"currency\": 12"), "corrupt bytes kept intact")
	check(int(rec["profile"]["currency"]) == int(GameData.balance["economy"]["starting_currency"]), "fresh profile after unrecoverable corrupt save")
	check(rec["profile"].has("owned_cars"), "fresh profile is valid")

	# corrupt save + valid backup: recovered from backup, corrupt preserved
	_clean_dir(base)
	var pA := GameProfile.new(GameProfile.new_profile())
	pA.add_currency(111)  # becomes 1500 + 111
	SaveSystem.save_profile(pA.to_dict(), base)
	var pB := GameProfile.new(pA.to_dict())
	pB.add_currency(222)
	SaveSystem.save_profile(pB.to_dict(), base)  # save=bak? save becomes 1833, bak becomes 1611
	var bf := FileAccess.open(sp, FileAccess.WRITE)
	bf.store_string("not json at all {{{")
	bf.close()
	var rec2 := SaveSystem.load_profile(base)
	check(rec2["status"] == "recovered_backup" and bool(rec2["ok"]), "backup recovery triggered (got %s)" % rec2["status"])
	check(int(rec2["profile"]["currency"]) == int(pA.currency()), "recovered profile is the previous save (got %d expected %d)" % [int(rec2["profile"]["currency"]), int(pA.currency())])
	check(FileAccess.file_exists(SaveSystem.resolve_dir(base).path_join(SaveSystem.CORRUPT_NAME)), "corrupt file preserved on backup recovery")
	var after := SaveSystem.load_profile(base)
	check(after["status"] == "ok", "restored save loads cleanly afterwards")

	# corrupt backup too -> fresh, corrupt preserved, no silent erase
	_clean_dir(base)
	SaveSystem.save_profile(pA.to_dict(), base)
	SaveSystem.save_profile(pB.to_dict(), base)
	var sp2 := SaveSystem.save_path(base)
	var bp2 := SaveSystem.resolve_dir(base).path_join(SaveSystem.BAK_NAME)
	for path in [sp2, bp2]:
		var ff := FileAccess.open(path, FileAccess.WRITE)
		ff.store_string("garbage")
		ff.close()
	var rec3 := SaveSystem.load_profile(base)
	check(rec3["status"] == "corrupt", "both corrupt -> fresh with corrupt status")
	check(FileAccess.file_exists(SaveSystem.resolve_dir(base).path_join(SaveSystem.CORRUPT_NAME)), "corrupt copy still exists when both files are bad")

	# unwritable destination: save fails cleanly and leaves the old save intact
	_clean_dir(base)
	SaveSystem.save_profile(pA.to_dict(), base)
	var blocked_root := SaveSystem.resolve_dir("user://test_block_dir")
	if DirAccess.dir_exists_absolute(blocked_root):
		DirAccess.remove_absolute(blocked_root)
	var blocker := FileAccess.open(blocked_root, FileAccess.WRITE)
	blocker.store_string("i am a file, not a directory")
	blocker.close()
	var fail_res := SaveSystem.save_profile(pB.to_dict(), blocked_root)
	check(not bool(fail_res["ok"]), "save to unwritable destination reports failure")
	check(str(fail_res.get("error", "")) != "", "failure carries an error message")
	DirAccess.remove_absolute(blocked_root)
	var still := SaveSystem.load_profile(base)
	check(still["status"] == "ok", "previous save still readable after failed save elsewhere")
	_clean_dir(base)


# ---------------------------------------------------------------- economy
func test_economy() -> void:
	suite("economy")
	var prof := GameProfile.new(GameProfile.new_profile())
	check(prof.currency() == 1500, "starting currency 1500")
	check(prof.owns_car("coupe_01") and prof.selected_car() == "coupe_01", "starter car owned and selected")
	check(prof.condition("coupe_01")["engine"] > 0.0, "starter car needs restoration")
	check(prof.tuning("coupe_01")["final_drive"] > 3.0, "starter tuning present")

	# free removal, refund-free
	var c0 := prof.currency()
	check(prof.buy_part("tire_street"), "buy tire_street")
	check(prof.currency() == c0 - int(GameData.parts["tire_street"]["price"]), "price deducted exactly")
	check(not prof.buy_part("tire_street"), "cannot buy owned part twice")
	check(prof.install_part("tire_street", "coupe_01"), "install owned part")
	check(not prof.install_part("tire_street", "coupe_01"), "cannot install same part twice")
	var c1 := prof.currency()
	check(prof.uninstall_part("tire_street", "coupe_01"), "uninstall part")
	check(prof.currency() == c1, "removal is refund-free (no currency change)")
	check(prof.owns_part("tire_street"), "removed part stays owned")
	check(prof.install_part("tire_street", "coupe_01"), "reinstall removed part")

	# tire upgrades replace the fitted set (conflict), prerequisites are tested with ECU
	check(prof.buy_part("tire_semi_slick"), "buy semi-slick")
	var blk := prof.install_block_reason("tire_semi_slick", "coupe_01")
	check(blk["code"] == "conflict" and blk["names"].has("tire_street"), "semi-slick conflicts with fitted street tires (got %s)" % blk["code"])
	check(prof.uninstall_part("tire_street", "coupe_01"), "remove street tire")
	check(prof.install_part("tire_semi_slick", "coupe_01"), "semi-slick installs after removing street tire")
	check(prof.install_block_reason("tire_street", "coupe_01")["code"] == "conflict", "street tire conflicts with fitted semi-slick")
	check(prof.install_block_reason("tire_drag_radial", "coupe_01")["code"] == "not_owned", "unowned part blocked")
	prof.add_currency(3000)
	check(prof.buy_part("ecu_standalone"), "buy standalone ECU")
	blk = prof.install_block_reason("ecu_standalone", "coupe_01")
	check(blk["code"] == "prereq" and blk["names"].has("ecu_piggyback"), "standalone ECU requires piggyback")
	check(prof.buy_part("ecu_piggyback") and prof.install_part("ecu_piggyback", "coupe_01"), "install piggyback")
	check(prof.install_part("ecu_standalone", "coupe_01"), "standalone ECU installs after prerequisite")

	# insufficient funds
	var broke := GameProfile.new(GameProfile.new_profile())
	broke.data["currency"] = 10
	check(not broke.buy_part("engine_cam"), "cannot buy with insufficient funds")
	check(broke.currency() == 10, "failed purchase leaves currency unchanged")

	# conflicts + requires_any with a rich profile
	var rich := GameProfile.new(GameProfile.new_profile())
	rich.add_currency(50000)
	for pid in ["intake_cai", "intake_injectors", "engine_pistons", "turbo_intercooler", "turbo_small", "turbo_big", "exhaust_headers", "exhaust_downpipe"]:
		check(rich.buy_part(pid), "rich buys %s" % pid)
	for pid in ["intake_cai", "intake_injectors", "engine_pistons", "turbo_intercooler", "exhaust_headers"]:
		check(rich.install_part(pid, "coupe_01"), "rich installs %s" % pid)
	check(rich.install_block_reason("exhaust_downpipe", "coupe_01")["code"] == "requires_any", "downpipe needs a turbo")
	check(rich.install_part("turbo_small", "coupe_01"), "turbo_small installs")
	check(rich.install_part("exhaust_downpipe", "coupe_01"), "downpipe installs with turbo")
	blk = rich.install_block_reason("turbo_big", "coupe_01")
	check(blk["code"] == "conflict" and blk["names"].has("turbo_small"), "big turbo conflicts with small turbo (got %s)" % blk["code"])
	check(not rich.install_part("turbo_big", "coupe_01"), "conflicting install refused")

	# other car blocking + buying cars
	check(rich.buy_car("hatch_01"), "buy hatch")
	check(rich.owns_car("hatch_01") and rich.selected_car() == "hatch_01", "new car owned and selected")
	check(rich.condition("hatch_01")["engine"] > 0.0, "bought car is a used project")
	var c_before := rich.currency()
	check(rich.buy_car("coupe_01"), "switch back to owned car costs nothing")
	check(rich.currency() == c_before, "selecting owned car is free")
	rich.buy_part("tire_street")
	check(rich.install_part("tire_street", "hatch_01"), "install part on second car")
	# put a shared part on both cars check
	rich.buy_part("drive_shifter")
	check(rich.install_part("drive_shifter", "coupe_01"), "install shifter on coupe")
	blk = rich.install_block_reason("drive_shifter", "hatch_01")
	check(blk["code"] == "other_car", "part installed elsewhere is blocked")
	check(rich.uninstall_part("drive_shifter", "coupe_01"), "uninstall from coupe")
	check(rich.install_part("drive_shifter", "hatch_01"), "move part to hatch after removal")

	var poor := GameProfile.new(GameProfile.new_profile())
	poor.data["currency"] = 0
	check(not poor.buy_car("hatch_01"), "cannot buy car without money")

	# repair
	var rep := GameProfile.new(GameProfile.new_profile())
	var engine_wear := float(rep.condition("coupe_01")["engine"])
	var cost := rep.repair_cost("coupe_01", "engine")
	check(cost == int(ceil(engine_wear * float(GameData.balance["economy"]["repair_cost_per_wear"]["engine"]))), "repair cost formula")
	var before_cur := rep.currency()
	check(rep.repair_system("coupe_01", "engine"), "repair engine")
	check(near(float(rep.condition("coupe_01")["engine"]), 0.0, 0.001), "engine wear reset")
	check(rep.currency() == before_cur - cost, "repair cost deducted")
	check(near(float(rep.condition("coupe_01")["tires"]), float(GameData.balance["worst_start_condition"]["tires"]), 0.001), "other systems untouched")
	var all_cost := rep.repair_all_cost("coupe_01")
	var cur2 := rep.currency()
	check(all_cost > 0 and rep.repair_all("coupe_01"), "repair all works")
	check(rep.currency() == cur2 - all_cost, "repair all cost deducted")
	check(rep.repair_all_cost("coupe_01") == 0, "fully repaired car costs nothing more")
	var poor2 := GameProfile.new(GameProfile.new_profile())
	poor2.data["currency"] = 0
	check(not poor2.repair_all("coupe_01"), "cannot repair without money")
	check(poor2.repair_all_cost("coupe_01") > 0, "failed repair leaves condition")
	# repaired car is faster than worn one
	var worn_s := BuildCalc.summary("coupe_01", [], {}, {"engine": 80, "gearbox": 80, "tires": 80, "body": 80})
	var fixed_s := BuildCalc.summary("coupe_01", [], {}, zero_cond())
	check(fixed_s["quarter_et_s"] < worn_s["quarter_et_s"], "repair improves performance")

	# events, rewards, series bonus, unlocks
	var e := GameProfile.new(GameProfile.new_profile())
	check(e.event_unlocked("rookie_01"), "rookie_01 available")
	check(not e.event_unlocked("rookie_02"), "rookie_02 locked initially")
	check(not e.event_unlocked("street_01"), "street locked initially")
	check(not e.start_event("rookie_02"), "cannot start locked event")
	check(e.start_event("rookie_01"), "start rookie_01")
	var cur3 := e.currency()
	var r1 := e.apply_race_result({"event_id": "rookie_01", "win": true, "time": 12.5, "trap_speed": 120.0, "early_shifts": 0, "overrev_events": 0})
	check(bool(r1["first_win"]) and int(r1["reward"]) == 220, "first win pays full reward")
	check(e.currency() == cur3 + 220, "reward added exactly once")
	check(e.event_won("rookie_01"), "event marked won")
	check(e.event_unlocked("rookie_02"), "next event unlocks")
	check(near(float(e.event_state("rookie_01")["best_et"]), 12.5, 0.001), "best ET stored")
	var cur4 := e.currency()
	var r1b := e.apply_race_result({"event_id": "rookie_01", "win": true, "time": 12.9, "trap_speed": 119.0, "early_shifts": 0, "overrev_events": 0})
	check(not bool(r1b["first_win"]) and int(r1b["reward"]) == 70, "repeat win pays repeat reward")
	check(e.currency() == cur4 + 70, "repeat reward added")
	check(near(float(e.event_state("rookie_01")["best_et"]), 12.5, 0.001), "worse ET does not replace best")
	# lose pays loss reward, no win
	var r2 := e.apply_race_result({"event_id": "rookie_02", "win": false, "time": 14.0, "trap_speed": 110.0, "early_shifts": 1, "overrev_events": 0})
	check(not e.event_won("rookie_02") and int(e.event_state("rookie_02")["attempts"]) == 1, "loss recorded, not won")
	check(int(r2["reward"]) == int(GameData.events["rookie_02"]["reward_loss"]), "loss reward")
	# win rest: rookie_02, 03, 04 -> series bonus on 4th
	var cur5 := e.currency()
	e.apply_race_result({"event_id": "rookie_02", "win": true, "time": 13.0, "trap_speed": 115.0})
	check(e.series_unlocked("street"), "street unlocks after 2 rookie wins")
	e.apply_race_result({"event_id": "rookie_03", "win": true, "time": 14.0, "trap_speed": 125.0})
	var r4 := e.apply_race_result({"event_id": "rookie_04", "win": true, "time": 13.5, "trap_speed": 130.0})
	check(bool(r4["series_completed"]) and int(r4["series_bonus"]) == 450, "series bonus awarded on completing all rookie events")
	check(e.series_claimed("rookie"), "series bonus marked claimed")
	check(int(e.apply_race_result({"event_id": "rookie_04", "win": true, "time": 13.4, "trap_speed": 131.0})["series_bonus"]) == 0, "series bonus paid once")
	check(e.series_wins("rookie") == 4, "four rookie wins")
	# entry fee
	var st := GameProfile.new(GameProfile.new_profile())
	st.data["events"]["rookie_01"] = {"wins": 1, "attempts": 1, "best_et": 12.0, "best_speed": 120.0}
	st.data["events"]["rookie_02"] = {"wins": 1, "attempts": 1, "best_et": 12.5, "best_speed": 122.0}
	check(st.event_unlocked("street_01"), "street_01 unlocked with 2 rookie wins")
	var c_st := st.currency()
	check(st.start_event("street_01"), "start street_01")
	check(st.currency() == c_st - int(GameData.events["street_01"]["entry_fee"]), "entry fee deducted")
	var poor3 := GameProfile.new(GameProfile.new_profile())
	poor3.data["currency"] = 0
	poor3.data["events"]["rookie_01"] = {"wins": 1, "attempts": 1, "best_et": 12.0, "best_speed": 120.0}
	poor3.data["events"]["rookie_02"] = {"wins": 1, "attempts": 1, "best_et": 12.5, "best_speed": 122.0}
	check(not poor3.start_event("street_01"), "entry fee cannot be paid with 0 currency")
	# test lane: no reward, quarter wear, stats
	var tl := GameProfile.new(GameProfile.new_profile())
	var c_tl := tl.currency()
	var wear0 := float(tl.condition("coupe_01")["tires"])
	var rt := tl.apply_race_result({"test": true, "time": 13.9, "trap_speed": 130.0, "early_shifts": 0, "overrev_events": 0})
	check(int(rt["reward"]) == 0 and tl.currency() == c_tl, "test lane pays nothing")
	check(near(float(tl.condition("coupe_01")["tires"]), wear0 + float(GameData.balance["sim"]["wear"]["per_race"]["tires"]) * float(GameData.balance["sim"]["wear"]["per_test_run"]), 0.001), "test lane wear is quarter rate")
	check(int(tl.stats()["test_runs"]) == 1, "test run counted")

	# paint
	var pt := GameProfile.new(GameProfile.new_profile())
	check(pt.set_paint("coupe_01", "teal"), "base paint selectable")
	check(not pt.set_paint("coupe_01", "midnight"), "midnight paint locked behind cosmetic part")
	pt.add_currency(500)
	pt.buy_part("cos_paint_midnight")
	check(pt.set_paint("coupe_01", "midnight"), "midnight paint unlocked by part")


# ---------------------------------------------------------------- integration
func test_integration() -> void:
	suite("integration")
	var prof := GameProfile.new(GameProfile.new_profile())
	# restore and give the starter a fair shot
	prof.add_currency(3000)
	prof.repair_all("coupe_01")
	var ev: Dictionary = GameData.events["rookie_01"]
	var opp: Dictionary = GameData.opponents[ev["opponent"]]
	var playercfg := BuildCalc.derive("coupe_01", prof.installed("coupe_01"), prof.tuning("coupe_01"), prof.condition("coupe_01"), float(ev["distance_m"]))
	var opsetup := BuildCalc.ai_sim_setup(BuildCalc.derive(opp["car_id"], opp["parts"], opp["tuning"], zero_cond(), float(ev["distance_m"])), opp["ai"], float(ev["distance_m"]))
	var osim: DragSim = opsetup["sim"]
	var psim := DragSim.new(playercfg, GameData.balance)
	psim.race_distance_m = float(ev["distance_m"])
	psim.auto_shift = true
	psim.auto_shift_frac = float(GameData.balance["sim"]["shift"]["auto_frac"])
	psim.start(0.0, float(playercfg["launch_rpm"]), "perfect")
	var guard := 0
	while (not psim.finished or not osim.finished) and guard < 60 * 60:
		psim.advance(1.0 / 60.0, 1.0)
		osim.advance(1.0 / 60.0, 1.0)
		guard += 1
	check(psim.finished and osim.finished, "both cars finish the race")
	var win := psim.finish_time <= osim.finish_time
	var cur0 := prof.currency()
	check(prof.start_event("rookie_01"), "event starts")
	var res := prof.apply_race_result({"event_id": "rookie_01", "win": win, "time": psim.finish_time, "trap_speed": psim.trap_speed, "early_shifts": psim.early_shifts, "overrev_events": psim.overrev_events})
	check(prof.currency() == cur0 + int(res["reward"]) + int(res["series_bonus"]), "currency delta equals payout")
	check(prof.event_state("rookie_01")["attempts"] == 1, "attempt counted once")
	check((int(prof.event_state("rookie_01")["wins"]) == 1) == win, "win counted iff player won")
	check(prof.condition("coupe_01")["tires"] > 0.0, "race adds wear")
	var player_won := win
	check(player_won, "restored stock coupe beats the rookie_01 opponent (player %.2fs vs %.2fs)" % [psim.finish_time, osim.finish_time])
	# save -> load the whole state
	var base := "user://test_integration"
	_clean_dir(base)
	var sr := SaveSystem.save_profile(prof.to_dict(), base)
	check(bool(sr["ok"]), "integration save ok")
	var ld := SaveSystem.load_profile(base)
	check(ld["status"] == "ok", "integration load ok")
	var p2 := GameProfile.new(ld["profile"])
	check(p2.event_won("rookie_01"), "win survives save/load")
	check(p2.currency() == prof.currency(), "currency survives save/load")
	check(p2.event_unlocked("rookie_02"), "unlock survives save/load")
	_clean_dir(base)


# ---------------------------------------------------------------- static checks
func _collect_files(dir_path: String, out: Array, exts: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		var full := dir_path.path_join(fn)
		if d.current_is_dir():
			if not fn.begins_with("."):
				_collect_files(full, out, exts)
		else:
			for e in exts:
				if fn.ends_with(e):
					out.append(full)
					break
		fn = d.get_next()
	d.list_dir_end()


func test_static_checks() -> void:
	suite("static checks")
	var files: Array = []
	_collect_files("res://scripts", files, [".gd"])
	_collect_files("res://scenes", files, [".tscn", ".gd"])
	check(files.size() > 0, "source files found")
	var forbidden := ["TODO", "FIXME", "/home/", "ghp_", "github_pat_", "BEGIN PRIVATE KEY"]
	for path in files:
		var txt := FileAccess.get_file_as_string(path)
		for bad in forbidden:
			if txt.contains(bad):
				check(false, "%s contains forbidden pattern %s" % [path, bad])
		check(not txt.contains("pass\n\t#"), "no obvious stub in " + path)
	# localization keys used literally via tr_key("...") must exist
	var rx := RegEx.new()
	rx.compile("tr_key\\(\\s*\"([a-zA-Z0-9_]+)\"(?!\\s*\\+)")
	var keys_checked := 0
	for path in files:
		if path.ends_with("test_runner.gd") or path.ends_with("test_ui.gd"):
			continue
		var txt2 := FileAccess.get_file_as_string(path)
		for m in rx.search_all(txt2):
			keys_checked += 1
			check(GameData.has_key(m.get_string(1)), "localization key exists: %s (%s)" % [m.get_string(1), path])
	check(keys_checked >= 5, "literal localization keys were checked (%d)" % keys_checked)
	# GDScript loads (parse/compile) for every script
	for path in files:
		if path.ends_with(".gd"):
			var scr = load(path)
			check(scr != null, "script loads: " + path)


# ---------------------------------------------------------------- localization
func test_localization() -> void:
	suite("localization")
	check(GameData.has_key("app_name") and GameData.tr_key("app_name") == "دنده آخر", "app name is دنده آخر")
	check(GameData.has_key("credit_line") and GameData.tr_key("credit_line").contains("@mozrd"), "credit line present in strings")
	var missing_persian := []
	for k in GameData.loc.keys():
		var s: String = str(GameData.loc[k])
		if s.strip_edges() == "":
			missing_persian.append(k)
		if s.contains("  "):
			missing_persian.append(k + " (double space)")
	check(missing_persian.is_empty(), "no empty/duplicate-space strings: %s" % str(missing_persian.slice(0, 5)))
	check(GameData.fa_digits("0123456789") == "۰۱۲۳۴۵۶۷۸۹", "Persian digit conversion")
	check(GameData.int_num(1234567) == "۱٬۲۳۴٬۵۶۷", "Persian thousands grouping")
	# placeholders must survive: key with {0} must have args
	var t := GameData.tr_key("garage_repair_cost")
	check(t == "هزینهٔ تعمیر", "no-arg lookup")
	var t2 := GameData.tr_key("garage_repair_all_cost", ["۱٬۲۰۰"])
	check(t2.contains("۱٬۲۰۰") and not t2.contains("{0}"), "placeholder substitution")
