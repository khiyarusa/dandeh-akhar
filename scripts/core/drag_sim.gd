class_name DragSim
extends RefCounted
## Pure, deterministic fixed-step drag simulation. No RNG, no node access.
## Start at green. `advance(frame_dt, throttle)` accumulates fixed steps.

const TWO_PI := TAU

var cfg: Dictionary = {}
var bal: Dictionary = {}
var fixed_dt := 1.0 / 60.0
var accumulator := 0.0

# public state for HUD
var t := 0.0
var distance := 0.0
var speed := 0.0
var rpm := 0.0
var gear := 0
var throttle := 0.0
var boost := 0.0
var heat := 0.0
var shift_timer := 0.0
var holding := false
var launched := false
var finished := false
var finish_time := 0.0
var trap_speed := 0.0
var top_speed := 0.0
var reaction := 0.0
var launch_quality := "good"
var wheelspin_active := false
var rev_limited := false
var blocked_by_heat := false

# tuning inputs set by caller before start()
var auto_shift := false
var auto_shift_frac := 0.955
var auto_shift_jitter := 0.0
var auto_shift_seed := 0
var race_distance_m := 402.0

# telemetry
var wheelspin_time := 0.0
var bog_time := 0.0
var early_shifts := 0
var early_penalty_time := 0.0
var overrev_events := 0
var overrev_penalty_time := 0.0
var heat_penalty_time := 0.0
var min_heat_factor := 1.0
var traction_time := 0.0
var shift_count := 0
var launches := 0
var max_rpm_seen := 0.0

var _reaction_delay := 0.0
var _pending_rpm := 3300.0
var _pending_quality := "good"
var _pending_up := false
var _pending_down := false
var _wheelspin_timer := 0.0
var _bog_timer := 0.0
var _early_timer := 0.0
var _perfect_timer := 0.0
var _launch_slip_rpm := 3300.0
var _s_launch: Dictionary
var _s_shift: Dictionary
var _s_traction: Dictionary
var _s_boost: Dictionary
var _s_heat: Dictionary
var _redline := 7000.0
var _max_rpm := 7400.0
var _idle := 900.0
var _ratios: Array = []
var _r_wheel := 0.31
var _final := 3.9
var _mass := 1100.0
var _eff_mass := 1150.0
var _eff := 0.9
var _cd := 0.32
var _area := 2.0
var _crr := 0.015
var _grip := 1.0
var _launch_grip := 1.0
var _power_scale := 1.0
var _boost_bar := 0.0
var _accel_bonus := 1.0
var _shift_time := 0.18
var _shift_precision := 0.7
var _cooling := 1.0
var _curve: Array = []
var _g := 9.81
var _rho := 1.225


func _init(config: Dictionary, balance_data: Dictionary) -> void:
	cfg = config
	bal = balance_data
	_s_launch = bal.get("launch", {})
	_s_shift = bal.get("shift", {})
	_s_traction = bal.get("traction", {})
	_s_boost = bal.get("boost", {})
	_s_heat = bal.get("heat", {})
	race_distance_m = float(cfg.get("race_distance_m", 402.0))
	fixed_dt = 1.0 / float(cfg.get("fixed_hz", 60.0))
	_redline = float(cfg.get("redline_rpm", 7000.0))
	_max_rpm = float(cfg.get("max_rpm", 7400.0))
	_idle = float(cfg.get("idle_rpm", 900.0))
	_ratios = cfg.get("gear_ratios", [3.4, 2.0, 1.4, 1.0])
	_r_wheel = float(cfg.get("wheel_radius_m", 0.31))
	_final = float(cfg.get("final_drive", 3.9))
	_mass = float(cfg.get("mass_kg", 1100.0))
	_eff_mass = float(cfg.get("effective_mass_kg", _mass))
	_eff = float(cfg.get("efficiency", 0.9))
	_cd = float(cfg.get("drag_cd", 0.32))
	_area = float(cfg.get("frontal_area_m2", 2.0))
	_crr = float(cfg.get("rolling_resistance", 0.015))
	_grip = float(cfg.get("grip", 1.0))
	_launch_grip = float(cfg.get("launch_grip", 1.0))
	_power_scale = float(cfg.get("power_scale", 1.0))
	_boost_bar = float(cfg.get("boost_bar", 0.0))
	_accel_bonus = float(cfg.get("accel_bonus", 1.0))
	_shift_time = float(cfg.get("shift_time", 0.18))
	_shift_precision = float(cfg.get("shift_precision", 0.7))
	_cooling = float(cfg.get("cooling_scale", 1.0))
	_curve = cfg.get("torque_curve", [])
	_g = float(bal.get("gravity", 9.81))
	_rho = float(bal.get("air_density", 1.225))


