extends "res://Scripts/Levels/stage_functions.gd"
## Map 1 owns the defeat/retry flow; shared encounter logic stays unchanged.
const RetryPopup = preload("res://Scenes/UI/StageRetryPopup.tscn")

@onready var dialogue = $"../DialogueUI"
@onready var gameplay_hud = get_node_or_null("../GameplayHUD")
var _active_cutscene: String = ""
var _opening_played: bool = false
var _defeat_pending: bool = false
var _physics_states: Dictionary = {}
var _retry_in_progress: bool = false
var _retry_popup

# Map 1 exit: the existing wooden gate is a group of tiles in Forest_Decors.
@export_group("Stage 3 exit")
## TileSet source ID used when drawing the exit gate.
@export var exit_gate_source_id: int = 6
## Exit gate search distance in pixels.
@export var exit_gate_search_distance: float = 240.0
# Arena-side interaction zone; the original door never changes visually.
@export_range(64.0, 256.0, 8.0) var exit_gate_approach_distance: float = 96.0
var _exit_ready: bool = false
var _exit_committed: bool = false
var _exit_rect: Rect2
var _gate_cells: Array[Vector2i] = []
var _gate_layer: TileMapLayer
var _exit_rearm_required: bool = false

func _ready() -> void:
	super._ready()
	_setup_stage_exit()
	_retry_popup = RetryPopup.instantiate()
	add_child(_retry_popup)
	_retry_popup.retry_requested.connect(_on_retry_requested)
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
	# Keep the existing control lock and HUD hold from _ready() until loading
	# has faded out. Direct scene runs still start the dialogue normally.
	var map_fade = get_node_or_null("/root/Fade")
	if map_fade != null:
		await map_fade.wait_for_map_loading()
	if not is_inside_tree():
		return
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

# Only the two human-controlled heroes in this map count toward a team wipe.
func _active_players() -> Dictionary:
	var players: Dictionary = {}
	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player) or not is_ancestor_of(player):
			continue
		var id: int = int(player.get("player_id"))
		if id in [1, 2] and player.get("controlled") == true:
			players[id] = player
	return players

func _on_player_died(_character) -> void:
	if _defeat_pending or not _active_cutscene.is_empty() or _transition_started:
		return
	if final_room == null or not final_room.has_started or final_room.is_cleared:
		return
	var players := _active_players()
	if not players.has(1) or not players.has(2):
		return
	for player in players.values():
		if player.get("dead") != true:
			return
	# A boss already defeated before the second knockout counts as a victory.
	if final_room.get_alive_enemies().is_empty():
		return
	_defeat_pending = true
	GameStats.record_wipe()
	var retry_room = final_room
	retry_room.hold_for_retry()
	# Latch the defeat synchronously, before either original respawn timer
	# can expire. A single death still uses the original automatic respawn.
	for player in players.values():
		player.hold_respawn_for_stage_retry()
	_lock_controls()
	for boss in final_room.get_alive_enemies():
		if boss is Enemy:
			boss.target_groups.clear()
			boss.attack_id += 1
			boss.attack_target = null
			boss.velocity = Vector2.ZERO
			if "dash_time_left" in boss:
				boss.set("dash_time_left", 0.0)
			_lock_physics(boss)
	call_deferred("_run_defeat")

func _clear_failed_projectiles() -> void:
	# Knight and Archer spawn their attack Areas as direct children of Functions.
	# Do not delete unrelated Area2D triggers, camera zones, or environment nodes.
	var attack_scripts := ["res://Scripts/VFX/arrow_1.gd", "res://Scripts/VFX/arrow_2.gd", "res://Scripts/VFX/knight_slash.gd"]
	for child in get_children():
		if child is Area2D and child.get_script() != null and child.get_script().resource_path in attack_scripts:
			child.set_deferred("monitoring", false)
			child.queue_free()

func _run_defeat() -> void:
	_clear_failed_projectiles()
	await play_cutscene("stage_3_lose", true)
	if not is_inside_tree():
		return
	# Both normal completion and SKIP reach the same modal. No auto-resume.
	await _retry_popup.show_retry()

func _on_retry_requested() -> void:
	if not _defeat_pending or _retry_in_progress:
		return
	_retry_in_progress = true
	GameStats.record_retry()
	_clear_failed_projectiles()
	var retry_room = final_room
	await retry_room.prepare_retry()
	if not is_inside_tree():
		return
	var players := _active_players()
	var arena: Rect2 = final_room.get_global_rect()
	# Safe checkpoint just inside the left half of the Stage 3 arena.
	var origin: Vector2 = arena.position + Vector2(arena.size.x * 0.25, arena.size.y * 0.5)
	for id in [1, 2]:
		if not players.has(id):
			push_error("[MAP 1] Missing player during Stage 3 retry: %d" % id)
			continue
		var player = players[id]
		player.global_position = origin + Vector2(0.0, -32.0 if id == 1 else 32.0)
		player.velocity = Vector2.ZERO
		player.respawn_after_stage_retry()
	# HUD enters only after the modal is gone and actual health is restored.
	if gameplay_hud != null:
		await gameplay_hud.show_gameplay_hud()
	if not is_inside_tree():
		return
	_defeat_pending = false
	_retry_in_progress = false
	_unlock_controls()
	retry_room.start_retry()

