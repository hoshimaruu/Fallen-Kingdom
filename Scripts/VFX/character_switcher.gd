class_name CharacterSwitcher
extends Node

# Replaces a player's character with a different class when they press
# "pN_switch". The old character is removed and the new one appears in the
# same spot. Two players can never be the same class.
#
# Add ONE Node with this script to your main scene (not under a Player node).
# Fill in the character scenes below in the Inspector.
#
# Each player's character must be a child of a node named "Player1" or
# "Player2" (that is how the character knows which controls to use).
#
# A player can NOT switch while their character is down (dead, waiting to
# respawn). Switching would bring them back for free.
#
# Adding a new class later: put its scene in "Extra Scenes" (or in a new slot)
# and it joins the rotation. Nothing else to change.

signal character_switched(human_id: int, old_character, new_character)
# A switch was refused. reason: "cooldown", "dead", "hurt", "attacking",
# "no_character" or "no_free_class". Handy for a HUD message or a sound.
signal switch_blocked(human_id: int, reason: String)
# The switch cooldown of a player ran out: they can switch again.
signal switch_ready(human_id: int)

@export_group("Character scenes")
@export var knight_scene: PackedScene
@export var archer_scene: PackedScene
@export var mage_scene: PackedScene
@export var healer_scene: PackedScene
# Any further classes (a new hero later), tried after the four above.
@export var extra_scenes: Array[PackedScene] = []

@export_group("Rules")
@export var max_players: int = 2
# Seconds a player must wait after switching before they can switch again.
# Each player has their own timer.
@export_range(0.0, 60.0, 0.1) var switch_cooldown: float = 10.0
# Keep the same health percentage on the new character (otherwise it spawns
# at full health, which makes switching a free heal).
@export var keep_health_percent: bool = true
# A downed character cannot be swapped out. Leave this on.
@export var block_while_dead: bool = true
# Optional extra limits.
@export var block_while_hurt: bool = false
@export var block_while_attacking: bool = false
# The new character looks the same way as the old one.
@export var keep_facing: bool = true

var _scenes: Array[PackedScene] = []
var _characters: Dictionary = {}   # player id -> character (cache)
var _cooldowns: Dictionary = {}    # player id -> seconds left
var _warned_unknown: bool = false


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	var all_scenes: Array = [knight_scene, archer_scene, mage_scene, healer_scene]
	all_scenes.append_array(extra_scenes)

	for scene in all_scenes:
		if scene != null and not _scenes.has(scene):
			_scenes.append(scene)

	print("[SWITCHER] ready, %d scenes assigned" % _scenes.size())

	if _scenes.size() < 2:
		push_warning("[SWITCHER] Fill in the character scenes in the Inspector.")

	for human_id in range(1, max_players + 1):
		PlayerSetupInput.setup_player(human_id)

	# Wait a frame so every character has finished its own _ready().
	await get_tree().process_frame

	_refresh_characters()

	if _characters.is_empty():
		push_warning("[SWITCHER] No characters found. They must be in group 'players' and under a node named Player1 / Player2.")

	if _characters.size() == 2 and _scene_index(_characters[1]) == _scene_index(_characters[2]):
		push_warning("[SWITCHER] Player1 and Player2 start with the same class.")

	print("[SWITCHER] players: %s" % [_characters.keys()])


# =========================================================
# PLAYER LOOKUP
# =========================================================

# Looks the characters up again, so a character that appeared later (a spawn
# point, a respawn, a reloaded level) is found without any extra setup.
func _refresh_characters() -> void:
	var found: Dictionary = {}

	for node in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(node):
			continue

		var id_value = node.get("player_id")

		if id_value == null:
			continue

		var human_id: int = int(id_value)

		if human_id < 1 or human_id > max_players:
			continue

		if found.has(human_id):
			push_warning("[SWITCHER] Two characters use Player%d controls." % human_id)
			continue

		found[human_id] = node

	_characters = found


func get_character(human_id: int):
	var cached = _characters.get(human_id)

	if not is_instance_valid(cached) or not cached.is_inside_tree() or not cached.is_in_group("players"):
		_refresh_characters()

	return _characters.get(human_id)


# =========================================================
# INPUT AND COOLDOWNS
# =========================================================

func _physics_process(delta: float) -> void:
	for human_id in range(1, max_players + 1):
		var before: float = float(_cooldowns.get(human_id, 0.0))
		_cooldowns[human_id] = maxf(before - delta, 0.0)

		if before > 0.0 and float(_cooldowns[human_id]) == 0.0:
			switch_ready.emit(human_id)

		var action := "p%d_switch" % human_id

		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			print("[SWITCHER] %s pressed" % action)
			switch_character(human_id)


