class_name DragSimulation
extends RefCounted

## Pure helpers for the deterministic race core. Balance values are supplied by callers.

static func wheel_force(
	torque_nm: float,
	gear_ratio: float,
	final_drive: float,
	drivetrain_efficiency: float,
	wheel_radius_m: float
) -> float:
	if wheel_radius_m <= 0.0:
		return 0.0
	return torque_nm * gear_ratio * final_drive * drivetrain_efficiency / wheel_radius_m

static func rpm_from_speed(
	speed_mps: float,
	gear_ratio: float,
	final_drive: float,
	wheel_radius_m: float
) -> float:
	if wheel_radius_m <= 0.0:
		return 0.0
	return speed_mps / (2.0 * PI * wheel_radius_m) * gear_ratio * final_drive * 60.0

static func rolling_resistance(mass_kg: float, coefficient: float, gravity_mps2: float) -> float:
	return maxf(0.0, mass_kg) * maxf(0.0, coefficient) * maxf(0.0, gravity_mps2)

static func drag_force(
	air_density: float,
	drag_coefficient: float,
	frontal_area_m2: float,
	speed_mps: float
) -> float:
	return 0.5 * maxf(0.0, air_density) * maxf(0.0, drag_coefficient) * maxf(0.0, frontal_area_m2) * speed_mps * speed_mps

static func heat_step(
	current_heat: float,
	load: float,
	cooling_rate: float,
	heat_ceiling: float,
	delta_seconds: float
) -> float:
	var next_heat := current_heat + maxf(0.0, load) * delta_seconds
	next_heat -= maxf(0.0, cooling_rate) * delta_seconds
	return clampf(next_heat, 0.0, maxf(0.0, heat_ceiling))

static func power_multiplier(current_heat: float, heat_ceiling: float, overheat_penalty: float) -> float:
	if heat_ceiling <= 0.0:
		return 1.0
	var fraction := clampf(current_heat / heat_ceiling, 0.0, 1.0)
	return clampf(1.0 - fraction * maxf(0.0, overheat_penalty), 0.0, 1.0)

static func shift_multiplier(shift_precision: float, gearbox_quality: float, early_penalty: float, overrev_penalty: float) -> float:
	var precision := clampf(shift_precision, 0.0, 1.0)
	var quality := clampf(gearbox_quality, 0.0, 1.0)
	return clampf(1.0 - (1.0 - quality) * (1.0 - precision) - maxf(0.0, early_penalty) - maxf(0.0, overrev_penalty), 0.0, 1.0)

static func advance_speed(
	speed_mps: float,
	engine_force_n: float,
	mass_kg: float,
	resistance_n: float,
	delta_seconds: float
) -> float:
	if mass_kg <= 0.0:
		return maxf(0.0, speed_mps)
	var acceleration := (engine_force_n - resistance_n) / mass_kg
	return maxf(0.0, speed_mps + acceleration * delta_seconds)