func _on_final_room_cleared() -> void:
	if _transition_started or _exit_ready or _exit_committed or _defeat_pending or not _active_cutscene.is_empty():
		return
	# Victory does NOT initiate the map transition. The gate is the checkpoint.
	await play_cutscene("stage_3_win", true)
	if not is_inside_tree():
		return
	# Victory enables the exit interaction only; the door remains static.
	# Both living heroes must gather at the door before changing maps.
	if gameplay_hud != null:
		await gameplay_hud.show_gameplay_hud()
	if not is_inside_tree():
		return
	_unlock_controls()
	_exit_ready = true


func _setup_stage_exit() -> void:
	_gate_layer = get_node_or_null("../Assets/Node2D/Forest_Decors") as TileMapLayer
	if final_room == null:
		push_error("[MAP 1] Exit requires Room3.")
		return
	var room: Rect2 = final_room.get_global_rect()
	# Find the actual Gate.png atlas cells near the east edge of the boss room.
	# In the supplied map these are cells (89..91, 12..16).
	if _gate_layer != null:
		for cell in _gate_layer.get_used_cells_by_id(exit_gate_source_id):
			var point: Vector2 = _gate_layer.to_global(_gate_layer.map_to_local(cell))
			if absf(point.x - room.end.x) <= exit_gate_search_distance and point.y >= room.position.y and point.y <= room.end.y:
				_gate_cells.append(cell)
	if not _gate_cells.is_empty():
		var first: Vector2 = to_local(_gate_layer.to_global(_gate_layer.map_to_local(_gate_cells[0])))
		var centers: Rect2 = Rect2(first, Vector2.ZERO)
		for cell in _gate_cells:
			centers = centers.expand(to_local(_gate_layer.to_global(_gate_layer.map_to_local(cell))))
		var tile_size: Vector2 = Vector2(_gate_layer.tile_set.tile_size) * _gate_layer.global_scale.abs() / global_scale.abs()
		_exit_rect = Rect2(centers.position - tile_size * 0.5, centers.size + tile_size)
	else:
		# Do not alter unrelated map tiles if the map was edited since the upload.
		# The arena-side threshold remains usable; report the missing art.
		push_warning("[MAP 1] Gate atlas cells not found; using arena-side exit threshold.")
		_exit_rect = Rect2(to_local(Vector2(room.end.x - 96.0, room.get_center().y - 60.0)), Vector2(96.0, 120.0))
	# Physical door at the entrance, independent from the temporary battle walls.
	var gate_body := StaticBody2D.new()
	gate_body.name = "Stage3ExitGate"
	gate_body.collision_layer = environment_collision_layers
	gate_body.collision_mask = 0
	add_child(gate_body)
	# The static door remains solid; transition from the reachable arena side.
	_add_exit_wall(gate_body, Vector2(_exit_rect.position.x - 3.0, _exit_rect.get_center().y), Vector2(6.0, _exit_rect.size.y))


func _add_exit_wall(body: StaticBody2D, at: Vector2, dimensions: Vector2) -> CollisionShape2D:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	collider.shape = shape
	collider.position = at
	body.add_child(collider)
	return collider


func _gate_approach_rect() -> Rect2:
	# Use the arena side of the real doorway. Extra Y padding allows two
	# characters to gather without requiring them to overlap one another.
	var distance: float = maxf(exit_gate_approach_distance, 64.0)
	return Rect2(
		_exit_rect.position - Vector2(distance, 24.0),
		Vector2(distance, _exit_rect.size.y + 48.0)
	)


func _living_players_in_rect(area: Rect2) -> int:
	var players: Dictionary = _active_players()
	var count: int = 0
	for id in [1, 2]:
		if not players.has(id):
			continue
		var player = players[id]
		if not is_instance_valid(player) or player.get("dead") == true:
			continue
		if area.has_point(to_local(player.global_position)):
			count += 1
	return count


func _physics_process(_delta: float) -> void:
	if not _exit_ready or _exit_committed or _transition_started or not _active_cutscene.is_empty():
		return
	# Both distinct living players must be in the reachable zone directly
	# in front of the closed, static gate. Never erase tiles or open collision.
	var count: int = _living_players_in_rect(_gate_approach_rect())
	if _exit_rearm_required:
		if count < 2:
			_exit_rearm_required = false
		return
	if count == 2:
		_exit_committed = true
		_lock_controls()
		call_deferred("_advance_through_exit")


func _advance_through_exit() -> void:
	if not _exit_ready or not _exit_committed or _transition_started:
		return
	if gameplay_hud != null:
		await gameplay_hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	# Reuse the original progression destination and transition guard.
	await super._on_final_room_cleared()
	# Only reachable in this scene if the transition failed (or path was empty).
	if is_inside_tree() and not _transition_started:
		_exit_committed = false
		_exit_rearm_required = true
		if gameplay_hud != null:
			await gameplay_hud.show_gameplay_hud()
		if is_inside_tree():
			_unlock_controls()
