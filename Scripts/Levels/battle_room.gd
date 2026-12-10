@tool
class_name BattleRoom
extends Node2D

# DRAG-AND-DROP FIGHT ROOM. One node does all of this:
#   - marks the room (a rectangle you size in the Inspector)
#   - starts the fight when the players are inside
#   - locks the room with walls on all four sides during the fight
#   - spawns the enemies, wave by wave, with a warning ring
#   - opens everything again when the last enemy is dead
#
# How to use
#   1. Add a Node2D to your map (under the same parent as the players) and attach
#      this script. Move it to the CENTRE of the room.
#   2. Set Room Size so the dashed outline covers the room.
#   3. Under Enemies > Waves, add EncounterWave entries and drag in the enemy
#      scenes you want, and set Repeat for how many.
#   4. Optional: drag the CollisionShape2D of a door that must stay shut until the
#      room is cleared into Lock > Doors (and its sprite into Door Visuals).
#
# For a boss room: one wave, with just the boss scene.

signal started
signal wave_started(index: int, wave: EncounterWave)
signal enemy_spawned(enemy: Node)
signal cleared

@export var room_size: Vector2 = Vector2(640.0, 360.0):
	set(value):
		room_size = value
		queue_redraw()

# =========================================================
# ENEMIES
# =========================================================

@export_group("Enemies")
# The waves, in order. Each wave lists enemy scenes and how many (Repeat).
@export var waves: Array[EncounterWave] = []
# Where enemies are added. Empty = the parent of this node.
@export var enemy_container: Node
# true = start the fight right away when the level loads (ignores players).
@export var start_on_ready: bool = false
## Start delay in seconds.
@export var start_delay: float = 1.0
## Between waves delay in seconds.
@export var between_waves_delay: float = 1.5
# Seconds of warning ring before each enemy appears.
@export var telegraph_time: float = 0.7
@export var telegraph_color: Color = Color(1.0, 0.2, 0.2, 0.9)
# Enemies avoid appearing this close to a player.
@export var min_distance_from_players: float = 120.0
# Random spawn spots keep this far from the room's edge.
@export var spawn_margin: float = 48.0
## Number of random enemy spawn positions to generate.
@export var random_spawn_spots: int = 10
# Optional: use your own Marker2D spots instead of random ones.
@export var custom_spawn_points: Array[Marker2D] = []

# =========================================================
# LOCK
# =========================================================

@export_group("Lock")
# Walls appear around the room when the fight starts, so nobody leaves or enters.
@export var lock_room: bool = true
# true = the fight starts only when every living player is inside the room.
@export var require_all_players: bool = true
# A player counts as inside when this far in from the room's edge.
@export var start_margin: float = 24.0
## Wall thickness in pixels.
@export var wall_thickness: float = 32.0
# Physics layer of the walls (the layer your map walls use).
@export_flags_2d_physics var wall_layer: int = 16
# Collision shapes that stay shut until the room is cleared (a door to the next
# area). They are switched OFF when the room is cleared.
@export var doors: Array[CollisionShape2D] = []
# Sprites or other visuals hidden when the room is cleared (the matching gate art).
@export var door_visuals: Array[CanvasItem] = []

# =========================================================
# LOOK
# =========================================================

@export_group("Look")
@export var locked_color: Color = Color(1.0, 0.25, 0.25, 0.9)
@export var outline_color: Color = Color(0.4, 0.8, 1.0, 0.6)
## Outline width in pixels.
@export_range(1.0, 8.0, 0.5) var outline_width: float = 2.0
## Opacity of the room fill from zero to one.
@export_range(0.0, 0.5, 0.01) var fill_alpha: float = 0.08
@export var show_outline_in_editor: bool = true
# Show the room outline while playing, before the fight (handy for testing).
@export var show_outline_in_game: bool = false

var has_started: bool = false
var is_cleared: bool = false

var _encounter: RoomEncounter = null
var _walls: StaticBody2D = null


# =========================================================
# EDITOR + IN-GAME OUTLINE
# =========================================================

func _draw() -> void:
	var rect := Rect2(-room_size * 0.5, room_size)

	if Engine.is_editor_hint():
		if show_outline_in_editor:
			draw_rect(rect, Color(outline_color.r, outline_color.g, outline_color.b, fill_alpha), true)
			draw_rect(rect, outline_color, false, outline_width)
		return

	if has_started and not is_cleared and lock_room:
		draw_rect(rect, Color(locked_color.r, locked_color.g, locked_color.b, 0.06), true)
		draw_rect(rect, locked_color, false, 3.0)
	elif show_outline_in_game and not is_cleared:
		draw_rect(rect, outline_color, false, outline_width)


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	add_to_group("battle_rooms")

	_build_walls()
	_build_encounter()

	if waves.is_empty():
		push_warning("[ROOM] %s has no waves." % name)

	if start_on_ready:
		await get_tree().process_frame
		_begin()


