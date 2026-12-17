extends SceneTree
## In-engine screenshots for owner review. Run under a display (Xvfb is fine):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 --script res://tests/capture_shots.gd

const SAVE_DIR := "user://shots_capture"
var SHOTS := ""
var main: Node


func _init() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(SHOTS.path_join(name + ".png"))
	print("[shot] ", name, " ", img.get_width(), "x", img.get_height())


func _prepare_profile() -> void:
	SaveSystem.clear_all(SAVE_DIR)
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
	# two rookie wins so rookie_03 is unlocked and the league shows progress
	p.apply_race_result({"event_id": "rookie_01", "win": true, "time": 13.42, "trap_speed": 118.0})
	p.apply_race_result({"event_id": "rookie_02", "win": true, "time": 13.18, "trap_speed": 121.0})
	p.set_setting("auto_shift", true)
	p.set_setting("auto_launch", true)
	main.save_game()
	main.refresh_header()


func _run() -> void:
	await process_frame
	SHOTS = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(SHOTS)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	main.set("_save_dir", SAVE_DIR)
	root.add_child(main)
	await process_frame
	main.close_modal()
	await process_frame
	_prepare_profile()
	await _wait(0.5)
	main.show_screen("menu", {}, false)
	await _wait(0.8)
	await _shot("01_menu")

	main.show_screen("garage", {"sys": "tires"}, false)
	await _wait(0.5)
	await _shot("02_garage")

	main.show_screen("shop", {"cat": "turbo", "part": "turbo_big"}, false)
	await _wait(0.4)
	await _shot("03_shop")

	main.show_screen("tuning", {}, false)
	await _wait(0.5)
	await _shot("04_tuning")

	main.show_screen("events", {"series": "rookie", "event": "rookie_03"}, false)
	await _wait(0.4)
	await _shot("05_events")

	main.show_screen("settings", {}, false)
	await _wait(0.3)
	await _shot("06_settings")

	main.show_screen("about", {}, false)
	await _wait(0.3)
	await _shot("07_about")

	# start an actual league race against the local AI
	main.show_screen("events", {"series": "rookie", "event": "rookie_03"}, false)
	await process_frame
	if main.profile.start_event("rookie_03"):
		main.save_game()
		main.start_race({"event_id": "rookie_03", "test": false, "series": "rookie"})
	else:
		main.start_race({"test": true})
	await process_frame
	await process_frame
	var race = main.current_screen
	if race != null and race.get("_slider") != null:
		race._slider.value = float(race.get("_auto_launch_thr"))
	await _wait(1.45)
	await _shot("08_race_countdown")
	await _wait(2.0)
	await _shot("09_race")
	var guard := 0
	while guard < 120 and main.current_name == "race":
		await _wait(0.25)
		guard += 1
	await _wait(0.6)
	await _shot("10_result")
	SaveSystem.clear_all(SAVE_DIR)
	print("[shot] done; final screen=", main.current_name)
	quit(0)
