extends Node2D

# Map-local setup. Keep terrain collision enabled when players switch classes.
# The Knight's original scene omits the environment layer, so the replacement
# character must receive the same map collision mask as the starting character.

# --- Environment collision ---
@export var enforce_environment_collision: bool = true
@export_flags_2d_physics var environment_collision_layers: int = 1

# --- Nodes ---
@export var character_switcher: CharacterSwitcher

@export_group("Progression")
@export var final_room: BattleRoom
@export_file("*.tscn") var next_level_path: String = ""
@export_range(0.0, 10.0, 0.1) var transition_delay: float = 1.5
var _transition_started: bool = false


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	if character_switcher != null:
		character_switcher.character_switched.connect(_on_character_switched)

	if final_room != null and not next_level_path.is_empty():
		final_room.cleared.connect(_on_final_room_cleared)

	for player in get_tree().get_nodes_in_group("players"):
		_apply_environment_collision(player)


# =========================================================
# CHARACTER SWITCHING
# =========================================================

func _on_character_switched(_human_id: int, _old_character, new_character) -> void:
	_apply_environment_collision(new_character)


func _apply_environment_collision(character) -> void:
	if not enforce_environment_collision or not is_instance_valid(character):
		return

	if character is CharacterBody2D:
		character.collision_mask |= environment_collision_layers


# =========================================================
# LEVEL PROGRESSION
# =========================================================

func _on_final_room_cleared() -> void:
	if _transition_started or next_level_path.is_empty():
		return
	_transition_started = true
	await get_tree().create_timer(transition_delay).timeout
	if not is_inside_tree():
		return
	var error := get_tree().change_scene_to_file(next_level_path)
	if error != OK:
		push_error("[STAGE] Could not load %s (error %d)" % [next_level_path, error])
		_transition_started = false
