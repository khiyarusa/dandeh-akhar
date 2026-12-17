class_name GameProfile
extends RefCounted
## Player progress, economy, garage, parts, tuning, events and settings.
## Pure logic on top of a plain Dictionary; saving is handled by SaveSystem.

const CURRENT_VERSION := 3
const SYSTEMS := ["engine", "gearbox", "tires", "body"]


static func default_settings() -> Dictionary:
	return {
		"auto_shift": false, "auto_launch": false, "left_hand": false,
		"sound": true, "music": true, "reduce_motion": false
	}


static func default_tuning(car_id: String) -> Dictionary:
	var car: Dictionary = GameData.cars.get(car_id, {})
	return {
		"final_drive": float(car.get("gearbox", {}).get("final_drive", 3.9)),
		"tire_pressure": 1.0,
		"boost": 1.0
	}


static func new_profile() -> Dictionary:
	var bal: Dictionary = GameData.balance
	var econ: Dictionary = bal.get("economy", {})
	var start_cond: Dictionary = bal.get("worst_start_condition", {"engine": 30, "gearbox": 20, "tires": 35, "body": 25})
	var p := {
		"version": CURRENT_VERSION,
		"currency": int(econ.get("starting_currency", 1500)),
		"selected_car": "coupe_01",
		"owned_cars": {"coupe_01": true},
		"installed": {"coupe_01": []},
		"condition": {"coupe_01": start_cond.duplicate()},
		"tuning": {"coupe_01": default_tuning("coupe_01")},
		"paint": {"coupe_01": "sunset"},
		"owned_parts": [],
		"events": {},
		"series_claimed": {},
		"settings": default_settings(),
		"stats": {"races": 0, "wins": 0, "test_runs": 0, "best_et": 0.0, "best_402": 0.0},
		"flags": {"tutorial_seen": false}
	}
	return p


static func migrate(raw: Dictionary) -> Dictionary:
	var base := new_profile()
	var p: Dictionary = raw.duplicate(true)
	# legacy field names from early saves
	if p.has("parts") and not p.has("owned_parts"):
		p["owned_parts"] = p.get("parts", [])
		p.erase("parts")
	if p.has("car_condition") and not p.has("condition"):
		p["condition"] = {"coupe_01": p["car_condition"]}
		p.erase("car_condition")
	for k in base.keys():
		if not p.has(k):
			p[k] = base[k]
	# merge nested settings/flags/stats
	for nested in ["settings", "flags", "stats"]:
		if typeof(p[nested]) != TYPE_DICTIONARY:
			p[nested] = {}
		for k in base[nested].keys():
			if not p[nested].has(k):
				p[nested][k] = base[nested][k]
	if typeof(p["owned_cars"]) != TYPE_DICTIONARY or not p["owned_cars"].has("coupe_01"):
		p["owned_cars"] = {"coupe_01": true}
	if not p["owned_cars"].has("coupe_01"):
		p["owned_cars"]["coupe_01"] = true
	for field in ["installed", "condition", "tuning", "paint", "events", "series_claimed", "owned_parts"]:
		if typeof(p[field]) != TYPE_DICTIONARY and typeof(p[field]) != TYPE_ARRAY:
			p[field] = base[field]
	if typeof(p["owned_parts"]) != TYPE_ARRAY:
		p["owned_parts"] = []
	for cid in p["owned_cars"].keys():
		if not GameData.cars.has(cid):
			continue
		if not p["installed"].has(cid) or typeof(p["installed"][cid]) != TYPE_ARRAY:
			p["installed"][cid] = []
		if not p["condition"].has(cid) or typeof(p["condition"][cid]) != TYPE_DICTIONARY:
			p["condition"][cid] = (GameData.balance.get("bought_condition", base["condition"]["coupe_01"]) as Dictionary).duplicate()
		for s in SYSTEMS:
			if not p["condition"][cid].has(s):
				p["condition"][cid][s] = 0.0
			p["condition"][cid][s] = clampf(float(p["condition"][cid][s]), 0.0, 100.0)
		if not p["tuning"].has(cid) or typeof(p["tuning"][cid]) != TYPE_DICTIONARY:
			p["tuning"][cid] = default_tuning(cid)
		for tk in ["final_drive", "tire_pressure", "boost"]:
			if not p["tuning"][cid].has(tk):
				p["tuning"][cid][tk] = default_tuning(cid)[tk]
		if not p["paint"].has(cid):
			p["paint"][cid] = GameData.cars[cid].get("paints", ["sunset"])[0]
	if not p["owned_cars"].has(p.get("selected_car", "coupe_01")):
		p["selected_car"] = "coupe_01"
	p["version"] = CURRENT_VERSION
	return p


