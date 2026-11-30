extends Node2D

# Map-local setup. Keep terrain collision enabled when players switch classes.
# The Knight's original scene omits the environment layer, so the replacement
# character must receive the same map collision mask as the starting character.

# --- Environment collision ---
@export var enforce_environment_collision: bool = true
@export_flags_2d_physics var environment_collision_layers: int = 1

# --- Nodes ---
@export var character_switcher: CharacterSwitcher


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	if character_switcher != null:
		character_switcher.character_switched.connect(_on_character_switched)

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
