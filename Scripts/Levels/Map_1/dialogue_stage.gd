extends "res://Scripts/Levels/stage_functions.gd"
## Only Map 1 uses this subclass. Shared stage/room/player code is unchanged.

@onready var dialogue = $"../DialogueUI"
@onready var gameplay_hud = get_node_or_null("../GameplayHUD")
var _active_cutscene: String = ""
var _opening_played: bool = false
var _victory_pending: bool = false
var _defeat_pending: bool = false
var _physics_states: Dictionary = {}
var _boss_target_groups: Dictionary = {}

func _ready() -> void:
	super._ready()
	for player in get_tree().get_nodes_in_group("players"):
		_watch_player(player)
	if gameplay_hud != null:
		gameplay_hud.hold_for_cutscene()
	# Lock immediately, before the first physics tick. PlayerSpawn and camera
	# are not disabled, so their normal initialization still completes.
	_lock_controls()
	call_deferred("_opening")

func _opening() -> void:
	if _opening_played:
		return
	_opening_played = true
	await play_cutscene("opening")

func play_cutscene(cutscene_id: String, keep_locked: bool = false) -> void:
	if not _active_cutscene.is_empty():
		push_warning("[MAP 1] Dialogue already active: " + _active_cutscene)
		return
	_active_cutscene = cutscene_id
	_lock_controls()
	if gameplay_hud != null:
		await gameplay_hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	if dialogue.begin_cutscene(cutscene_id):
		await dialogue.completed
	else:
		# Missing/malformed data must not permanently soft-lock gameplay.
		push_error("[MAP 1] Dialogue unavailable: " + cutscene_id)
	# The completed signal fires only after the lowerbox exit finishes,
	# including SKIP. Keep physics locked through the HUD entrance as well.
	if not is_inside_tree():
		return
	if not keep_locked and gameplay_hud != null:
		await gameplay_hud.show_gameplay_hud()
	_active_cutscene = ""
	if not keep_locked and is_inside_tree():
		_unlock_controls()

func _watch_player(player: Node) -> void:
	if player.has_signal("died") and not player.is_connected("died", _on_player_died):
		player.connect("died", _on_player_died)

func _on_character_switched(human_id: int, old_character, new_character) -> void:
	super._on_character_switched(human_id, old_character, new_character)
	_watch_player(new_character)

func _lock_physics(node: Node) -> void:
	if not is_instance_valid(node) or _physics_states.has(node):
		return
	_physics_states[node] = node.is_physics_processing()
	node.set_physics_process(false)
	if node is CharacterBody2D:
		node.velocity = Vector2.ZERO

func _lock_controls() -> void:
	_lock_physics(character_switcher)
	for player in get_tree().get_nodes_in_group("players"):
		_lock_physics(player)
	for room_name in ["Room1", "Room2", "Room3"]:
		_lock_physics(get_node_or_null(room_name))

func _unlock_controls() -> void:
	for node in _physics_states:
		if is_instance_valid(node):
			# A boss that died during a defeat dialogue must stay inactive.
			if node is Enemy and node.dead:
				continue
			node.set_physics_process(_physics_states[node])
	_physics_states.clear()

func _on_player_died(_character) -> void:
	if _defeat_pending or not _active_cutscene.is_empty() or _transition_started:
		return
	if final_room == null or not final_room.has_started or final_room.is_cleared:
		return
	# The original project has no team-defeat signal. Only the simultaneous
	# knockout of both current, human-controlled characters counts as a loss.
	var dead_ids: Dictionary = {}
	for player in get_tree().get_nodes_in_group("players"):
		var id: int = int(player.get("player_id"))
		if id in [1, 2] and player.get("dead") == true:
			dead_ids[id] = true
	if dead_ids.size() != 2 or final_room.get_alive_enemies().is_empty():
		return
	_defeat_pending = true
	_lock_controls()
	# Suspend targeting immediately, including already-running attack
	# coroutines which use General._all_targets(). The original per-player
	# death animations and respawn timers are deliberately left intact.
	for boss in final_room.get_alive_enemies():
		if boss is Enemy:
			_boss_target_groups[boss] = boss.target_groups.duplicate()
			boss.target_groups.clear()
			_lock_physics(boss)
	call_deferred("_run_defeat")

func _run_defeat() -> void:
	if final_room.is_cleared:
		_defeat_pending = false
		_restore_boss_targets()
		_on_final_room_cleared()
		return
	await play_cutscene("stage_3_lose", true)
	# SKIP may finish before the original death animation/respawn timer.
	# Wait for that recovery, without reviving or resetting anything here.
	while is_inside_tree() and not _victory_pending and not final_room.is_cleared and _players_still_respawning():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if not _victory_pending and not final_room.is_cleared and gameplay_hud != null:
		await gameplay_hud.show_gameplay_hud()
	_defeat_pending = false
	_restore_boss_targets()
	if _victory_pending or final_room.is_cleared:
		_on_final_room_cleared()
		return
	# Resume the same encounter. Boss targeting stays disabled until the
	# entrance completes, and the original character scripts own respawn.
	_unlock_controls()

func _players_still_respawning() -> bool:
	for player in get_tree().get_nodes_in_group("players"):
		if is_instance_valid(player) and int(player.get("player_id")) in [1, 2] and player.get("dead") == true:
			return true
	return false

func _restore_boss_targets() -> void:
	for boss in _boss_target_groups:
		if is_instance_valid(boss):
			boss.target_groups.assign(_boss_target_groups[boss])
	_boss_target_groups.clear()

func _on_final_room_cleared() -> void:
	if _transition_started:
		return
	if _defeat_pending or not _active_cutscene.is_empty():
		_victory_pending = true
		# If a lingering attack clears the boss during recovery, cancel a
		# pending HUD entrance rather than restore controls before victory.
		if _defeat_pending and gameplay_hud != null:
			await gameplay_hud.hide_gameplay_hud()
		return
	_victory_pending = false
	await play_cutscene("stage_3_win", true)
	# Inherited implementation owns the original delay and Map 2 transition.
	await super._on_final_room_cleared()
	# The inherited controller clears its guard only if scene loading fails.
	if is_inside_tree() and not _transition_started:
		if gameplay_hud != null:
			await gameplay_hud.show_gameplay_hud()
		if is_inside_tree():
			_unlock_controls()
