class_name CharacterSwitcher
extends Node

# Replaces a player's character with a different class when they press
# "pN_switch". The old character is removed and the new one appears in the
# same spot. Story maps enforce exclusive player-specific class ownership.
#
# Add ONE Node with this script to your main scene (not under a Player node).
# Fill in the four scenes below in the Inspector.
#
# Each player's character must be a child of a node named "Player1" or
# "Player2" (that is how the character knows which controls to use).

signal character_switched(human_id: int, old_character, new_character)
signal story_availability_changed

const StoryRecruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const SwitchEffect = preload("res://Scripts/VFX/character_switch_effect.gd")

# Zero preserves legacy behavior in unrelated test scenes.
@export_enum("Unrestricted", "Map 1", "Map 2", "Map 3") var story_map: int = 0
var _story_cutscene_locked: bool = false
var _wait_for_release: Dictionary = {}

@export_group("Character scenes")
@export var knight_scene: PackedScene
@export var archer_scene: PackedScene
@export var mage_scene: PackedScene
@export var healer_scene: PackedScene

@export_group("Rules")
## Highest controller seat the switcher registers. Story scenes supply their own seats.
@export var max_players: int = 2
## Switch cooldown in seconds.
@export var switch_cooldown: float = 0.4

@export_group("Switch visuals")
@export var switch_effect_enabled: bool = true
## Switch effect duration in seconds.
@export_range(0.1, 2.0, 0.05) var switch_effect_duration: float = 0.8
## Switch effect width in pixels.
@export_range(24.0, 200.0, 1.0) var switch_effect_width: float = 100.0
@export var switch_effect_feet_offset := Vector2(0, 8)
var _switch_effects: Dictionary = {}

# Keep the same health percentage on the new character (otherwise it spawns
# at full health, which makes switching a free heal).
@export var keep_health_percent: bool = true

var _scenes: Array[PackedScene] = []
var _characters: Dictionary = {}   # player id -> character
var _cooldowns: Dictionary = {}    # player id -> seconds left
# Per-class snapshots for the current map. The switcher still owns instances,
# input, recruitment, ownership and the existing switch cooldown.
var _class_states: Dictionary = {}


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	if story_map == 1:
		# Every normal new game enters Map 1. Stage retries in the supplied
		# project are in-place respawns, not a return to the first map.
		StoryRecruitment.begin_new_game(get_tree().root)
	elif story_map == 2:
		# Closed until the recruitment controller resolves the opening.
		_story_cutscene_locked = true
	story_availability_changed.emit()

	for scene in [knight_scene, archer_scene, mage_scene, healer_scene]:
		if scene != null:
			_scenes.append(scene)

	print("[SWITCHER] ready, %d scenes assigned" % _scenes.size())

	if _scenes.size() < 2:
		push_warning("[SWITCHER] Fill in the character scenes in the Inspector.")

	for human_id in range(1, max_players + 1):
		PlayerSetupInput.setup_player(human_id)

	# Wait a frame so every character has finished its own _ready().
	await get_tree().process_frame

	_find_characters()


# =========================================================
# PLAYER REGISTRATION
# =========================================================

func _find_characters() -> void:
	_characters.clear()

	for node in get_tree().get_nodes_in_group("players"):
		if story_map == 3:
			if not node is CharacterBody2D or not get_parent().is_ancestor_of(node):
				continue
			if String(node.get_parent().name) not in ["Player1", "Player2"]:
				continue
		var human_id: int = int(node.get("player_id"))

		if human_id < 1 or human_id > max_players:
			continue

		if _characters.has(human_id):
			push_warning("[SWITCHER] Two characters use Player%d controls." % human_id)
			continue

		_characters[human_id] = node

	if _characters.is_empty():
		push_warning("[SWITCHER] No characters found. They must be in group 'players' and under a node named Player1 / Player2.")

	if _characters.size() == 2 and _scene_index(_characters[1]) == _scene_index(_characters[2]):
		push_warning("[SWITCHER] Player1 and Player2 start with the same class.")

	print("[SWITCHER] players: %s" % [_characters.keys()])


# =========================================================
# INPUT AND COOLDOWNS
# =========================================================

# Map 3's opening controller is the sole caller, after loading/HUD exit.
func activate_map3_gameplay() -> void:
	story_map = 3
	# Rebuild the list from the assigned resources; no shared pool fallback.
	_scenes.clear()
	for scene in [knight_scene, archer_scene, mage_scene, healer_scene]:
		if scene != null:
			_scenes.append(scene)
	for human_id in range(1, max_players + 1):
		PlayerSetupInput.setup_player(human_id)
		var action := "p%d_switch" % human_id
		# setup_player creates missing actions but does not bind them.
		if InputMap.action_get_events(action).is_empty() and human_id in [1, 2]:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_R if human_id == 1 else KEY_M
			InputMap.action_add_event(action, key)
	_find_characters()
	set_physics_process(true)
	var unlocked := StoryRecruitment.switching_unlocked(get_tree().root)
	set_story_cutscene_locked(not unlocked)
	print("[MAP 3 SWITCH] ready: recruited=%s, P1 recruit=%s, players=%s, scenes=%d, paused=%s, physics=%s" % [
		str(unlocked), str(get_tree().root.get_meta(StoryRecruitment.P1_RECRUIT_KEY, "")),
		str(_characters.keys()), _scenes.size(), str(get_tree().paused), str(is_physics_processing())])
	if not unlocked:
		push_warning("[MAP 3 SWITCH] No confirmed assignment; switching remains locked.")

