@tool
class_name PlayerSpawn
extends Node2D

# Drag-and-drop start point for the players. Put it where the level begins.
# When the level loads it moves Player 1 here and Player 2 next to them.
# Call place_players() again any time to bring everyone back, for example
# after a retry. Use PlayerSpawn.respawn_all(get_tree()) from anywhere.

# Offset between the players when they arrive (Player 2 is one step further).
@export var spacing: Vector2 = Vector2(32.0, 0.0):
	set(value):
		spacing = value
		queue_redraw()
@export var place_on_ready: bool = true
# Frames to wait before placing, so the characters are ready.
@export_range(0, 10) var wait_frames: int = 2
@export var marker_color: Color = Color(0.3, 1.0, 0.5, 0.9):
	set(value):
		marker_color = value
		queue_redraw()
@export var show_in_game: bool = false


# =========================================================
# EDITOR MARKER
# =========================================================

func _draw() -> void:
	if not Engine.is_editor_hint() and not show_in_game:
		return

	for i in 2:
		var at: Vector2 = spacing * float(i)
		draw_circle(at, 8.0, Color(marker_color.r, marker_color.g, marker_color.b, 0.25))
		draw_arc(at, 8.0, 0.0, TAU, 20, marker_color, 2.0)

		if Engine.is_editor_hint():
			draw_string(ThemeDB.fallback_font, at + Vector2(-4.0, 4.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, marker_color)


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	add_to_group("player_spawn")

	if place_on_ready:
		for i in wait_frames:
			await get_tree().process_frame

		place_players()

		# Characters that appear a little later (spawned by another script) still get placed.
		var tries: int = 0

		while _last_count == 0 and tries < 60:
			await get_tree().process_frame
			tries += 1
			place_players()


var _last_count: int = 0


# =========================================================
# PLAYER PLACEMENT
# =========================================================

func place_players() -> void:
	var found: Array = []
	var in_group: int = get_tree().get_nodes_in_group("players").size()

	for node in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(node) or not node is CharacterBody2D:
			continue

		var id: int = _id_of(node)

		if id >= 1:
			found.append({"node": node, "id": id})
		else:
			push_warning("[SPAWN] %s skipped: no player id (is it under Player1 / Player2?)" % node.name)

	found.sort_custom(func(a, b): return a["id"] < b["id"])

	for i in found.size():
		var player: CharacterBody2D = found[i]["node"]
		player.velocity = Vector2.ZERO
		player.global_position = global_position + spacing * float(i)

	_last_count = found.size()

	if found.is_empty():
		if in_group == 0:
			push_warning("[SPAWN] No node is in the group 'players'. Are the characters (under Player1 / Player2) in the scene you are running?")
	else:
		print("[SPAWN] %d player(s) placed at %s" % [found.size(), str(global_position)])


# =========================================================
# PLAYER ID
# =========================================================

func _id_of(node: Node) -> int:
	var value = node.get("player_id")

	if value != null and int(value) >= 1:
		return int(value)

	# Fallback: read it from the parent's name (Player1, Player2).
	var parent_name: String = String(node.get_parent().name)

	if parent_name.begins_with("Player") and parent_name.substr(6).is_valid_int():
		return parent_name.substr(6).to_int()

	return 0


# Moves every player to the first PlayerSpawn in the scene.
static func respawn_all(tree: SceneTree) -> void:
	var spawn = tree.get_first_node_in_group("player_spawn")

	if spawn != null:
		spawn.place_players()
