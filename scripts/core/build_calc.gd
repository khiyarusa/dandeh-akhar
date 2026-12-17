class_name BuildCalc
extends RefCounted
## Turns a car + installed parts + tuning + wear into a simulation config and
## readable performance numbers. Pure and side-effect free (memoised).

static var _cache: Dictionary = {}


static func derive(car_id: String, installed: Array, tuning: Dictionary, condition: Dictionary, race_distance: float = 402.0) -> Dictionary:
	var car: Dictionary = GameData.cars.get(car_id, {})
	if car.is_empty():
		return {}
	var sim_bal: Dictionary = GameData.balance.get("sim", {})
	var wear_bal: Dictionary = sim_bal.get("wear", {})
	var t_bal: Dictionary = sim_bal.get("tuning", {})
	var sums := _sum_mods(installed)

	var final_drive := clampf(float(tuning.get("final_drive", car["gearbox"]["final_drive"])),
		float(t_bal.get("final_drive_min", 3.2)), float(t_bal.get("final_drive_max", 4.9)))
	var pressure := clampf(float(tuning.get("tire_pressure", 1.0)),
		float(t_bal.get("tire_pressure_min", 0.85)), float(t_bal.get("tire_pressure_max", 1.15)))
	var boost_slider := clampf(float(tuning.get("boost", 1.0)), 0.0, 1.0)

	var eng_wear := clampf(float(condition.get("engine", 0.0)) / 100.0, 0.0, 1.0)
	var gear_wear := clampf(float(condition.get("gearbox", 0.0)) / 100.0, 0.0, 1.0)
	var tire_wear := clampf(float(condition.get("tires", 0.0)) / 100.0, 0.0, 1.0)
	var body_wear := clampf(float(condition.get("body", 0.0)) / 100.0, 0.0, 1.0)

	# tire pressure: low = more grip + more rolling drag, high = less grip + less drag
	var p_grip := 1.0
	var p_rr := 1.0
	if pressure >= 1.0:
		var k := clampf((pressure - 1.0) / 0.15, 0.0, 1.0)
		p_grip = 1.0 - float(t_bal.get("pressure_grip_loss_high", 0.9)) * k
		p_rr = 1.0 - float(t_bal.get("pressure_rr_drop_high", 0.6)) * k
	else:
		var k2 := clampf((1.0 - pressure) / 0.15, 0.0, 1.0)
		p_grip = 1.0 + float(t_bal.get("pressure_grip_gain_low", 0.35)) * k2
		p_rr = 1.0 + float(t_bal.get("pressure_rr_gain_low", 0.8)) * k2

	var power_scale := maxf(0.2, 1.0 + float(sums["power_pct"]) - eng_wear * float(wear_bal.get("engine_power_loss", 0.13)))
	var boost_bar := maxf(0.0, float(sums["boost_bar"])) * boost_slider
	var redline := float(car["engine"]["redline_rpm"]) + float(sums["redline_add"])
	var max_rpm := maxf(float(car["engine"]["max_rpm"]), redline + 300.0)
	var mass := maxf(520.0, float(car["mass_kg"]) + float(sums["mass_delta"]))
	var rotating_mass := maxf(0.0, float(car["mass_kg"]) * 0.04 + float(sums["rotating_mass_delta"]))
	var eff_mass := mass + rotating_mass
	var cd := maxf(0.18, float(car["drag_cd"]) + float(sums["drag_cd_delta"]) + body_wear * float(wear_bal.get("body_drag_gain", 0.028)))
	var area := maxf(0.8, float(car["frontal_area_m2"]) + float(sums["area_delta"]))
	var efficiency := clampf(float(car["drivetrain_efficiency"]) + float(sums["efficiency_add"]), 0.5, 1.05)
	var shift_min := float(sim_bal.get("shift", {}).get("min_time", 0.055))
	var shift_time := maxf(shift_min, float(car["gearbox"]["shift_time"]) + float(sums["shift_time_delta"]))
	shift_time *= 1.0 + gear_wear * float(wear_bal.get("gearbox_time_gain", 0.32))
	var precision := clampf(float(car["gearbox"]["shift_precision"]) + float(sums["shift_precision_add"]), 0.0, 1.0)
	var wear_grip := 1.0 - tire_wear * float(wear_bal.get("tire_grip_loss", 0.16))
	var grip := maxf(0.3, (float(car["tires"]["grip"]) + float(sums["grip_add"])) * wear_grip * p_grip)
	var launch_grip := maxf(0.3, (float(car["tires"]["launch_grip"]) + float(sums["launch_grip_add"])) * wear_grip * p_grip)
	var rolling := maxf(0.004, float(car["tires"]["rolling_resistance"]) * p_rr)
	var launch_rpm := float(car["engine"]["launch_rpm"])
	var launch_window := float(car["engine"]["launch_window_rpm"]) * (1.0 + float(sums["launch_window_pct"]))

	return {
		"car_id": car_id,
		"race_distance_m": race_distance,
		"fixed_hz": float(sim_bal.get("fixed_hz", 60)),
		"mass_kg": mass,
		"effective_mass_kg": eff_mass,
		"rotating_mass_kg": rotating_mass,
		"wheel_radius_m": float(car.get("wheel_radius_m", 0.31)),
		"final_drive": final_drive,
		"gear_ratios": car["gearbox"]["ratios"].duplicate(),
		"efficiency": efficiency,
		"drag_cd": cd,
		"frontal_area_m2": area,
		"rolling_resistance": rolling,
		"grip": grip,
		"launch_grip": launch_grip,
		"torque_curve": car["engine"]["torque_curve"].duplicate(true),
		"redline_rpm": redline,
		"max_rpm": max_rpm,
		"idle_rpm": float(car["engine"]["idle_rpm"]),
		"launch_rpm": launch_rpm,
		"launch_window_rpm": launch_window,
		"power_scale": power_scale,
		"boost_bar": boost_bar,
		"accel_bonus": 1.0 + float(sums["accel_bonus_pct"]),
		"shift_time": shift_time,
		"shift_precision": precision,
		"cooling_scale": 1.0 + float(sums["cooling_add"]),
		# tuning values retained for UI
		"tuning_final_drive": final_drive,
		"tuning_tire_pressure": pressure,
		"tuning_boost": boost_slider,
		"turbo_capacity": maxf(0.0, float(sums["boost_bar"])),
		"has_launch_control": bool(sums["launch_window_pct"] > 0.0),
		"sums": sums
	}