func can_story_switch(human_id: int = 0) -> bool:
	if _story_cutscene_locked or story_map == 1:
		return false
	if story_map == 0:
		return true
	if not StoryRecruitment.switching_unlocked(get_tree().root):
		return false
	if story_map == 3 and StoryRecruitment.mage_revealed(get_tree().root) and human_id in [1, 2]:
		return StoryRecruitment.owner_of(get_tree().root, "healer") == human_id
	return true


func set_story_cutscene_locked(locked: bool) -> void:
	_story_cutscene_locked = locked
	if not locked:
		# A switch key held through the cutscene must be released first.
		for human_id in range(1, max_players + 1):
			_wait_for_release[human_id] = Input.is_action_pressed("p%d_switch" % human_id)
	story_availability_changed.emit()


func _scene_available(scene: PackedScene, human_id: int) -> bool:
	if story_map == 0:
		return true
	if scene == null or human_id not in [1, 2]:
		return false
	var character_id: String = scene.resource_path.get_file().get_basename().to_lower()
	if story_map == 1 and character_id not in ["knight", "archer"]:
		return false
	return StoryRecruitment.is_character_unlocked(get_tree().root, character_id) and StoryRecruitment.owner_of(get_tree().root, character_id) == human_id


func _physics_process(delta: float) -> void:
	# Poll both configured player actions in Map 3 even if registration
	# failed, so a lost player reference cannot silently swallow all input.
	var ids: Array = [1, 2] if story_map == 3 else _characters.keys()
	for human_id in ids:
		_cooldowns[human_id] = maxf(float(_cooldowns.get(human_id, 0.0)) - delta, 0.0)

		var action := "p%d_switch" % human_id

		if not InputMap.has_action(action):
			continue
		if _wait_for_release.get(human_id, false):
			if not Input.is_action_pressed(action):
				_wait_for_release.erase(human_id)
			continue
		if Input.is_action_just_pressed(action):
			if story_map == 3:
				if not is_instance_valid(_characters.get(human_id)):
					_find_characters()
				print("[MAP 3 SWITCH] P%d request: %s" % [human_id, _map3_switch_status(human_id)])
			if not can_story_switch(human_id):
				continue
			print("[SWITCHER] %s pressed" % action)
			if not switch_character(human_id):
				print("[SWITCHER] switch failed for Player%d (see messages above)" % human_id)


func _map3_switch_status(human_id: int) -> String:
	if _story_cutscene_locked:
		return "cutscene or recruitment lock"
	if not StoryRecruitment.switching_unlocked(get_tree().root):
		return "missing confirmed recruitment"
	if float(_cooldowns.get(human_id, 0.0)) > 0.0:
		return "cooldown"
	var actor = _characters.get(human_id)
	if not is_instance_valid(actor):
		return "active character not registered"
	if actor.get("dead") == true:
		return "active character is dead"
	if actor.get("controlled") == false:
		return "active character not controlled"
	var class_id: String = actor.scene_file_path.get_file().get_basename().to_lower()
	if StoryRecruitment.owner_of(get_tree().root, class_id) != human_id:
		return "current class ownership mismatch: " + class_id
	var target: PackedScene = _pick_next_scene(actor, human_id)
	if target == null:
		return "no owned alternate scene"
	return "ready -> " + target.resource_path


# Replaces the player's character with the next free class.
# =========================================================
# CHARACTER SWITCHING
# =========================================================