func start(reaction_delay: float, launch_rpm_value: float, quality: String) -> void:
	t = 0.0
	distance = 0.0
	speed = 0.0
	rpm = _idle
	gear = 0
	throttle = 0.0
	boost = 0.0
	heat = 0.0
	shift_timer = 0.0
	holding = reaction_delay > 0.0
	launched = false
	finished = false
	finish_time = 0.0
	trap_speed = 0.0
	top_speed = 0.0
	reaction = reaction_delay
	launch_quality = quality
	wheelspin_active = false
	rev_limited = false
	blocked_by_heat = false
	wheelspin_time = 0.0
	bog_time = 0.0
	early_shifts = 0
	early_penalty_time = 0.0
	overrev_events = 0
	overrev_penalty_time = 0.0
	heat_penalty_time = 0.0
	min_heat_factor = 1.0
	traction_time = 0.0
	shift_count = 0
	launches = 0
	max_rpm_seen = 0.0
	accumulator = 0.0
	_pending_up = false
	_pending_down = false
	_wheelspin_timer = 0.0
	_bog_timer = 0.0
	_early_timer = 0.0
	_perfect_timer = 0.0
	_reaction_delay = reaction_delay
	_pending_rpm = launch_rpm_value
	_pending_quality = quality
	_launch_slip_rpm = launch_rpm_value
	if reaction_delay <= 0.0:
		_begin_launch()


func _begin_launch() -> void:
	launched = true
	holding = false
	launches += 1
	reaction = _reaction_delay
	if _pending_quality == "spin":
		_wheelspin_timer = float(_s_launch.get("spin_time", 0.55))
	elif _pending_quality == "bog":
		_bog_timer = float(_s_launch.get("bog_time", 0.45))
	elif _pending_quality == "perfect":
		_perfect_timer = 0.9


func request_shift_up() -> void:
	_pending_up = true


func request_shift_down() -> void:
	_pending_down = true


func advance(frame_dt: float, throttle_in: float) -> void:
	if finished or frame_dt <= 0.0:
		return
	accumulator += frame_dt
	var guard := 0
	while accumulator + 1e-9 >= fixed_dt and guard < 480:
		accumulator -= fixed_dt
		_fixed_step(fixed_dt, throttle_in)
		guard += 1
		if finished:
			accumulator = 0.0
			break


