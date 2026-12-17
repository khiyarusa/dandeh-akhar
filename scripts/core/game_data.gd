class_name GameData
extends RefCounted
## Read-only access to the JSON data files and Persian localization table.

const DATA_DIR := "res://data/"

static var _loaded := false
static var cars: Dictionary = {}
static var car_order: Array = []
static var paints: Dictionary = {}
static var parts: Dictionary = {}
static var part_order: Array = []
static var categories: Array = []
static var series_list: Array = []
static var series: Dictionary = {}
static var events: Dictionary = {}
static var event_order: Array = []
static var opponents: Dictionary = {}
static var balance: Dictionary = {}
static var loc: Dictionary = {}
static var missing_keys: Array = []
static var load_error := ""
static var manifest: Dictionary = {}


static func load_all(force: bool = false) -> bool:
	if _loaded and not force:
		return load_error == ""
	_loaded = true
	missing_keys.clear()
	load_error = ""
	var cars_doc := _read_json("cars.json")
	var parts_doc := _read_json("parts.json")
	var events_doc := _read_json("events.json")
	var opp_doc := _read_json("opponents.json")
	balance = _read_json("balance/core.json")
	loc = _read_json("localization/fa.json")
	manifest = _read_json_path("res://assets/generated/manifest.json")
	if load_error != "":
		return false
	cars.clear(); car_order.clear(); paints.clear()
	for c in cars_doc.get("cars", []):
		cars[c["id"]] = c
		car_order.append(c["id"])
	paints = cars_doc.get("paints", {})
	parts.clear(); part_order.clear(); categories.clear()
	for cat in parts_doc.get("categories", []):
		categories.append(cat)
	for p in parts_doc.get("parts", []):
		parts[p["id"]] = p
		part_order.append(p["id"])
	series_list.clear(); series.clear(); events.clear(); event_order.clear(); opponents.clear()
	for s in events_doc.get("series", []):
		series[s["id"]] = s
		series_list.append(s["id"])
	for e in events_doc.get("events", []):
		events[e["id"]] = e
		event_order.append(e["id"])
	for o in opp_doc.get("opponents", []):
		opponents[o["id"]] = o
	return load_error == ""


static func _read_json(rel: String) -> Dictionary:
	return _read_json_path(DATA_DIR + rel)


static func _read_json_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		load_error = "missing " + path
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		load_error = "unreadable " + path
		return {}
	var parser := JSON.new()
	if parser.parse(f.get_as_text()) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		load_error = "invalid json " + path
		return {}
	return parser.data


static func tr_key(key: String, args: Array = []) -> String:
	if not loc.has(key):
		if not missing_keys.has(key):
			missing_keys.append(key)
		return key
	var s: String = loc[key]
	for i in args.size():
		s = s.replace("{" + str(i) + "}", str(args[i]))
	return s


static func has_key(key: String) -> bool:
	return loc.has(key)


static func fa_digits(text: String) -> String:
	const LATIN := "0123456789"
	const PERSIAN := "۰۱۲۳۴۵۶۷۸۹"
	var out := ""
	for ch in text:
		var idx := LATIN.find(ch)
		out += PERSIAN[idx] if idx >= 0 else ch
	return out


static func num(value: float, decimals: int = 0, grouping: bool = false) -> String:
	var s := String.num(value, decimals)
	if decimals > 0:
		while s.ends_with("0"):
			s = s.substr(0, s.length() - 1)
		if s.ends_with("."):
			s = s.substr(0, s.length() - 1)
	return fa_digits(group_number(s) if grouping else s)


static func int_num(value: int, grouping: bool = true) -> String:
	return num(float(value), 0, grouping)


static func group_number(s: String) -> String:
	var neg := s.begins_with("-")
	if neg:
		s = s.substr(1)
	var dot := s.find(".")
	var whole := s if dot < 0 else s.substr(0, dot)
	var rest := "" if dot < 0 else s.substr(dot)
	var out := ""
	var count := 0
	for i in range(whole.length() - 1, -1, -1):
		out = whole[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "٬" + out
	return ("-" if neg else "") + out + rest


static func money(value: int) -> String:
	return int_num(value, true) + " " + tr_key("currency")


static func percent(frac: float, decimals: int = 0) -> String:
	return num(frac * 100.0, decimals) + "٪"


static func part_name(part_id: String) -> String:
	var p: Dictionary = parts.get(part_id, {})
	return tr_key(p.get("name_key", part_id))


static func part_names(ids: Array) -> String:
	var names: Array = []
	for id in ids:
		names.append(part_name(id))
	return "، ".join(names)


static func car_name(car_id: String) -> String:
	return tr_key(cars.get(car_id, {}).get("name_key", car_id))


static func event_name(event_id: String) -> String:
	return tr_key(events.get(event_id, {}).get("name_key", event_id))


static func opponent_name(oid: String) -> String:
	return tr_key(opponents.get(oid, {}).get("name_key", oid))


static func series_name(sid: String) -> String:
	return tr_key(series.get(sid, {}).get("name_key", sid))


static func category_name(cid: String) -> String:
	for c in categories:
		if c["id"] == cid:
			return tr_key(c["name_key"])
	return cid


static func paint_name(pid: String) -> String:
	if paints.has(pid):
		return tr_key("paint_%s" % pid)
	return pid


static func paint_hex(pid: String) -> Color:
	return Color(paints.get(pid, {}).get("hex", "#888888"))


static func category_parts(cat_id: String) -> Array:
	var out: Array = []
	for id in part_order:
		if parts[id]["category"] == cat_id:
			out.append(id)
	return out


static func series_events(sid: String) -> Array:
	var out: Array = []
	for id in event_order:
		if events[id]["series"] == sid:
			out.append(id)
	return out


static func event_distance_text(m: int) -> String:
	return tr_key("distance_m", [num(float(m))])


static func reset() -> void:
	_loaded = false
	cars.clear(); car_order.clear(); parts.clear(); part_order.clear()
	events.clear(); event_order.clear(); opponents.clear(); series.clear()
	loc.clear(); balance.clear(); manifest.clear(); missing_keys.clear(); load_error = ""


static func car_visual(car_id: String) -> Dictionary:
	return manifest.get("cars", {}).get(car_id, {})


static func bg(rel_key: String) -> String:
	return "res://assets/generated/" + str(manifest.get("bg", {}).get(rel_key, ""))
