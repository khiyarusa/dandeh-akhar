class_name DataValidator
extends RefCounted

const CATALOGS := ["cars", "parts", "events", "opponents"]
const REQUIRED_FIELDS := {
	"cars": ["id", "name_key", "description_key", "mass_kg", "wheel_radius_m", "visual_layer", "visual_asset", "compatible_parts"],
	"parts": ["id", "name_key", "description_key", "category", "compatible_chassis", "price", "mass_kg", "modifiers", "prerequisites", "conflicts", "visual_layer", "visual_asset", "rarity", "tradeoff_key"],
	"events": ["id", "name_key", "mode", "distance_m", "opponent_id", "unlock", "reward"],
	"opponents": ["id", "name_key", "reaction_delay_s", "launch_quality", "shift_point_rpm", "error_band", "seed"]
}

static func validate_all() -> Array[String]:
	var errors: Array[String] = []
	var catalogs: Dictionary = {}
	var ids: Dictionary = {}

	for category: String in CATALOGS:
		var records: Array[Dictionary] = []
		var paths := _json_paths("res://data/%s" % category)
		if paths.is_empty():
			errors.append("empty catalog: %s" % category)
		for path: String in paths:
			var record = _read_json(path, errors)
			if not record is Dictionary:
				continue
			var item: Dictionary = record
			_validate_fields(category, path, item, errors)
			var item_id := str(item.get("id", ""))
			if item_id.is_empty():
				continue
			if ids.has(item_id):
				errors.append("duplicate id %s in %s and %s" % [item_id, ids[item_id], path])
			else:
				ids[item_id] = path
			records.append(item)
		catalogs[category] = records

	_validate_localization(catalogs, errors)
	_validate_references(catalogs, errors)
	_validate_prerequisite_cycles(catalogs.get("parts", []), errors)
	return errors

static func _json_paths(directory: String) -> Array[String]:
	var paths: Array[String] = []
	var dir := DirAccess.open(directory)
	if dir == null:
		return paths
	for file_name: String in dir.get_files():
		if file_name.ends_with(".json"):
			paths.append(directory.path_join(file_name))
	paths.sort()
	return paths

static func _read_json(path: String, errors: Array[String]):
	if not FileAccess.file_exists(path):
		errors.append("missing JSON: %s" % path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("cannot read JSON: %s" % path)
		return null
	var value = JSON.parse_string(file.get_as_text())
	if value == null:
		errors.append("invalid JSON: %s" % path)
	return value

static func _validate_fields(category: String, path: String, item: Dictionary, errors: Array[String]) -> void:
	for field: String in REQUIRED_FIELDS[category]:
		if not item.has(field):
			errors.append("%s missing %s" % [path, field])
	var item_id := str(item.get("id", ""))
	if not item_id.is_empty() and not _is_snake_case(item_id):
		errors.append("%s id is not snake_case: %s" % [path, item_id])
	var numeric_fields: Array[String] = []
	match category:
		"cars": numeric_fields = ["mass_kg", "wheel_radius_m"]
		"parts": numeric_fields = ["price", "mass_kg"]
		"events": numeric_fields = ["distance_m"]
		"opponents": numeric_fields = ["reaction_delay_s", "launch_quality", "shift_point_rpm", "error_band", "seed"]
	for field: String in numeric_fields:
		if not item.has(field):
			continue
		var value = item[field]
		if not (value is int or value is float) or is_nan(float(value)) or is_inf(float(value)):
			errors.append("%s %s is not finite numeric" % [path, field])
		elif float(value) < 0.0:
			errors.append("%s %s is negative" % [path, field])
	if item.has("mass_kg") and float(item["mass_kg"]) > 5000.0:
		errors.append("%s mass is absurd" % path)
	if item.has("distance_m") and (float(item["distance_m"]) < 10.0 or float(item["distance_m"]) > 10000.0):
		errors.append("%s distance is outside supported range" % path)
	if item.has("visual_asset"):
		var asset_path := str(item["visual_asset"])
		if not asset_path.begins_with("res://") or not FileAccess.file_exists(asset_path):
			errors.append("%s broken visual asset path: %s" % [path, asset_path])

static func _validate_localization(catalogs: Dictionary, errors: Array[String]) -> void:
	var localization = _read_json("res://data/localization/fa.json", errors)
	if not localization is Dictionary:
		return
	for category: String in catalogs:
		for item: Dictionary in catalogs[category]:
			for field: String in ["name_key", "description_key", "tradeoff_key"]:
				if item.has(field) and not localization.has(str(item[field])):
					errors.append("missing localization key %s" % item[field])

static func _is_snake_case(value: String) -> bool:
	var expression := RegEx.new()
	if expression.compile("^[a-z][a-z0-9_]*$") != OK:
		return false
	return expression.search(value) != null

static func _validate_references(catalogs: Dictionary, errors: Array[String]) -> void:
	var cars: Dictionary = _index_by_id(catalogs.get("cars", []))
	var parts: Dictionary = _index_by_id(catalogs.get("parts", []))
	var opponents: Dictionary = _index_by_id(catalogs.get("opponents", []))
	for item: Dictionary in catalogs.get("cars", []):
		for part_id in item.get("compatible_parts", []):
			if not parts.has(str(part_id)):
				errors.append("car %s references missing part %s" % [item.get("id"), part_id])
	for item: Dictionary in catalogs.get("parts", []):
		for chassis_id in item.get("compatible_chassis", []):
			if not cars.has(str(chassis_id)):
				errors.append("part %s references missing chassis %s" % [item.get("id"), chassis_id])
		for reference_id in item.get("prerequisites", []) + item.get("conflicts", []):
			if not parts.has(str(reference_id)):
				errors.append("part %s references missing part %s" % [item.get("id"), reference_id])
	for item: Dictionary in catalogs.get("events", []):
		if not opponents.has(str(item.get("opponent_id", ""))):
			errors.append("event %s references missing opponent %s" % [item.get("id"), item.get("opponent_id")])

static func _index_by_id(records: Array) -> Dictionary:
	var result: Dictionary = {}
	for item: Dictionary in records:
		result[str(item.get("id", ""))] = item
	return result

static func _validate_prerequisite_cycles(records: Array, errors: Array[String]) -> void:
	var graph: Dictionary = {}
	for item: Dictionary in records:
		graph[str(item.get("id", ""))] = item.get("prerequisites", [])
	var state: Dictionary = {}
	for item_id: String in graph:
		_visit_prerequisites(item_id, graph, state, [], errors)

static func _visit_prerequisites(item_id: String, graph: Dictionary, state: Dictionary, stack: Array, errors: Array[String]) -> void:
	var current_state: int = int(state.get(item_id, 0))
	if current_state == 2:
		return
	if current_state == 1:
		errors.append("prerequisite cycle: %s -> %s" % [" -> ".join(stack), item_id])
		return
	state[item_id] = 1
	stack.append(item_id)
	for prerequisite in graph.get(item_id, []):
		var prerequisite_id := str(prerequisite)
		if graph.has(prerequisite_id):
			_visit_prerequisites(prerequisite_id, graph, state, stack, errors)
	stack.pop_back()
	state[item_id] = 2