func _fixed_step(dt: float, throttle_in: float) -> void:
	var t_prev := t
	t += dt
	throttle = clampf(throttle_in, 0.0, 1.0)
	if finished:
		return

	# timers tick down
	var wheelspin_was := _wheelspin_timer > 0.0
	if _wheelspin_timer > 0.0:
		_wheelspin_timer = maxf(0.0, _wheelspin_timer - dt)
		wheelspin_time += dt
	if _bog_timer > 0.0:
		_bog_timer = maxf(0.0, _bog_timer - dt)
		bog_time += dt
	if _early_timer > 0.0:
		_early_timer = maxf(0.0, _early_timer - dt)
	if _perfect_timer > 0.0:
		_perfect_timer = maxf(0.0, _perfect_timer - dt)

	if holding:
		rpm = _idle
		speed = 0.0
		throttle = 0.0
		heat = maxf(0.0, heat - float(_s_heat.get("cool", 6.5)) * dt * 0.5)
		if t + 1e-9 >= _reaction_delay:
			_begin_launch()
		else:
			return

	var ratio: float = float(_ratios[gear])
	var rpm_calc := _rpm_for(speed, ratio)
	var rpm_eff := maxf(rpm_calc, _idle)
	if gear == 0 and speed < float(_s_launch.get("slip_speed_mps", 3.6)):
		var k := clampf(speed / float(_s_launch.get("slip_speed_mps", 3.6)), 0.0, 1.0)
		rpm_eff = maxf(rpm_calc, lerpf(_launch_slip_rpm, _idle, k))

	var shifting := shift_timer > 0.0
	if shifting:
		shift_timer = maxf(0.0, shift_timer - dt)
		if shift_timer <= 0.0:
			shifting = false

	if not shifting:
		if _pending_up:
			_pending_up = false
			if gear < _ratios.size() - 1:
				_do_shift_up(rpm_eff)
				shifting = true
		elif _pending_down:
			_pending_down = false
			if gear > 0:
				_do_shift_down()
				shifting = true
		elif auto_shift and gear < _ratios.size() - 1 and speed > 1.5:
			var frac := auto_shift_frac
			if auto_shift_jitter > 0.0:
				frac += auto_shift_jitter * sin(float(auto_shift_seed) + float(gear) * 2.17 + floorf(t * 4.0) * 0.73)
			if rpm_eff >= _redline * frac:
				_do_shift_up(rpm_eff)
				shifting = true
		if shifting:
			ratio = float(_ratios[gear])
			rpm_calc = _rpm_for(speed, ratio)
			rpm_eff = maxf(rpm_calc, _idle)
	rpm = clampf(rpm_eff, _idle, _max_rpm)
	max_rpm_seen = maxf(max_rpm_seen, rpm_eff)

	# boost build / blow-off
	var b_min := float(_s_boost.get("min_rpm", 1200.0))
	var b_lag_rpm := float(_s_boost.get("lag_rpm", 2700.0))
	var boost_target := _boost_bar * throttle * clampf((rpm_eff - b_min) / maxf(1.0, b_lag_rpm - b_min), 0.0, 1.0)
	if _boost_bar <= 0.0:
		boost = 0.0
	else:
		var lag_base := float(_s_boost.get("lag_base", 0.34))
		var rev_norm := clampf((rpm_eff - 1500.0) / maxf(1.0, _redline - 1500.0), 0.0, 1.0)
		var lag := maxf(0.05, lag_base * (1.2 - 0.55 * rev_norm))
		boost += (boost_target - boost) * clampf(dt / lag, 0.0, 1.0)

	# heat
	var heat_rise := float(_s_heat.get("rise", 3.0))
	var heat_boost_rise := float(_s_heat.get("boost_rise", 4.0))
	var heat_cool := float(_s_heat.get("cool", 6.5))
	var heat_limit := float(_s_heat.get("limit", 100.0))
	var heat_penalty := float(_s_heat.get("penalty", 0.30))
	var heat_range := float(_s_heat.get("range", 28.0))
	if throttle > 0.05 and not shifting:
		heat += dt * (heat_rise * (0.45 + rpm_eff / maxf(1.0, _redline)) + boost * heat_boost_rise) / maxf(0.2, _cooling)
	else:
		heat -= dt * heat_cool * (0.5 if throttle > 0.05 else 1.0)
	heat = clampf(heat, 0.0, heat_limit + heat_range + 20.0)
	var heat_frac := clampf((heat - heat_limit) / maxf(1.0, heat_range), 0.0, 1.0)
	var heat_factor := 1.0 - heat_penalty * heat_frac
	blocked_by_heat = heat_frac > 0.0
	if blocked_by_heat:
		heat_penalty_time += dt
	min_heat_factor = minf(min_heat_factor, heat_factor)

	# engine torque
	var tq := _torque_at(rpm_eff) * _power_scale
	tq *= 1.0 + boost * float(_s_boost.get("gain", 0.78))
	tq *= throttle
	if _bog_timer > 0.0:
		tq *= float(_s_launch.get("bog_torque", 0.42))
	if _early_timer > 0.0:
		tq *= float(_s_shift.get("early_torque", 0.62))
	tq *= heat_factor
	rev_limited = false
	if rpm_eff >= _max_rpm:
		tq = 0.0
		rev_limited = true
	elif rpm_eff > _redline:
		tq *= 0.20
		rev_limited = true
	if shifting:
		tq = 0.0

	# traction
	var rear_bias := float(_s_traction.get("rear_bias", 0.60))
	var transfer := float(_s_traction.get("transfer", 0.10))
	var transfer_speed := float(_s_traction.get("transfer_speed", 19.0))
	var spin_grip := float(_s_launch.get("spin_grip", 0.52))
	var perfect_grip := float(_s_launch.get("perfect_grip", 1.08))
	var launch_factor := _launch_grip
	if _wheelspin_timer > 0.0:
		launch_factor *= spin_grip
	if _perfect_timer > 0.0:
		launch_factor *= perfect_grip
	var bias := rear_bias + transfer * clampf(1.0 - speed / maxf(1.0, transfer_speed), 0.0, 1.0)
	var f_max := _grip * _mass * _g * bias * launch_factor
	var f_req := tq * ratio * _final * _eff / _r_wheel * _accel_bonus
	var f_wheel := f_req
	wheelspin_active = false
	if not shifting and f_req > f_max + 1e-6 and speed < 90.0:
		f_wheel = f_max
		wheelspin_active = true
		if _wheelspin_timer <= 0.0:
			wheelspin_time += dt
		if speed < 35.0:
			traction_time += dt
	if wheelspin_was and _wheelspin_timer <= 0.0 and not wheelspin_active:
		wheelspin_active = false

	# road loads
	var drag := 0.5 * _rho * _cd * _area * speed * speed
	var rolling := _crr * _mass * _g if speed > 0.02 else 0.0
	var engine_brake := 0.6 if (throttle < 0.02 and speed > 0.5 and not shifting) else 0.0
	var net := f_wheel - drag - rolling - engine_brake
	var accel := net / maxf(1.0, _eff_mass)
	var v_new := speed + accel * dt
	if v_new < 0.0:
		v_new = 0.0
	speed = v_new
	distance += speed * dt
	top_speed = maxf(top_speed, speed)

	if distance >= race_distance_m:
		var denom := maxf(1e-9, speed * dt)
		var frac := clampf((race_distance_m - (distance - speed * dt)) / denom, 0.0, 1.0)
		finish_time = t_prev + frac * dt
		trap_speed = speed
		finished = true
		distance = race_distance_m


