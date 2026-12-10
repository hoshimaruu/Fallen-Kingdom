extends Node
## Single run, in memory. IDs are human controllers, never character instances.
const LeaderboardStore = preload("res://Scripts/Systems/Scoring/leaderboard_store.gd")
const ScoreCalculator = preload("res://Scripts/Systems/Scoring/score_calculator.gd")
const RankCalculator = preload("res://Scripts/Systems/Scoring/rank_calculator.gd")
const SOURCE_KEY: StringName = &"fk_stats_owner"
const RUN_KEY: StringName = &"fk_stats_run"
const STAT_KEYS: Array[String] = [
	"damage_dealt", "damage_received", "enemies_eliminated", "effective_healing",
	"damage_blocked", "damage_dodged", "successful_hits", "skills_used", "deaths"
]
var debug_enabled: bool = true
var active: bool = false
var completed: bool = false
var clock_stopped: bool = false
var direct_test_run: bool = false
var run_id: int = 0
var leaderboard_run_id: String = ""
var team_name: String = ""
var players: Dictionary = {}
var stages: Dictionary = {}
var bosses: Dictionary = {}
var team_wipes: int = 0
var boss_retries: int = 0
var active_seconds: float = 0.0
var _last_map: String = ""
var _wipe_latched: bool = false
var _final_save_ok: bool = false

func _blank_player() -> Dictionary:
	var row: Dictionary = {}
	for key in STAT_KEYS:
		row[key] = 0
	return row

func begin_run(name_value: String, direct: bool = false) -> void:
	run_id += 1
	leaderboard_run_id = LeaderboardStore.new_id()
	_final_save_ok = false
	active = true
	completed = false
	clock_stopped = false
	direct_test_run = direct
	team_name = name_value
	players = {1: _blank_player(), 2: _blank_player()}
	stages.clear()
	bosses.clear()
	team_wipes = 0
	boss_retries = 0
	active_seconds = 0.0
	_last_map = ""
	_wipe_latched = false
	if debug_enabled:
		print("[SCORE] New run: ", team_name, " | direct test: ", direct_test_run)

func cancel_run() -> void:
	active = false
	clock_stopped = true

func _map_id() -> String:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return ""
	var path: String = scene.scene_file_path.to_lower()
	for id in ["map_1", "map_2", "map_3"]:
		if path.ends_with("/" + id + ".tscn") or path.ends_with("/" + id + ".scn"):
			return id
	return ""

func _ensure_run() -> bool:
	if _map_id().is_empty():
		return false
	if completed or clock_stopped:
		return false
	if not active:
		begin_run("Direct scene test", true)
	return true

func _process(delta: float) -> void:
	var map_id: String = _map_id()
	if map_id.is_empty():
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path.to_lower().ends_with("/main_menu.tscn"):
			if active and not _last_map.is_empty():
				cancel_run()
		return
	if not _ensure_run():
		return
	if _last_map != map_id:
		_last_map = map_id
		if debug_enabled:
			print("[SCORE] Entered ", map_id)
	if get_tree().paused:
		return
	if _wipe_latched:
		for player in get_tree().get_nodes_in_group("players"):
			if player.get("controlled") == true and player.get("dead") != true:
				_wipe_latched = false
				break
	var scene: Node = get_tree().current_scene
	var hud: Node = scene.get_node_or_null("GameplayHUD")
	if hud != null:
		if hud.get("_cinematic_hold") == true or hud.get("_phase") != "visible":
			return
		if hud.has_method("_can_draw") and not hud.call("_can_draw"):
			return
	# Control is disabled throughout cutscenes; do not count respawn/wipe modal time.
	for player in get_tree().get_nodes_in_group("players"):
		if is_instance_valid(player) and player.get("controlled") == true and player.get("dead") != true and player.is_physics_processing():
			active_seconds += delta
			break

func _unhandled_key_input(event: InputEvent) -> void:
	if debug_enabled and not _map_id().is_empty() and event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.shift_pressed and event.physical_keycode == KEY_P:
		print_report("Manual debug")
		if active or completed:
			save_leaderboard_snapshot()
		get_viewport().set_input_as_handled()

func _add(id: int, key: String, value: int) -> void:
	if value <= 0 or id not in [1, 2] or not _ensure_run():
		return
	players[id][key] += value

func record_skill(id: int) -> void:
	_add(id, "skills_used", 1)

func record_received(id: int, value: int) -> void:
	_add(id, "damage_received", value)

func record_block(id: int, value: int) -> void:
	_add(id, "damage_blocked", value)

func record_dodge(id: int, value: int) -> void:
	_add(id, "damage_dodged", value)

func record_heal(id: int, value: int) -> void:
	_add(id, "effective_healing", value)

func record_death(id: int) -> void:
	_add(id, "deaths", 1)
	if id not in [1, 2] or not _ensure_run():
		return
	var dead_ids: Dictionary = {}
	for player in get_tree().get_nodes_in_group("players"):
		if player.get("controlled") == true and player.get("dead") == true:
			var owner_id: int = int(player.get("player_id"))
			if owner_id in [1, 2]:
				dead_ids[owner_id] = true
	if dead_ids.size() == 2:
		record_wipe()
	else:
		_wipe_latched = false