# =========================================================
# RULES
# =========================================================

# "" if this player may switch right now, otherwise the reason why not.
func get_block_reason(human_id: int) -> String:
	var character = get_character(human_id)

	if not is_instance_valid(character):
		return "no_character"

	if block_while_dead and character.get("dead") == true:
		return "dead"

	if block_while_hurt and character.get("hurt") == true:
		return "hurt"

	if block_while_attacking and character.get("attacking") == true:
		return "attacking"

	if float(_cooldowns.get(human_id, 0.0)) > 0.0:
		return "cooldown"

	return ""


# Seconds left before this player can switch again (0 = ready). For a HUD.
func get_cooldown_left(human_id: int) -> float:
	return float(_cooldowns.get(human_id, 0.0))


func can_switch(human_id: int) -> bool:
	return get_block_reason(human_id).is_empty() and _pick_next_scene(get_character(human_id), human_id) != null


# =========================================================
# CHARACTER SWITCHING
# =========================================================

# Replaces the player's character with the next free class.
func switch_character(human_id: int) -> bool:
	var reason: String = get_block_reason(human_id)

	if not reason.is_empty():
		print("[SWITCHER] Player%d cannot switch: %s" % [human_id, reason])
		switch_blocked.emit(human_id, reason)
		return false

	var old = get_character(human_id)
	var next_scene: PackedScene = _pick_next_scene(old, human_id)

	if next_scene == null:
		print("[SWITCHER] no free scene (assigned: %d, current scene file: '%s')" % [_scenes.size(), old.scene_file_path])
		switch_blocked.emit(human_id, "no_free_class")
		return false

	var parent: Node = old.get_parent()
	var old_name: StringName = old.name
	var old_position: Vector2 = old.global_position
	var old_flip: bool = false
	var health_ratio: float = 1.0

	if keep_facing and old.get("animated_sprite") != null:
		old_flip = old.animated_sprite.flip_h

	if keep_health_percent and old.get("max_health") != null and int(old.get("max_health")) > 0:
		health_ratio = float(old.get("health")) / float(old.get("max_health"))

	var new_character = next_scene.instantiate()

	# Remove the old one first so the new one can take its node name.
	_remove_character(old)
	new_character.name = old_name

	# Same parent, so it keeps the PlayerN name and therefore the same controls.
	parent.add_child(new_character)
	new_character.global_position = old_position

	if new_character.has_method("set_controller"):
		new_character.set_controller(human_id)

	if keep_facing and new_character.get("animated_sprite") != null:
		new_character.animated_sprite.flip_h = old_flip

	if keep_health_percent and new_character.get("max_health") != null:
		var max_hp: int = int(new_character.get("max_health"))
		new_character.set("health", maxi(1, roundi(max_hp * health_ratio)))

		if new_character.has_method("_update_healthbar"):
			new_character._update_healthbar()

	_characters[human_id] = new_character
	_cooldowns[human_id] = switch_cooldown

	print("[SWITCHER] Player%d: %s -> %s" % [human_id, old_name, next_scene.resource_path.get_file()])
	character_switched.emit(human_id, old, new_character)

	return true


# =========================================================
# CHARACTER HELPERS
# =========================================================

func _remove_character(old) -> void:
	# Summons belong to the character and go away with it.
	if old.has_method("_clear_summons"):
		old._clear_summons()

	if old.has_method("_clear_paladins"):
		old._clear_paladins()

	# Leave the players group right away so nothing targets or counts it.
	old.remove_from_group("players")
	old.get_parent().remove_child(old)
	old.queue_free()


# Next scene in the list that the other player is not using.
func _pick_next_scene(current, human_id: int) -> PackedScene:
	if not is_instance_valid(current) or _scenes.is_empty():
		return null

	var start: int = _scene_index(current)
	var taken: Array[int] = []

	for other_id in range(1, max_players + 1):
		if other_id == human_id:
			continue

		var other = get_character(other_id)

		if is_instance_valid(other):
			taken.append(_scene_index(other))

	for offset in range(1, _scenes.size() + 1):
		var index: int = (start + offset) % _scenes.size()

		if index == start or taken.has(index):
			continue

		return _scenes[index]

	return null


# Which entry in _scenes this character was made from (-1 if unknown).
func _scene_index(character) -> int:
	if not is_instance_valid(character):
		return -1

	for i in _scenes.size():
		if _scenes[i].resource_path == character.scene_file_path:
			return i

	if not _warned_unknown:
		_warned_unknown = true
		push_warning("[SWITCHER] '%s' is not made from any of the assigned scenes, so class uniqueness may not work for it." % character.name)

	return -1