var data: Dictionary = {}


func _init(profile: Dictionary = {}) -> void:
	if profile.is_empty():
		data = new_profile()
	else:
		data = migrate(profile)


# ------------------------------------------------------------------ basics
func selected_car() -> String:
	return str(data.get("selected_car", "coupe_01"))


func select_car(car_id: String) -> bool:
	if not owns_car(car_id):
		return false
	data["selected_car"] = car_id
	return true


func currency() -> int:
	return int(data.get("currency", 0))


func add_currency(amount: int) -> void:
	data["currency"] = maxi(0, currency() + amount)


func owns_car(car_id: String) -> bool:
	return bool(data.get("owned_cars", {}).get(car_id, false))


func installed(car_id: String) -> Array:
	if not data["installed"].has(car_id):
		data["installed"][car_id] = []
	return data["installed"][car_id]


func condition(car_id: String) -> Dictionary:
	if not data["condition"].has(car_id):
		data["condition"][car_id] = {"engine": 0.0, "gearbox": 0.0, "tires": 0.0, "body": 0.0}
	return data["condition"][car_id]


func tuning(car_id: String) -> Dictionary:
	if not data["tuning"].has(car_id):
		data["tuning"][car_id] = default_tuning(car_id)
	return data["tuning"][car_id]


func paint(car_id: String) -> String:
	return str(data.get("paint", {}).get(car_id, "sunset"))


func settings() -> Dictionary:
	return data.get("settings", {})


func setting(key: String) -> bool:
	return bool(settings().get(key, false))


func set_setting(key: String, value: bool) -> void:
	if default_settings().has(key):
		data["settings"][key] = value


func flag(key: String) -> bool:
	return bool(data.get("flags", {}).get(key, false))


func set_flag(key: String, value: bool = true) -> void:
	data["flags"][key] = value


func stats() -> Dictionary:
	return data.get("stats", {})


# ------------------------------------------------------------------ garage
func summary(car_id: String = "") -> Dictionary:
	var cid := car_id if car_id != "" else selected_car()
	return BuildCalc.summary(cid, installed(cid), tuning(cid), condition(cid))


func buy_car(car_id: String) -> bool:
	if owns_car(car_id):
		select_car(car_id)
		return true
	if not GameData.cars.has(car_id):
		return false
	var car: Dictionary = GameData.cars[car_id]
	var price := int(car.get("price", 0))
	if currency() < price:
		return false
	add_currency(-price)
	data["owned_cars"][car_id] = true
	data["installed"][car_id] = []
	var bought: Dictionary = GameData.balance.get("bought_condition", {"engine": 18, "gearbox": 10, "tires": 22, "body": 14})
	data["condition"][car_id] = bought.duplicate()
	data["tuning"][car_id] = default_tuning(car_id)
	data["paint"][car_id] = car.get("paints", ["sunset"])[0]
	data["selected_car"] = car_id
	return true


func set_paint(car_id: String, paint_id: String) -> bool:
	if not owns_car(car_id):
		return false
	var car: Dictionary = GameData.cars.get(car_id, {})
	if not car.get("paints", []).has(paint_id):
		return false
	if paint_id == "midnight" and not data["owned_parts"].has("cos_paint_midnight"):
		return false
	data["paint"][car_id] = paint_id
	return true


func repair_cost(car_id: String, system: String) -> int:
	var rates: Dictionary = GameData.balance.get("economy", {}).get("repair_cost_per_wear", {})
	var rate := float(rates.get(system, 1.5))
	return int(ceil(float(condition(car_id).get(system, 0.0)) * rate))


func repair_all_cost(car_id: String) -> int:
	var total := 0
	for s in SYSTEMS:
		total += repair_cost(car_id, s)
	return total


func repair_system(car_id: String, system: String) -> bool:
	if not owns_car(car_id) or not SYSTEMS.has(system):
		return false
	var cost := repair_cost(car_id, system)
	if cost <= 0:
		return true
	if currency() < cost:
		return false
	add_currency(-cost)
	condition(car_id)[system] = 0.0
	return true


func repair_all(car_id: String) -> bool:
	var cost := repair_all_cost(car_id)
	if cost <= 0:
		return true
	if currency() < cost:
		return false
	add_currency(-cost)
	for s in SYSTEMS:
		condition(car_id)[s] = 0.0
	return true


