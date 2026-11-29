class_name SaveTransfer
extends RefCounted

# Moves the city save in and out of the game: to any place the player picks
# (including Google Drive through the system file picker), plus automatic
# rolling backups so a bad import or a crash never costs the whole city.

const Simulation = preload("res://scripts/simulation.gd")
const BACKUP_DIR := "user://backups"
const KEEP_BACKUPS := 6
const CHECK_PATH := "user://import_check.json"

static func read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text

static func write_text(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true

static func export_name() -> String:
	var stamp := Time.get_datetime_dict_from_system()
	return "fix_my_town_%04d-%02d-%02d_%02d%02d.json" % [stamp.year, stamp.month, stamp.day, stamp.hour, stamp.minute]

# Returns {"ok": bool, "stage": int, "budget": int} for a candidate save text.
static func inspect(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK:
		return {"ok": false}
	var parsed: Variant = json.data
	if not parsed is Dictionary or not parsed.has("version") or not parsed.has("campaign_stage"):
		return {"ok": false}
	if not write_text(CHECK_PATH, text):
		return {"ok": false}
	var probe := Simulation.new(false)
	probe.save_path = CHECK_PATH
	var loaded := probe.load_game()
	DirAccess.remove_absolute(CHECK_PATH)
	if not loaded:
		return {"ok": false}
	return {"ok": true, "stage": int(probe.campaign_stage), "budget": int(probe.budget)}

static func make_backup(save_path: String, label := "auto") -> String:
	var text := read_text(save_path)
	if text == "":
		return ""
	DirAccess.make_dir_recursive_absolute(BACKUP_DIR)
	var stamp := Time.get_datetime_dict_from_system()
	var name := "%s_%04d%02d%02d_%02d%02d%02d.json" % [label, stamp.year, stamp.month, stamp.day, stamp.hour, stamp.minute, stamp.second]
	var path := BACKUP_DIR + "/" + name
	if not write_text(path, text):
		return ""
	prune_backups()
	return path

static func backups() -> Array:
	var names: Array = []
	var directory := DirAccess.open(BACKUP_DIR)
	if directory == null:
		return names
	for file_name in directory.get_files():
		if file_name.ends_with(".json"):
			names.append(file_name)
	names.sort()
	names.reverse()
	return names

static func prune_backups() -> void:
	var names := backups()
	var auto_seen := 0
	for file_name: String in names:
		if file_name.begins_with("before_import"):
			continue
		auto_seen += 1
		if auto_seen > KEEP_BACKUPS:
			DirAccess.remove_absolute(BACKUP_DIR + "/" + file_name)

# Validates the text, keeps a safety copy of the current save, then replaces it.
static func import_text(text: String, save_path: String) -> Dictionary:
	var info := inspect(text)
	if not bool(info.get("ok", false)):
		return {"ok": false, "reason": "invalid"}
	make_backup(save_path, "before_import")
	if not write_text(save_path, text):
		return {"ok": false, "reason": "write"}
	return info

static func export_to(path: String, save_path: String) -> bool:
	var text := read_text(save_path)
	return text != "" and write_text(path, text)