func _rpm_for(v: float, ratio: float) -> float:
	return v / (TWO_PI * _r_wheel) * _final * ratio * 60.0


func _torque_at(r: float) -> float:
	if _curve.is_empty():
		return 0.0
	if r <= float(_curve[0][0]):
		return float(_curve[0][1])
	for i in range(_curve.size() - 1):
		var a_rpm := float(_curve[i][0])
		var b_rpm := float(_curve[i + 1][0])
		if r <= b_rpm:
			var f := (r - a_rpm) / maxf(1.0, b_rpm - a_rpm)
			return lerpf(float(_curve[i][1]), float(_curve[i + 1][1]), f)
	return float(_curve[_curve.size() - 1][1])


func _do_shift_up(rpm_now: float) -> void:
	var early_frac := float(_s_shift.get("early_frac", 0.55))
	var early_time := float(_s_shift.get("early_time", 0.22))
	var overrev_time := float(_s_shift.get("overrev_time", 0.30))
	var min_time := float(_s_shift.get("min_time", 0.055))
	var t_shift := maxf(min_time, _shift_time - 0.04 * _shift_precision)
	if rpm_now < _redline * early_frac and speed > 2.0:
		early_shifts += 1
		early_penalty_time += early_time
		t_shift += early_time
		_early_timer = early_time
	if rpm_now > _redline:
		overrev_events += 1
		overrev_penalty_time += overrev_time
		t_shift += overrev_time
	shift_timer = t_shift
	gear += 1
	shift_count += 1


func _do_shift_down() -> void:
	shift_timer = float(_s_shift.get("downshift_time", 0.07))
	gear -= 1
	shift_count += 1


func get_why() -> Array:
	# returns [key, args]
	if early_shifts > 0:
		return ["why_early", [GameData.num(float(early_shifts)), GameData.num(early_penalty_time, 2)]]
	if overrev_events > 0:
		return ["why_overrev", [GameData.num(float(overrev_events)), GameData.num(overrev_penalty_time, 2)]]
	if launch_quality == "bog" or bog_time > 0.2:
		return ["why_bog", [GameData.num(bog_time, 2)]]
	if launch_quality == "spin" or wheelspin_time > 0.35:
		return ["why_wheelspin", [GameData.num(wheelspin_time, 2)]]
	if heat_penalty_time > 0.25:
		var loss_pct := (1.0 - min_heat_factor) * 100.0
		return ["why_heat", [GameData.num(loss_pct, 0), GameData.num(heat_penalty_time, 1)]]
	if launch_quality == "perfect":
		return ["why_good_launch", []]
	return ["why_clean", []]



func result_dict() -> Dictionary:
	var why := get_why()
	return {
		"finished": finished, "time": finish_time, "trap_speed": trap_speed, "top_speed": top_speed,
		"reaction": reaction, "launch_quality": launch_quality,
		"wheelspin_time": wheelspin_time, "bog_time": bog_time,
		"early_shifts": early_shifts, "early_time": early_penalty_time,
		"overrev_events": overrev_events, "overrev_time": overrev_penalty_time,
		"heat_time": heat_penalty_time, "min_heat_factor": min_heat_factor,
		"traction_time": traction_time, "shift_count": shift_count, "gear": gear + 1,
		"top_rpm": max_rpm_seen, "why_key": why[0], "why_args": why[1]
	}
