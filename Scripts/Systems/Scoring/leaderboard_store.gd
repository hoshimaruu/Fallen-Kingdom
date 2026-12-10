extends RefCounted
## Local leaderboard storage. Test entries are retained and explicitly tagged.
const SAVE_PATH := "user://leaderboards.json"
const TEMP_PATH := "user://leaderboards.json.tmp"
const SCHEMA_VERSION := 1
const Recruitment = preload("res://Scripts/Systems/story_recruitment.gd")

static func new_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

static func historical_parties(root: Window, preview: bool = false) -> Dictionary:
	var p1: Array[String] = ["knight"]
	var p2: Array[String] = ["archer"]
	var choice: String = "mage" if preview else String(root.get_meta(Recruitment.P1_RECRUIT_KEY, ""))
	if choice in ["mage", "healer"]:
		p1.append(choice)
		p2.append("healer" if choice == "mage" else "mage")
	return {"1": p1, "2": p2}

static func _empty_database() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "entries": []}

static func _read_database(recover_invalid: bool = false) -> Dictionary:
	var path := SAVE_PATH
	# Recover a previous committed file if replacement was interrupted.
	if not FileAccess.file_exists(path):
		if FileAccess.file_exists(SAVE_PATH + ".previous"):
			path = SAVE_PATH + ".previous"
		else:
			return _empty_database()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("[LEADERBOARD] Cannot open saved data: %d" % FileAccess.get_open_error())
		return {}
	var raw := file.get_as_text()
	file.close()
	if raw.strip_edges().is_empty():
		return _empty_database()
	var parser := JSON.new()
	var result := parser.parse(raw)
	var data: Dictionary = {}
	if result == OK and parser.data is Dictionary:
		data = parser.data
		var version: Variant = data.get("schema_version", -1)
		var version_number: int = int(version) if typeof(version) in [TYPE_INT, TYPE_FLOAT] else -1
		if version_number > SCHEMA_VERSION:
			push_error("[LEADERBOARD] Newer schema; file preserved.")
			return {}
		if version_number == SCHEMA_VERSION and data.get("entries") is Array:
			var valid: Array = []
			for entry in data["entries"]:
				if _valid_entry(entry):
					valid.append(entry)
			if valid.size() == data["entries"].size():
				return data
			# Salvage valid rows without destroying the original.
			if not recover_invalid:
				data["entries"] = valid
				return data
			if not _backup_invalid(path):
				return {}
			data["entries"] = valid
			return data
	if not recover_invalid:
		push_warning("[LEADERBOARD] Unreadable JSON; next save can recover it.")
		return {}
	if not _backup_invalid(path):
		return {}
	return _empty_database()

static func _valid_entry(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	for key in ["total", "active_seconds", "stages", "bosses"]:
		if typeof(entry.get(key, 0)) not in [TYPE_INT, TYPE_FLOAT]:
			return false
	return true

static func _backup_invalid(path: String) -> bool:
	var backup := SAVE_PATH + ".corrupt-" + new_id() + ".bak"
	var err := DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup))
	if err != OK:
		push_error("[LEADERBOARD] Recovery backup failed: %d. Original preserved." % err)
		return false
	push_warning("[LEADERBOARD] Backed up invalid data to " + backup)
	return true

static func has_clearable_data() -> bool:
	var data := _read_database()
	return (data.is_empty() and (FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_PATH + ".previous"))) or not data.get("entries", []).is_empty()

static func clear_all_records() -> bool:
	# Explicitly confirmed by the UI; this resets only the leaderboard.
	return _write_database(_empty_database())

