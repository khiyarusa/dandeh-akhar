class_name SaveSystem
extends RefCounted
## Versioned, atomic local save with backup recovery. A corrupt save is never
## silently deleted: it is copied to save.corrupt.json before anything else.

const SAVE_NAME := "save.json"
const BAK_NAME := "save.bak"
const TMP_NAME := "save.tmp"
const CORRUPT_NAME := "save.corrupt.json"


static func resolve_dir(base_dir: String) -> String:
	if base_dir.begins_with("user://") or base_dir.begins_with("res://"):
		return ProjectSettings.globalize_path(base_dir)
	return base_dir


static func save_path(base_dir: String = "user://") -> String:
	return resolve_dir(base_dir).path_join(SAVE_NAME)


static func load_profile(base_dir: String = "user://") -> Dictionary:
	var base := resolve_dir(base_dir)
	if not DirAccess.dir_exists_absolute(base):
		DirAccess.make_dir_recursive_absolute(base)
	var sp := base.path_join(SAVE_NAME)
	var bp := base.path_join(BAK_NAME)
	if FileAccess.file_exists(sp):
		var r := _read_file(sp)
		if bool(r.get("ok", false)):
			return {"ok": true, "profile": r["profile"], "status": "ok", "error": ""}
		# unreadable or invalid: keep a copy, then try the backup
		_preserve_corrupt(sp, base)
		if FileAccess.file_exists(bp):
			var r2 := _read_file(bp)
			if bool(r2.get("ok", false)):
				var prof: Dictionary = r2["profile"]
				var w := save_profile(prof, base_dir)
				return {"ok": bool(w.get("ok", false)), "profile": prof, "status": "recovered_backup", "error": str(r.get("error", ""))}
		var fresh := GameProfile.migrate(GameProfile.new_profile())
		var w2 := save_profile(fresh, base_dir)
		return {"ok": true, "profile": fresh, "status": "corrupt", "error": str(r.get("error", "")) + ("" if bool(w2.get("ok", false)) else " / save: " + str(w2.get("error", "")))}
	if FileAccess.file_exists(bp):
		var rb := _read_file(bp)
		if bool(rb.get("ok", false)):
			var profb: Dictionary = rb["profile"]
			save_profile(profb, base_dir)
			return {"ok": true, "profile": profb, "status": "recovered_backup", "error": "save.json was missing"}
	var fresh2 := GameProfile.migrate(GameProfile.new_profile())
	return {"ok": true, "profile": fresh2, "status": "new", "error": ""}


static func save_profile(profile: Dictionary, base_dir: String = "user://") -> Dictionary:
	var base := resolve_dir(base_dir)
	if not DirAccess.dir_exists_absolute(base):
		var mk := DirAccess.make_dir_recursive_absolute(base)
		if mk != OK:
			return {"ok": false, "error": "cannot create save directory"}
	var sp := base.path_join(SAVE_NAME)
	var bp := base.path_join(BAK_NAME)
	var tp := base.path_join(TMP_NAME)
	var payload := profile.duplicate(true)
	payload["version"] = GameProfile.CURRENT_VERSION
	var text := JSON.stringify(payload, "\t")
	var f := FileAccess.open(tp, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "cannot open temp save (%d)" % FileAccess.get_open_error()}
	f.store_string(text)
	f.flush()
	f.close()
	# verify what was actually written
	var check := _read_file(tp)
	if not bool(check.get("ok", false)):
		return {"ok": false, "error": "verification failed: " + str(check.get("error", ""))}
	if FileAccess.file_exists(sp):
		if FileAccess.file_exists(bp):
			DirAccess.remove_absolute(bp)
		var r1 := DirAccess.rename_absolute(sp, bp)
		if r1 != OK:
			return {"ok": false, "error": "cannot rotate backup (%d)" % r1}
	var r2 := DirAccess.rename_absolute(tp, sp)
	if r2 != OK:
		# try to restore the previous save
		if FileAccess.file_exists(bp) and not FileAccess.file_exists(sp):
			DirAccess.rename_absolute(bp, sp)
		return {"ok": false, "error": "cannot replace save (%d)" % r2}
	return {"ok": true, "error": ""}


static func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "missing file"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "unreadable file (%d)" % FileAccess.get_open_error()}
	var text := f.get_as_text()
	f.close()
	if text.strip_edges() == "":
		return {"ok": false, "error": "empty file"}
	var parser := JSON.new()
	var perr := parser.parse(text)
	if perr != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "invalid JSON"}
	var d: Dictionary = parser.data
	if not d.has("version"):
		return {"ok": false, "error": "missing version"}
	var ver := int(d.get("version", 0))
	if ver > GameProfile.CURRENT_VERSION:
		return {"ok": false, "error": "save is from a newer version"}
	if not d.has("currency") or not d.has("owned_cars"):
		return {"ok": false, "error": "missing required fields"}
	var migrated := GameProfile.migrate(d)
	return {"ok": true, "profile": migrated, "error": ""}


static func _preserve_corrupt(save_path_str: String, base: String) -> void:
	var cp := base.path_join(CORRUPT_NAME)
	if FileAccess.file_exists(cp):
		DirAccess.remove_absolute(cp)
	DirAccess.copy_absolute(save_path_str, cp)


static func clear_all(base_dir: String = "user://") -> void:
	var base := resolve_dir(base_dir)
	for n in [SAVE_NAME, BAK_NAME, TMP_NAME, CORRUPT_NAME]:
		var p := base.path_join(n)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
