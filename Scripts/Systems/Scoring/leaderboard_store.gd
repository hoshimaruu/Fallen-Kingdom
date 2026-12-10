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

static func _read_database() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {"schema_version": SCHEMA_VERSION, "entries": []}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("[LEADERBOARD] Cannot open saved data.")
		return {}
	var parser := JSON.new()
	var result := parser.parse(file.get_as_text())
	file.close()
	if result != OK or not parser.data is Dictionary:
		push_error("[LEADERBOARD] Invalid JSON; existing file preserved.")
		return {}
	var data: Dictionary = parser.data
	if int(data.get("schema_version", -1)) != SCHEMA_VERSION or not data.get("entries") is Array:
		push_error("[LEADERBOARD] Unsupported schema; existing file preserved.")
		return {}
	for entry in data["entries"]:
		if not entry is Dictionary:
			push_error("[LEADERBOARD] Invalid entry; existing file preserved.")
			return {}
	return data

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
	var database := _read_database()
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
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[LEADERBOARD] Cannot write temporary save.")
		return false
	file.store_string(JSON.stringify(database, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_error("[LEADERBOARD] Write failed; previous data preserved.")
		return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
	if result != OK:
		push_error("[LEADERBOARD] Could not commit save: %d" % result)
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