static func _write_database(database: Dictionary) -> bool:
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[LEADERBOARD] Cannot write temporary save: %d" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(database, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_error("[LEADERBOARD] Write failed: %d. Previous data preserved." % write_error)
		return false
	var target := ProjectSettings.globalize_path(SAVE_PATH)
	var temporary := ProjectSettings.globalize_path(TEMP_PATH)
	var previous := target + ".previous"
	var err := DirAccess.rename_absolute(temporary, target)
	if err != OK and FileAccess.file_exists(SAVE_PATH):
		# Some filesystems reject replacing an existing file. Move it out
		# of the way only after the replacement has been written and flushed.
		if FileAccess.file_exists(SAVE_PATH + ".previous"):
			push_error("[LEADERBOARD] Existing recovery file; replacement aborted.")
			return false
		var moved := DirAccess.rename_absolute(target, previous)
		if moved != OK:
			push_error("[LEADERBOARD] Cannot protect previous save: %d" % moved)
			return false
		err = DirAccess.rename_absolute(temporary, target)
		if err != OK:
			var restored := DirAccess.rename_absolute(previous, target)
			push_error("[LEADERBOARD] Commit failed: %d; rollback: %d" % [err, restored])
			return false
	if err != OK:
		push_error("[LEADERBOARD] Could not commit save: %d" % err)
		return false
	if FileAccess.file_exists(SAVE_PATH + ".previous"):
		var cleanup := DirAccess.remove_absolute(previous)
		if cleanup != OK:
			push_warning("[LEADERBOARD] Could not remove recovery file: %d" % cleanup)
	return true

## Display and persist a safe team name, including older unnamed test entries.
static func normalized_team_name(entry: Dictionary) -> String:
	var raw: Variant = entry.get("team_name", null)
	if not raw is String:
		return "N/A"
	var name_value: String = raw.strip_edges()
	if name_value.is_empty():
		return "N/A"
	if bool(entry.get("direct_test_run", false)) and name_value == "Direct scene test":
		return "N/A"
	return name_value

static func save_report(report: Dictionary, run_id: String, source: String, parties: Dictionary) -> bool:
	if run_id.is_empty() or source not in ["campaign", "debug", "preview"]:
		return false
	var database := _read_database(true)
	if database.is_empty():
		return false
	var entry: Dictionary = report.duplicate(true)
	entry["team_name"] = normalized_team_name(entry)
	# JSON object keys must be strings. Normalize player and title keys explicitly.
	for key in ["players", "player_titles"]:
		var original: Dictionary = entry.get(key, {})
		entry[key] = {"1": original.get(1, original.get("1", {} if key == "players" else [])),
			"2": original.get(2, original.get("2", {} if key == "players" else []))}
	var now: String = Time.get_datetime_string_from_system(true) + "Z"
	entry["run_id"] = run_id
	entry["source"] = source
	entry["is_test"] = source != "campaign"
	entry["historical_party"] = parties.duplicate(true)
	entry["saved_at"] = now
	entry["created_at"] = now
	var entries: Array = database["entries"]
	var replaced := false
	for i in range(entries.size()):
		if String(entries[i].get("run_id", "")) == run_id:
			entry["created_at"] = entries[i].get("created_at", now)
			entries[i] = entry
			replaced = true
			break
	if not replaced:
		entries.append(entry)
	if not _write_database(database):
		return false
	print("[LEADERBOARD] Saved ", source, " | ", entry.get("team_name", ""), " | score: ", entry.get("total", 0), " | ", ProjectSettings.globalize_path(SAVE_PATH))
	return true

static func get_entries(include_tests: bool = true) -> Array:
	var database := _read_database()
	var entries: Array = database.get("entries", [])
	var result: Array = []
	for entry in entries:
		if include_tests or (String(entry.get("source", "")) == "campaign" and bool(entry.get("complete", false))):
			var display_entry: Dictionary = entry.duplicate(true)
			display_entry["team_name"] = normalized_team_name(display_entry)
			result.append(display_entry)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("total", 0)) != int(b.get("total", 0)):
			return int(a.get("total", 0)) > int(b.get("total", 0))
		if float(a.get("active_seconds", 0.0)) != float(b.get("active_seconds", 0.0)):
			return float(a.get("active_seconds", 0.0)) < float(b.get("active_seconds", 0.0))
		return String(a.get("run_id", "")) < String(b.get("run_id", ""))
	)
	return result
