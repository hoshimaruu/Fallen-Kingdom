class_name RoomEncounter
extends Node2D

# Spawns the enemies of one room, wave by wave, and tells you when it is cleared.
#
# Setup
#   1. Add a Node2D with this script to the room (or hallway).
#   2. Add Marker2D children where enemies may appear (3 or more is good; a boss
#      room can have 1 or 2).
#   3. Fill in Waves in the Inspector (see EncounterWave).
#   4. Call start(), or assign this node to the Hallway script, which starts it
#      when the entrance closes and unlocks the exit when it is cleared.
#
# Enemies are added to enemy_container (default: this node's parent). Use the
# same parent as the players, so Y Sort and targeting work.

signal started
signal wave_started(index: int, wave: EncounterWave)
signal enemy_spawned(enemy: Node)
signal cleared

@export var waves: Array[EncounterWave] = []

# Leave empty to use every Marker2D child of this node.
@export var spawn_points: Array[Marker2D] = []

# Enemies you placed by hand in the room. They count too: the room is not
# cleared until they are dead as well. (Drag them in from the Scene tree.)
@export var preplaced_enemies: Array[Node] = []

# Optional: an Area2D covering the room. Every enemy standing in it when the
# fight starts counts too.
@export var room_area: Area2D

# Where spawned enemies are added. Empty = this node's parent.
@export var enemy_container: Node

@export var auto_start: bool = false

# Optional: an Area2D over the room. The fight starts when players walk into it.
# (Its Collision Mask must include the layer the players are on.)
@export var start_trigger: Area2D
# How many different players must be inside the trigger before it starts.
@export_range(1, 2, 1) var players_needed_to_start: int = 1
# Seconds before the first wave, and between a cleared wave and the next one.
@export var start_delay: float = 1.0
## Between waves delay in seconds.
@export var between_waves_delay: float = 1.5

# Enemies never appear closer than this to a player (if another point is free).
@export var min_distance_from_players: float = 120.0
# Warning ring time before each enemy appears.
@export var telegraph_time: float = 0.7
@export var telegraph_color: Color = Color(0.8, 0.3, 1.0, 0.9)

var running: bool = false
var is_cleared: bool = false

var _alive: Dictionary = {}   # instance id -> enemy
var _pending: int = 0         # enemies waiting for their warning ring to finish
var _wave_index: int = -1

signal _count_changed


# =========================================================
# WARNING RING (drawn in code, no scene needed)
# =========================================================

class SpawnWarning extends Node2D:
	var color: Color = Color(0.8, 0.3, 1.0, 0.9)
	var duration: float = 0.7
	var _time: float = 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var progress: float = clampf(_time / maxf(duration, 0.01), 0.0, 1.0)
		var radius: float = lerpf(38.0, 14.0, progress)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.35 + 0.6 * progress), 3.0)
		draw_circle(Vector2.ZERO, radius * 0.6, Color(color.r, color.g, color.b, 0.18 * progress))


# =========================================================
# READY / START
# =========================================================

func _ready() -> void:
	if spawn_points.is_empty():
		for child in get_children():
			if child is Marker2D:
				spawn_points.append(child)

	if spawn_points.is_empty():
		push_warning("[ENCOUNTER] %s has no spawn points (add Marker2D children)." % name)

	if waves.is_empty():
		push_warning("[ENCOUNTER] %s has no waves." % name)

	if start_trigger != null:
		start_trigger.body_entered.connect(_on_start_trigger_entered)

	if auto_start:
		start()


var _players_inside: Dictionary = {}   # player id -> true


func _on_start_trigger_entered(body: Node2D) -> void:
	if running or is_cleared or not body.is_in_group("players"):
		return

	var id_value = body.get("player_id")

	if id_value == null or int(id_value) < 1:
		return

	_players_inside[int(id_value)] = true

	if _players_inside.size() >= players_needed_to_start:
		start()


# Begins the fight. Safe to call more than once: it only runs once.
func start() -> void:
	if running or is_cleared:
		return

	running = true
	started.emit()

	print("[ENCOUNTER] %s started | %d waves" % [name, waves.size()])

	_register_existing_enemies()

	await get_tree().create_timer(start_delay).timeout

	for index in waves.size():
		if not is_inside_tree():
			return

		_wave_index = index
		var wave: EncounterWave = waves[index]

		if wave == null:
			continue

		Sfx.play(Sfx.WARNING, 1.2, -16.0)
		wave_started.emit(index, wave)
		print("[ENCOUNTER] %s wave %d/%d %s" % [name, index + 1, waves.size(), wave.title])

		_spawn_wave(wave)

		# The last wave always has to be completely dead.
		var allowed_alive: int = wave.next_wave_when_alive_at_most
		if index == waves.size() - 1:
			allowed_alive = 0

		while _alive_count() > allowed_alive:
			await _count_changed

			if not is_inside_tree():
				return

		if index < waves.size() - 1:
			await get_tree().create_timer(between_waves_delay).timeout

	# No waves (or hand-placed enemies still alive): wait for every enemy.
	while _alive_count() > 0:
		await _count_changed

		if not is_inside_tree():
			return

	is_cleared = true
	running = false

	print("[ENCOUNTER] %s CLEARED" % name)
	Sfx.play(Sfx.CLEAR)
	cleared.emit()