static func _sum_mods(installed: Array) -> Dictionary:
	var s := {
		"power_pct": 0.0, "boost_bar": 0.0, "redline_add": 0.0, "mass_delta": 0.0,
		"rotating_mass_delta": 0.0, "grip_add": 0.0, "launch_grip_add": 0.0,
		"shift_time_delta": 0.0, "shift_precision_add": 0.0, "efficiency_add": 0.0,
		"drag_cd_delta": 0.0, "area_delta": 0.0, "cooling_add": 0.0,
		"accel_bonus_pct": 0.0, "launch_window_pct": 0.0
	}
	for pid in installed:
		if not GameData.parts.has(pid):
			continue
		var mods: Dictionary = GameData.parts[pid].get("modifiers", {})
		for k in mods.keys():
			if s.has(k):
				s[k] = float(s[k]) + float(mods[k])
	return s


static func summary(car_id: String, installed: Array, tuning: Dictionary, condition: Dictionary) -> Dictionary:
	var key := "S|" + _key(car_id, installed, tuning, condition)
	if _cache.has(key):
		return _cache[key]
	var cfg := derive(car_id, installed, tuning, condition, 402.0)
	if cfg.is_empty():
		return {}
	var boost_gain := float(GameData.balance.get("sim", {}).get("boost", {}).get("gain", 0.78))
	var peak_tq := 0.0
	for p in cfg["torque_curve"]:
		peak_tq = maxf(peak_tq, float(p[1]))
	var boost_mult := 1.0 + float(cfg["boost_bar"]) * boost_gain
	var peak_torque := peak_tq * float(cfg["power_scale"]) * boost_mult
	var peak_power := 0.0
	var rr := 1000
	var redline_i := int(cfg["redline_rpm"])
	while rr <= redline_i:
		var tq := curve_value(cfg["torque_curve"], float(rr)) * float(cfg["power_scale"]) * boost_mult
		peak_power = maxf(peak_power, tq * float(rr) / 9549.26)
		rr += 100

	# quarter mile + 0-100
	var sim: DragSim = _make_auto_sim(cfg, 402.0)
	sim.start(0.0, cfg["launch_rpm"], "perfect")
	var steps := 0
	var t100 := -1.0
	var v0 := 0.0
	var dt: float = sim.fixed_dt
	while not sim.finished and steps < int(60.0 / dt * 45.0):
		v0 = sim.speed
		sim.advance(dt, 1.0)
		steps += 1
		if t100 < 0.0 and sim.speed * 3.6 >= 100.0:
			var frac := clampf((100.0 / 3.6 - v0) / maxf(1e-6, sim.speed - v0), 0.0, 1.0)
			t100 = sim.t - dt + frac * dt
	var quarter_et: float = sim.finish_time if sim.finished else 0.0
	var quarter_trap: float = sim.trap_speed * 3.6

	# top speed from a long run
	var sim_top: DragSim = _make_auto_sim(cfg, 3000.0)
	sim_top.start(0.0, cfg["launch_rpm"], "perfect")
	var steps2 := 0
	while not sim_top.finished and steps2 < int(60.0 / dt * 70.0):
		sim_top.advance(dt, 1.0)
		steps2 += 1
	var top_kmh: float = sim_top.top_speed * 3.6

	var out := {
		"cfg": cfg,
		"peak_power_hp": peak_power,
		"peak_torque_nm": peak_torque,
		"weight_kg": float(cfg["mass_kg"]),
		"grip": float(cfg["grip"]),
		"zero_hundred_s": maxf(0.0, t100),
		"quarter_et_s": quarter_et,
		"quarter_trap_kmh": quarter_trap,
		"top_speed_kmh": top_kmh,
		"launch_rpm": float(cfg["launch_rpm"]),
		"launch_window_rpm": float(cfg["launch_window_rpm"]),
		"shift_time_s": float(cfg["shift_time"]),
		"boost_bar": float(cfg["boost_bar"]),
		"turbo_capacity": float(cfg["turbo_capacity"]),
		"has_launch_control": bool(cfg["has_launch_control"]),
		"gear_ratios": cfg["gear_ratios"].duplicate()
	}
	_cache[key] = out
	if _cache.size() > 300:
		_cache.clear()
	return out