func tag_source(source: Node, id: int) -> void:
	if not is_instance_valid(source):
		return
	if not active and not completed and not clock_stopped:
		_ensure_run()
	source.set_meta(SOURCE_KEY, id if id in [1, 2] else 0)
	source.set_meta(RUN_KEY, run_id)

func source_id(source: Node) -> int:
	if not is_instance_valid(source):
		return 0
	if source.has_meta(SOURCE_KEY):
		return int(source.get_meta(SOURCE_KEY)) if int(source.get_meta(RUN_KEY, -1)) == run_id else 0
	return 0

func hit(target: Node, damage: int, id: int) -> void:
	if not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	var count: bool = id in [1, 2] and target.is_in_group("enemies") and target.get("dead") != true and _ensure_run()
	var before: int = int(target.get("health")) if count else 0
	target.call("take_damage", damage)
	if not count or not is_instance_valid(target):
		return
	var lost: int = maxi(0, before - int(target.get("health")))
	_add(id, "damage_dealt", lost)
	if lost > 0:
		_add(id, "successful_hits", 1)
	if target.get("dead") == true and lost > 0:
		_add(id, "enemies_eliminated", 1)

func record_room(room: Node) -> void:
	var map_id: String = _map_id()
	if map_id.is_empty() or completed:
		return
	if not active and not _ensure_run():
		return
	var room_name: String = String(room.name).to_lower()
	if room_name not in ["room1", "room2", "room3"]:
		return
	var key: String = map_id + "/" + room_name
	if stages.has(key):
		return
	stages[key] = true
	if key == "map_1/room3":
		record_boss("kharon")
	if debug_enabled:
		print_report("Stage cleared: " + key)

func record_boss(id: String) -> void:
	if not _ensure_run() or id not in ["kharon", "sanctis", "avarion", "tomyris"] or bosses.has(id):
		return
	bosses[id] = true
	if debug_enabled:
		print_report("Boss defeated: " + id)

func record_wipe() -> void:
	if _ensure_run() and not _wipe_latched:
		_wipe_latched = true
		team_wipes += 1
		if debug_enabled:
			print_report("Team wipe")

func record_retry() -> void:
	if _ensure_run():
		boss_retries += 1
		_wipe_latched = false

func stop_clock() -> void:
	clock_stopped = true

func snapshot() -> Dictionary:
	var copy: Dictionary = players.duplicate(true)
	if copy.is_empty():
		copy = {1: _blank_player(), 2: _blank_player()}
	var team: Dictionary = _blank_player()
	for key in STAT_KEYS:
		team[key] = int(copy[1][key]) + int(copy[2][key])
	var report: Dictionary = {
		"team_name": team_name, "players": copy, "team": team,
		"stages": stages.size(), "bosses": bosses.size(),
		"cleared_stage_ids": stages.keys(), "defeated_boss_ids": bosses.keys(),
		"team_wipes": team_wipes, "boss_retries": boss_retries,
		"active_seconds": active_seconds, "complete": completed,
		"direct_test_run": direct_test_run
	}
	var score: Dictionary = ScoreCalculator.calculate(report)
	report.merge(score, true)
	report.merge(RankCalculator.grade(int(score["total"])), true)
	report["player_titles"] = RankCalculator.titles(copy)
	report["team_title"] = "The Saviors" if completed and team_wipes == 0 and not direct_test_run and stages.size() == 9 and bosses.size() == 4 else ""
	return report

func print_report(reason: String = "Manual") -> void:
	if not debug_enabled:
		return
	var report: Dictionary = snapshot()
	print("\n========== [SCORE] ", reason, " ==========")
	print("Team: ", report["team_name"], " | ", "FINAL" if completed else "PROVISIONAL", " | direct test: ", direct_test_run)
	print("Stages: ", report["stages"], "/9 | Bosses: ", report["bosses"], "/4 | Time: ", snappedf(active_seconds, 0.1), "s")
	print("Team wipes: ", team_wipes, " | Retries: ", boss_retries)
	print("Score: ", report["total"], "/10000 | Rank: ", report["rank"], " - ", report["title"])
	print("Breakdown: ", report["breakdown"])
	print("Team stats: ", report["team"])
	print("Team title: ", report["team_title"])
	for id in [1, 2]:
		print("P", id, ": ", report["players"][id], " | Titles: ", report["player_titles"][id])
	print("==========================================\n")

func finish_run() -> void:
	if completed or not active:
		return
	completed = true
	clock_stopped = true
	active = false
	print_report("FINAL RESULTS")
	ensure_final_saved()

## Manual debug saves and final saves share one ID, so the final report
## replaces provisional data from the same run rather than duplicating it.
func save_leaderboard_snapshot() -> bool:
	if leaderboard_run_id.is_empty() or not (active or completed):
		return false
	var report: Dictionary = snapshot()
	var source: String = "campaign" if completed and not direct_test_run and stages.size() == 9 and bosses.size() == 4 else "debug"
	return LeaderboardStore.save_report(report, leaderboard_run_id, source, LeaderboardStore.historical_parties(get_tree().root))

## Called at the ending and again by the results screen if the first write failed.
func ensure_final_saved() -> bool:
	if not completed:
		return false
	if not _final_save_ok:
		_final_save_ok = save_leaderboard_snapshot()
		if not _final_save_ok:
			push_error("[SCORE] Final leaderboard save failed: " + ProjectSettings.globalize_path(LeaderboardStore.SAVE_PATH))
	return _final_save_ok