# =========================================================
# SPAWNING
# =========================================================

func _spawn_wave(wave: EncounterWave) -> void:
	var scenes: Array = wave.build_list()
	var points: Array = _pick_points(scenes.size())

	for i in scenes.size():
		_spawn_one(scenes[i], points[i], float(i) * wave.stagger_time)


# Chooses a position per enemy: different points first, away from the players.
func _pick_points(count: int) -> Array:
	var all_points: Array = []

	for marker in spawn_points:
		if is_instance_valid(marker):
			all_points.append(marker.global_position)

	if all_points.is_empty():
		all_points.append(global_position)

	var far_points: Array = []

	for point in all_points:
		if _distance_to_nearest_player(point) >= min_distance_from_players:
			far_points.append(point)

	# If every point is near a player, use them all anyway.
	var pool: Array = far_points if not far_points.is_empty() else all_points
	pool.shuffle()

	var result: Array = []

	for i in count:
		var point: Vector2 = pool[i % pool.size()]

		# More enemies than points: spread the extras around the point.
		if i >= pool.size():
			point += Vector2.from_angle(randf() * TAU) * randf_range(20.0, 45.0)

		result.append(point)

	return result


func _distance_to_nearest_player(point: Vector2) -> float:
	var nearest: float = INF

	for player in get_tree().get_nodes_in_group("players"):
		if is_instance_valid(player) and player is Node2D:
			nearest = minf(nearest, point.distance_to(player.global_position))

	return nearest


func _spawn_one(scene: PackedScene, point: Vector2, delay: float) -> void:
	_pending += 1

	if delay > 0.0:
		await get_tree().create_timer(delay).timeout

	var container: Node = _container()
	var warning := SpawnWarning.new()
	warning.color = telegraph_color
	warning.duration = telegraph_time
	warning.z_index = -1

	container.add_child(warning)
	warning.global_position = point

	await get_tree().create_timer(telegraph_time).timeout

	if not is_inside_tree():
		return

	warning.queue_free()

	var enemy: Node = scene.instantiate()
	container.add_child(enemy)

	if enemy is Node2D:
		enemy.global_position = point

	_pending -= 1
	_register(enemy)

	enemy_spawned.emit(enemy)


func _container() -> Node:
	if enemy_container != null:
		return enemy_container

	return get_parent()


# =========================================================
# TRACKING
# =========================================================

# Enemies that were already in the room when the fight started.
func _register_existing_enemies() -> void:
	for enemy in preplaced_enemies:
		if is_instance_valid(enemy) and not _alive.has(enemy.get_instance_id()):
			if enemy.get("dead") != true:
				_register(enemy)

	if room_area != null:
		for body in room_area.get_overlapping_bodies():
			if body.is_in_group("enemies") and not _alive.has(body.get_instance_id()):
				_register(body)


func _register(enemy: Node) -> void:
	var id: int = enemy.get_instance_id()
	_alive[id] = enemy

	# Enemies (and bosses) emit "died". The tree_exited fallback covers scenes
	# that are simply removed.
	if enemy.has_signal("died"):
		enemy.connect("died", _on_enemy_died.bind(id))

	enemy.tree_exited.connect(_forget.bind(id))


func _on_enemy_died(_enemy, id: int) -> void:
	_forget(id)


func _forget(id: int) -> void:
	if _alive.erase(id):
		_count_changed.emit()


func _alive_count() -> int:
	return _alive.size() + _pending


# For a HUD or boss health bar.
func get_alive_enemies() -> Array:
	var result: Array = []

	for enemy in _alive.values():
		if is_instance_valid(enemy):
			result.append(enemy)

	return result

## Custom boss controllers use the same warning as the original encounter waves.
func play_boss_spawn_warning(point: Vector2, parent_override: Node) -> void:
	if not is_inside_tree() or not is_instance_valid(parent_override):
		return
	var warning := SpawnWarning.new()
	warning.color = telegraph_color
	warning.duration = maxf(telegraph_time, 0.01)
	warning.z_index = 2
	parent_override.add_child(warning)
	warning.global_position = point
	await get_tree().create_timer(warning.duration).timeout
	if is_instance_valid(warning):
		warning.queue_free()