func set_tuning(car_id: String, key: String, value: float) -> void:
	var t_bal: Dictionary = GameData.balance.get("sim", {}).get("tuning", {})
	var t := tuning(car_id)
	match key:
		"final_drive":
			t[key] = clampf(value, float(t_bal.get("final_drive_min", 3.2)), float(t_bal.get("final_drive_max", 4.9)))
		"tire_pressure":
			t[key] = clampf(value, float(t_bal.get("tire_pressure_min", 0.85)), float(t_bal.get("tire_pressure_max", 1.15)))
		"boost":
			t[key] = clampf(value, 0.0, 1.0)


# ------------------------------------------------------------------ parts
func owns_part(part_id: String) -> bool:
	return data["owned_parts"].has(part_id)


func part_installed_anywhere(part_id: String) -> String:
	for cid in data["installed"].keys():
		if data["installed"][cid] is Array and data["installed"][cid].has(part_id):
			return cid
	return ""


func buy_part(part_id: String) -> bool:
	if not GameData.parts.has(part_id) or owns_part(part_id):
		return false
	var price := int(GameData.parts[part_id].get("price", 0))
	if currency() < price:
		return false
	add_currency(-price)
	data["owned_parts"].append(part_id)
	return true


func install_block_reason(part_id: String, car_id: String) -> Dictionary:
	var part: Dictionary = GameData.parts.get(part_id, {})
	if part.is_empty():
		return {"code": "unknown", "names": []}
	if not owns_car(car_id):
		return {"code": "no_car", "names": []}
	var inst: Array = installed(car_id)
	if inst.has(part_id):
		return {"code": "already", "names": []}
	var compat: Array = part.get("compatible_chassis", ["*"])
	if not compat.has("*") and not compat.has(car_id):
		return {"code": "incompatible", "names": []}
	if not owns_part(part_id):
		return {"code": "not_owned", "names": []}
	var other := part_installed_anywhere(part_id)
	if other != "" and other != car_id:
		return {"code": "other_car", "names": [other]}
	var missing: Array = []
	for pre in part.get("prerequisites", []):
		if not inst.has(pre):
			missing.append(pre)
	if missing.size() > 0:
		return {"code": "prereq", "names": missing}
	var any_of: Array = part.get("requires_any", [])
	if any_of.size() > 0:
		var found := false
		for a in any_of:
			if inst.has(a):
				found = true
				break
		if not found:
			return {"code": "requires_any", "names": any_of}
	for c in part.get("conflicts", []):
		if inst.has(c):
			return {"code": "conflict", "names": [c]}
	return {"code": "", "names": []}


func can_install(part_id: String, car_id: String) -> bool:
	return str(install_block_reason(part_id, car_id).get("code", "")) == ""


func install_part(part_id: String, car_id: String) -> bool:
	if not can_install(part_id, car_id):
		return false
	installed(car_id).append(part_id)
	return true


func uninstall_part(part_id: String, car_id: String) -> bool:
	if not owns_car(car_id):
		return false
	var inst: Array = installed(car_id)
	if not inst.has(part_id):
		return false
	inst.erase(part_id)
	return true


func has_installed(part_id: String, car_id: String = "") -> bool:
	var cid := car_id if car_id != "" else selected_car()
	return installed(cid).has(part_id)


# ------------------------------------------------------------------ events
func event_state(event_id: String) -> Dictionary:
	if not data["events"].has(event_id):
		data["events"][event_id] = {"wins": 0, "attempts": 0, "best_et": 0.0, "best_speed": 0.0}
	return data["events"][event_id]


func event_won(event_id: String) -> bool:
	return int(event_state(event_id).get("wins", 0)) > 0


func series_wins(series_id: String) -> int:
	var n := 0
	for eid in GameData.series_events(series_id):
		if event_won(eid):
			n += 1
	return n


func series_unlocked(series_id: String) -> bool:
	if not GameData.series.has(series_id):
		return false
	var prev := ""
	var order := int(GameData.series[series_id].get("order", 1))
	for s in GameData.series_list:
		if int(GameData.series[s].get("order", 0)) == order - 1:
			prev = s
	if order <= 1 or prev == "":
		return true
	var needed := int(GameData.balance.get("series_unlock_wins", {}).get(series_id, 0))
	return series_wins(prev) >= needed


func event_unlocked(event_id: String) -> bool:
	var ev: Dictionary = GameData.events.get(event_id, {})
	if ev.is_empty():
		return false
	if not series_unlocked(ev["series"]):
		return false
	var req := str(ev.get("requires", ""))
	if req != "" and not event_won(req):
		return false
	return true


func series_claimed(series_id: String) -> bool:
	return bool(data["series_claimed"].get(series_id, false))