func _build_walls() -> void:
	_walls = StaticBody2D.new()
	_walls.name = "RoomWalls"
	_walls.collision_layer = wall_layer
	_walls.collision_mask = 0
	add_child(_walls)

	var half: Vector2 = room_size * 0.5
	var t: float = wall_thickness

	# The walls sit just OUTSIDE the room, so nothing inside is ever pushed.
	var sides: Array = [
		[Vector2(room_size.x + t * 2.0, t), Vector2(0.0, -half.y - t * 0.5)],
		[Vector2(room_size.x + t * 2.0, t), Vector2(0.0, half.y + t * 0.5)],
		[Vector2(t, room_size.y), Vector2(-half.x - t * 0.5, 0.0)],
		[Vector2(t, room_size.y), Vector2(half.x + t * 0.5, 0.0)],
	]

	for side in sides:
		var shape := RectangleShape2D.new()
		shape.size = side[0]

		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = side[1]
		collider.disabled = true
		_walls.add_child(collider)


func _build_encounter() -> void:
	_encounter = RoomEncounter.new()
	_encounter.name = "Encounter"
	_encounter.waves = waves
	_encounter.start_delay = start_delay
	_encounter.between_waves_delay = between_waves_delay
	_encounter.telegraph_time = telegraph_time
	_encounter.telegraph_color = telegraph_color
	_encounter.min_distance_from_players = min_distance_from_players
	_encounter.enemy_container = enemy_container if enemy_container != null else get_parent()

	if not custom_spawn_points.is_empty():
		_encounter.spawn_points = custom_spawn_points
	else:
		# Random spots inside the room; the encounter picks ones away from players.
		var inner: Rect2 = Rect2(
			-room_size * 0.5 + Vector2.ONE * spawn_margin,
			room_size - Vector2.ONE * spawn_margin * 2.0
		)

		for i in maxi(random_spawn_spots, 1):
			var marker := Marker2D.new()
			marker.position = Vector2(
				randf_range(inner.position.x, inner.end.x),
				randf_range(inner.position.y, inner.end.y)
			)
			_encounter.add_child(marker)

	_encounter.wave_started.connect(func(index, wave): wave_started.emit(index, wave))
	_encounter.enemy_spawned.connect(func(enemy): enemy_spawned.emit(enemy))
	_encounter.cleared.connect(_on_cleared)

	add_child(_encounter)


# =========================================================
# START WHEN THE PLAYERS ARE INSIDE
# =========================================================

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or has_started or is_cleared:
		return

	var players: Array = _living_players()

	if players.is_empty():
		return

	var needed: int = players.size() if require_all_players else 1
	var inner := Rect2(
		-room_size * 0.5 + Vector2.ONE * start_margin,
		room_size - Vector2.ONE * start_margin * 2.0
	)
	var inside: int = 0

	for player in players:
		if inner.has_point(to_local(player.global_position)):
			inside += 1

	if inside >= needed:
		_begin()


func _living_players() -> Array:
	var result: Array = []

	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player) or not player is Node2D:
			continue

		var id_value = player.get("player_id")

		if id_value == null or int(id_value) < 1 or player.get("dead") == true:
			continue

		result.append(player)

	return result


func _begin() -> void:
	has_started = true

	if lock_room:
		_set_walls(true)

	print("[ROOM] %s started" % name)

	started.emit()
	queue_redraw()
	_encounter.start()


func _set_walls(on: bool) -> void:
	if _walls == null:
		return

	for collider in _walls.get_children():
		collider.set_deferred("disabled", not on)


# =========================================================
# CLEARED
# =========================================================

func _on_cleared() -> void:
	is_cleared = true
	if not Engine.is_editor_hint():
		GameStats.record_room(self)

	_set_walls(false)

	for door in doors:
		if is_instance_valid(door):
			door.set_deferred("disabled", true)

	for visual in door_visuals:
		if is_instance_valid(visual):
			visual.visible = false

	print("[ROOM] %s CLEARED" % name)

	queue_redraw()
	cleared.emit()


# The room's rectangle in world coordinates (bosses use it to stay inside).
func get_global_rect() -> Rect2:
	var size: Vector2 = room_size * global_scale.abs()
	return Rect2(global_position - size * 0.5, size)


# For a HUD or boss health bar.
func get_alive_enemies() -> Array:
	if _encounter == null:
		return []

	return _encounter.get_alive_enemies()