static func _make_auto_sim(cfg: Dictionary, distance_m: float) -> DragSim:
	var c := cfg.duplicate(true)
	c["race_distance_m"] = distance_m
	var sim: DragSim = DragSim.new(c, GameData.balance)
	sim.race_distance_m = distance_m
	sim.auto_shift = true
	sim.auto_shift_frac = float(GameData.balance.get("sim", {}).get("shift", {}).get("auto_frac", 0.955))
	sim.auto_shift_jitter = 0.0
	sim.auto_shift_seed = 0
	return sim


static func curve_value(points: Array, r: float) -> float:
	if points.is_empty():
		return 0.0
	if r <= float(points[0][0]):
		return float(points[0][1])
	for i in range(points.size() - 1):
		if r <= float(points[i + 1][0]):
			var f := (r - float(points[i][0])) / maxf(1.0, float(points[i + 1][0]) - float(points[i][0]))
			return lerpf(float(points[i][1]), float(points[i + 1][1]), f)
	return float(points[points.size() - 1][1])


static func curve_points(cfg: Dictionary) -> Array:
	# [[rpm, torque_nm, power_hp], ...] for graph
	var out: Array = []
	var boost_gain := float(GameData.balance.get("sim", {}).get("boost", {}).get("gain", 0.78))
	var boost_mult := 1.0 + float(cfg.get("boost_bar", 0.0)) * boost_gain
	var r := 1000
	var redline := int(cfg.get("redline_rpm", 7000.0))
	while r <= redline:
		var tq := curve_value(cfg["torque_curve"], float(r)) * float(cfg["power_scale"]) * boost_mult
		out.append([r, tq, tq * float(r) / 9549.26])
		r += 200
	return out


static func _key(car_id: String, installed: Array, tuning: Dictionary, condition: Dictionary) -> String:
	var ids := installed.duplicate()
	ids.sort()
	return "%s|%s|%.3f|%.3f|%.3f|%.1f|%.1f|%.1f|%.1f" % [
		car_id, ",".join(ids),
		float(tuning.get("final_drive", 0.0)), float(tuning.get("tire_pressure", 1.0)), float(tuning.get("boost", 1.0)),
		float(condition.get("engine", 0.0)), float(condition.get("gearbox", 0.0)),
		float(condition.get("tires", 0.0)), float(condition.get("body", 0.0))
	]


