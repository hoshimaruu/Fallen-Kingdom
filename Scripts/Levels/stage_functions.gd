extends Node2D

# Map-local setup. Keep terrain collision enabled when players switch classes.
# The Knight's original scene omits the environment layer, so the replacement
# character must receive the same map collision mask as the starting character.

# --- Environment collision ---
@export var enforce_environment_collision: bool = true
## Collision layer mask for the level environment.
@export_flags_2d_physics var environment_collision_layers: int = 1

# --- Nodes ---
@export var character_switcher: CharacterSwitcher

@export_group("Progression")
@export var final_room: BattleRoom
@export_file("*.tscn") var next_level_path: String = ""
## Transition delay in seconds.
@export_range(0.0, 10.0, 0.1) var transition_delay: float = 1.5
var _transition_started: bool = false
var _transition_preparing: bool = false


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

	if get_parent().scene_file_path == "res://Scenes/Map_3/Map_3.tscn":
		_hold_arrival_without_dialogue()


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
	if _transition_started or _transition_preparing or next_level_path.is_empty():
		return
	var map_fade = get_node_or_null("/root/Fade")
	if map_fade != null and map_fade.supports_map_loading(get_parent().scene_file_path, next_level_path):
		_transition_preparing = true
		var tree: SceneTree = get_tree()
		var previous_pause: bool = tree.paused
		tree.paused = true
		var hud = get_parent().get_node_or_null("GameplayHUD")
		# Keep _transition_started false until the HUD has animated out; its
		# existing visibility guard otherwise force-hides it without animation.
		if hud != null:
			await hud.hide_gameplay_hud()
		if not is_inside_tree():
			tree.paused = previous_pause
			return
		_transition_started = true
		_transition_preparing = false
		var result: int = await map_fade.load_map_with_screen(next_level_path, previous_pause)
		if is_inside_tree() and result != OK:
			_transition_started = false
			if hud != null:
				await hud.show_gameplay_hud()
			tree.paused = previous_pause
		return
	_transition_started = true
	await get_tree().create_timer(transition_delay).timeout
	if not is_inside_tree():
		return
	var error := get_tree().change_scene_to_file(next_level_path)
	if error != OK:
		push_error("[STAGE] Could not load %s (error %d)" % [next_level_path, error])
		_transition_started = false


# Map 3 has no opening dialogue in the supplied project. Use its existing
# automatic HUD entrance, but only after the persistent loading screen exits.
func _hold_arrival_without_dialogue() -> void:
	var map_fade = get_node_or_null("/root/Fade")
	if map_fade == null or not map_fade.is_map_loading():
		return
	var hud = get_parent().get_node_or_null("GameplayHUD")
	if hud == null:
		return
	hud.hold_for_cutscene()
	var states: Dictionary = {}
	var targets: Array[Node] = []
	if is_instance_valid(character_switcher):
		targets.append(character_switcher)
	for player in get_tree().get_nodes_in_group("players"):
		if get_parent().is_ancestor_of(player):
			targets.append(player)
	for room_name in ["Room1", "Room2", "Room3"]:
		var room: Node = get_node_or_null(room_name)
		if room != null:
			targets.append(room)
	for node in targets:
		states[node] = node.is_physics_processing()
		node.set_physics_process(false)
		if node is CharacterBody2D:
			node.velocity = Vector2.ZERO
	await map_fade.wait_for_map_loading()
	if not is_inside_tree():
		return
	await hud.show_gameplay_hud()
	for node in states:
		if is_instance_valid(node):
			node.set_physics_process(states[node])