func switch_character(human_id: int) -> bool:
	# Guard the public method too, not only keyboard input.
	if not can_story_switch(human_id) or (story_map != 0 and not is_physics_processing()):
		return false
	if human_id < 1 or human_id > max_players or _wait_for_release.get(human_id, false):
		return false
	if float(_cooldowns.get(human_id, 0.0)) > 0.0:
		print("[SWITCHER] Player%d is on cooldown" % human_id)
		return false

	var old = _characters.get(human_id)

	if not is_instance_valid(old):
		print("[SWITCHER] Player%d has no character" % human_id)
		return false

	# The original switcher did not check death and could replace a knocked
	# out player at one HP. Do not bypass the existing respawn sequence.
	if story_map != 0 and (old.get("dead") == true or old.get("controlled") == false):
		return false

	if story_map in [2, 3]:
		var old_id: String = old.scene_file_path.get_file().get_basename().to_lower()
		if StoryRecruitment.owner_of(get_tree().root, old_id) != human_id:
			return false

	var next_scene: PackedScene = _pick_next_scene(old, human_id)

	if next_scene == null or not _scene_available(next_scene, human_id):
		print("[SWITCHER] no free scene (assigned: %d, current scene file: '%s')" % [_scenes.size(), old.scene_file_path])
		return false

	var parent: Node = old.get_parent()
	var old_name: StringName = old.name
	var old_position: Vector2 = old.global_position
	var health_ratio: float = 1.0

	if keep_health_percent and old.get("max_health") != null and int(old.get("max_health")) > 0:
		health_ratio = float(old.get("health")) / float(old.get("max_health"))

	# Do not discard a recruited class's HP or ability cooldowns when replacing it.
	if story_map in [2, 3]:
		_save_class_state(old)
	var new_character = next_scene.instantiate()

	# Remove the old one first so the new one can take its node name.
	var shield = old.get_node_or_null("PartyShield")
	if shield != null:
		old.remove_child(shield)
		new_character.add_child(shield)
	_remove_character(old)
	new_character.name = old_name

	# Same parent, so it keeps the PlayerN name and therefore the same controls.
	parent.add_child(new_character)
	new_character.global_position = old_position

	if new_character.has_method("set_controller"):
		new_character.set_controller(human_id)

	if story_map in [2, 3] and _class_states.has(next_scene.resource_path):
		_restore_class_state(new_character, _class_states[next_scene.resource_path])
	elif keep_health_percent and new_character.get("max_health") != null:
		# First activation retains the original health-transfer rule.
		var max_hp: int = int(new_character.get("max_health"))
		new_character.set("health", maxi(1, roundi(max_hp * health_ratio)))

	if new_character.has_method("_update_healthbar"):
		new_character._update_healthbar()
	var bar := new_character.get_node_or_null("Healthbar") as Node
	if bar != null and bar.has_method("sync_immediate"):
		bar.call("sync_immediate")

	_characters[human_id] = new_character
	_cooldowns[human_id] = switch_cooldown
	_play_switch_effect(human_id, new_character)

	print("[SWITCHER] Player%d: %s -> %s" % [human_id, old_name, next_scene.resource_path.get_file()])
	Sfx.play(Sfx.SWITCH)
	character_switched.emit(human_id, old, new_character)

	return true


func _play_switch_effect(human_id: int, character: Node2D) -> void:
	var previous = _switch_effects.get(human_id)
	if is_instance_valid(previous):
		previous.queue_free()
	_switch_effects.erase(human_id)
	if not switch_effect_enabled:
		return
	var effect := Node2D.new()
	effect.set_script(SwitchEffect)
	effect.set("target", character)
	effect.set("duration", switch_effect_duration)
	effect.set("effect_width", switch_effect_width)
	effect.set("feet_offset", switch_effect_feet_offset)
	# Sibling of characters: independent of sprite scale, facing and replacement.
	get_tree().current_scene.add_child(effect)
	_switch_effects[human_id] = effect


# =========================================================
# CHARACTER HELPERS
# =========================================================

# Snapshot the fields that actually exist on the current four class scripts.
# Inactive ability cooldowns retain their remaining time rather than resetting.
func _save_class_state(character: Node) -> void:
	var snapshot: Dictionary = {}
	for key in ["health", "max_health", "cooldowns", "attack_cooldowns", "paladin_cooldown_remaining", "heal_cd_left", "slash_cd_left", "buff_cd_left"]:
		var data: Variant = character.get(key)
		if data != null:
			snapshot[key] = data.duplicate(true) if data is Dictionary else data
	_class_states[character.scene_file_path] = snapshot


func _restore_class_state(character: Node, snapshot: Dictionary) -> void:
	if snapshot.has("max_health"):
		character.set("max_health", snapshot["max_health"])
	if snapshot.has("health"):
		character.set("health", clampi(int(snapshot["health"]), 0, int(character.get("max_health"))))
	for key in ["cooldowns", "attack_cooldowns", "paladin_cooldown_remaining", "heal_cd_left", "slash_cd_left", "buff_cd_left"]:
		if snapshot.has(key):
			var data: Variant = snapshot[key]
			character.set(key, data.duplicate(true) if data is Dictionary else data)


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


# Next scene in the player-owned pool (legacy test scenes retain free cycling).
func _pick_next_scene(current, human_id: int) -> PackedScene:
	var start: int = _scene_index(current)
	var taken: Array[int] = []

	for other_id in _characters.keys():
		if other_id != human_id and is_instance_valid(_characters[other_id]):
			taken.append(_scene_index(_characters[other_id]))

	for offset in range(1, _scenes.size() + 1):
		var index: int = (start + offset) % _scenes.size()

		if index == start or taken.has(index) or not _scene_available(_scenes[index], human_id):
			continue

		return _scenes[index]

	return null


# Which entry in _scenes this character was made from (-1 if unknown).
func _scene_index(character) -> int:
	for i in _scenes.size():
		if _scenes[i].resource_path == character.scene_file_path:
			return i

	return -1


func get_character(human_id: int):
	return _characters.get(human_id)