static func modifier_lines(part: Dictionary) -> Array:
	var out: Array = []
	var mods: Dictionary = part.get("modifiers", {})
	for k in mods.keys():
		var v = mods[k]
		match k:
			"power_pct":
				out.append(_line("mod_power", _pct(float(v))))
			"boost_bar":
				out.append(_line("mod_boost", "+" + GameData.num(float(v), 2) + " " + GameData.tr_key("unit_bar")))
			"redline_add":
				out.append(_line("mod_redline", _signed(float(v), 0) + " " + GameData.tr_key("unit_rpm")))
			"mass_delta":
				out.append(_line("mod_weight", _signed(float(v), 0) + " " + GameData.tr_key("unit_kg")))
			"rotating_mass_delta":
				out.append(_line("mod_rotating", _signed(float(v), 0) + " " + GameData.tr_key("unit_kg")))
			"grip_add":
				out.append(_line("mod_grip", _signed(float(v), 2)))
			"launch_grip_add":
				out.append(_line("mod_launch", _signed(float(v), 2)))
			"shift_time_delta":
				out.append(_line("mod_shift", _signed(float(v), 2) + " " + GameData.tr_key("unit_sec")))
			"shift_precision_add":
				out.append(_line("mod_precision", _signed(float(v), 2)))
			"efficiency_add":
				out.append(_line("mod_efficiency", _pct(float(v))))
			"drag_cd_delta":
				out.append(_line("mod_drag", _signed(float(v), 3)))
			"area_delta":
				out.append(_line("mod_area", _signed(float(v), 2)))
			"cooling_add":
				out.append(_line("mod_cooling", _pct(float(v))))
			"accel_bonus_pct":
				out.append(_line("mod_accel", _pct(float(v))))
			"launch_window_pct":
				out.append(_line("mod_window", _pct(float(v))))
	return out


static func _pct(v: float) -> String:
	var sign := "+" if v >= 0.0 else "−"
	return sign + GameData.num(absf(v) * 100.0, 0) + "٪"


static func _signed(v: float, decimals: int = 0) -> String:
	var sign := "+" if v >= 0.0 else "−"
	return sign + GameData.num(absf(v), decimals)


static func _line(label_key: String, value: String) -> String:
	return GameData.tr_key(label_key) + ": " + value


static func launch_quality(cfg: Dictionary, launch_rpm_value: float) -> String:
	var opt := float(cfg.get("launch_rpm", 3300.0))
	var window := float(cfg.get("launch_window_rpm", 650.0))
	if launch_rpm_value < opt - window:
		return "bog"
	if launch_rpm_value > opt + window:
		return "spin"
	return "perfect"


static func stage_rpm(cfg: Dictionary, throttle: float) -> float:
	var max_stage := float(GameData.balance.get("sim", {}).get("launch", {}).get("max_stage_rpm", 7000.0))
	var cap := minf(max_stage, float(cfg.get("redline_rpm", 7000.0)) + 200.0)
	return clampf(float(cfg.get("idle_rpm", 900.0)) + clampf(throttle, 0.0, 1.0) * (cap - float(cfg.get("idle_rpm", 900.0))), 0.0, cap)


static func ai_sim_setup(cfg: Dictionary, ai: Dictionary, distance_m: float) -> Dictionary:
	# Returns everything the race controller needs to run an opponent deterministically.
	var c := cfg.duplicate(true)
	c["race_distance_m"] = distance_m
	var sim: DragSim = DragSim.new(c, GameData.balance)
	sim.race_distance_m = distance_m
	sim.auto_shift = true
	sim.auto_shift_frac = float(ai.get("shift_frac", 0.94))
	sim.auto_shift_jitter = float(ai.get("shift_jitter", 0.0))
	sim.auto_shift_seed = int(ai.get("seed", 0))
	var rr := float(cfg.get("launch_rpm", 3300.0)) + float(ai.get("launch_offset", 0.0))
	rr = clampf(rr, float(cfg.get("idle_rpm", 900.0)) + 200.0, float(cfg.get("redline_rpm", 7000.0)))
	var reaction := maxf(0.03, float(ai.get("reaction", 0.2)))
	var quality := launch_quality(cfg, rr)
	sim.start(reaction, rr, quality)
	return {"sim": sim, "reaction": reaction, "launch_rpm": rr, "quality": quality}