func start_event(event_id: String) -> bool:
	var ev: Dictionary = GameData.events.get(event_id, {})
	if ev.is_empty() or not event_unlocked(event_id):
		return false
	var fee := int(ev.get("entry_fee", 0))
	if currency() < fee:
		return false
	add_currency(-fee)
	return true


func apply_race_result(payload: Dictionary) -> Dictionary:
	var cid := selected_car()
	var sim_bal: Dictionary = GameData.balance.get("sim", {})
	var wear: Dictionary = sim_bal.get("wear", {})
	var per_race: Dictionary = wear.get("per_race", {})
	var cond := condition(cid)
	var is_test := bool(payload.get("test", false))
	var factor := float(wear.get("per_test_run", 0.25)) if is_test else 1.0
	for s in SYSTEMS:
		cond[s] = clampf(float(cond.get(s, 0.0)) + float(per_race.get(s, 0.0)) * factor, 0.0, 100.0)
	# aggressive driving wears the car a little faster
	var early := int(payload.get("early_shifts", 0))
	var overrev := int(payload.get("overrev_events", 0))
	if not is_test:
		cond["gearbox"] = clampf(float(cond["gearbox"]) + float(wear.get("bonus_shift_wear", 0.5)) * float(early), 0.0, 100.0)
		cond["engine"] = clampf(float(cond["engine"]) + float(wear.get("penalty_overrev_wear", 0.8)) * float(overrev), 0.0, 100.0)

	var time := float(payload.get("time", 0.0))
	var trap := float(payload.get("trap_speed", 0.0))
	var win := bool(payload.get("win", false))
	var stats: Dictionary = data["stats"]
	if is_test:
		data["stats"]["test_runs"] = int(data["stats"].get("test_runs", 0)) + 1
		var prev_best := float(stats.get("best_et", 0.0))
		var new_best_t := prev_best <= 0.0 or time < prev_best
		if new_best_t and time > 0.0:
			data["stats"]["best_et"] = time
		return {"reward": 0, "entry_fee": 0, "series_bonus": 0, "first_win": false, "new_best": new_best_t, "total": 0, "series_completed": false, "test": true}

	var eid := str(payload.get("event_id", ""))
	var ev: Dictionary = GameData.events.get(eid, {})
	if ev.is_empty():
		return {"reward": 0, "entry_fee": 0, "series_bonus": 0, "first_win": false, "new_best": false, "total": 0, "series_completed": false, "test": false}
	var st := event_state(eid)
	st["attempts"] = int(st.get("attempts", 0)) + 1
	var was_won := int(st.get("wins", 0)) > 0
	var prev_event_best := float(st.get("best_et", 0.0))
	var new_best := time > 0.0 and (prev_event_best <= 0.0 or time < prev_event_best - 1e-9)
	if new_best:
		st["best_et"] = time
		st["best_speed"] = maxf(float(st.get("best_speed", 0.0)), trap)
	elif trap > float(st.get("best_speed", 0.0)) and time > 0.0 and prev_event_best <= 0.0:
		st["best_speed"] = trap

	var reward := 0
	var first_win := false
	if win:
		first_win = not was_won
		st["wins"] = int(st.get("wins", 0)) + 1
		reward = int(ev.get("reward_win", 0)) if first_win else int(ev.get("reward_repeat", 0))
		if float(stats.get("best_et", 0.0)) <= 0.0 or time < float(stats.get("best_et", 0.0)):
			data["stats"]["best_et"] = time
		if int(ev.get("distance_m", 0)) == 402:
			if float(stats.get("best_402", 0.0)) <= 0.0 or time < float(stats.get("best_402", 0.0)):
				data["stats"]["best_402"] = time
	else:
		reward = int(ev.get("reward_loss", 0))
	data["stats"]["races"] = int(data["stats"].get("races", 0)) + 1
	if win:
		data["stats"]["wins"] = int(data["stats"].get("wins", 0)) + 1

	var series_bonus := 0
	var series_completed := false
	var sid := str(ev.get("series", ""))
	if win and not series_claimed(sid):
		var total_events := GameData.series_events(sid).size()
		if series_wins(sid) >= total_events:
			series_completed = true
			var bonuses: Dictionary = GameData.balance.get("economy", {}).get("series_bonus", {})
			series_bonus = int(bonuses.get(sid, 0))
			data["series_claimed"][sid] = true
	add_currency(reward + series_bonus)
	return {
		"reward": reward, "entry_fee": int(ev.get("entry_fee", 0)), "series_bonus": series_bonus,
		"first_win": first_win, "new_best": new_best, "total": reward + series_bonus,
		"series_completed": series_completed, "series": sid, "test": false
	}


func to_dict() -> Dictionary:
	return data
