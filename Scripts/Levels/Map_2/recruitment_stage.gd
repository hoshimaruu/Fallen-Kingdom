extends "res://Scripts/Levels/stage_functions.gd"
## Map 2 opening only. The shared stage controller still owns progression.
const StoryRecruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const OPENING_ID := "opening"
@onready var dialogue = $"../DialogueUI"
@onready var gameplay_hud = get_node_or_null("../GameplayHUD")
var _opening_started: bool = false
var _physics_states: Dictionary = {}

func _ready() -> void:
	super._ready()
	# Scene reload/retry after recruitment must not replay or reset the unlock.
	if StoryRecruitment.switching_unlocked(get_tree().root):
		character_switcher.set_story_cutscene_locked(false)
		_hold_arrival_without_dialogue()
		return
	if gameplay_hud != null:
		gameplay_hud.hold_for_cutscene()
	# All three existing rooms use start_on_ready=false. Freeze their entry
	# checks before the first physics tick, without pausing the camera or UI.
	character_switcher.set_story_cutscene_locked(true)
	for player in get_tree().get_nodes_in_group("players"):
		_lock_physics(player)
	for room_name in ["Room1", "Room2", "Room3"]:
		_lock_physics(get_node_or_null(room_name))
	call_deferred("_run_opening")

func _run_opening() -> void:
	if _opening_started:
		return
	_opening_started = true
	# Do not start the typewriter behind the persistent loading overlay.
	var map_fade = get_node_or_null("/root/Fade")
	if map_fade != null:
		await map_fade.wait_for_map_loading()
	if not is_inside_tree():
		return
	if gameplay_hud != null:
		await gameplay_hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	if not dialogue.begin_cutscene(OPENING_ID):
		# Fail closed: bad data cannot silently recruit the party. Restore
		# movement so a broken resource does not permanently freeze gameplay.
		push_error("[RECRUITMENT] Map 2 opening failed; recruitment remains locked.")
		await _resume_after_hud()
		return
	var result: Array = await dialogue.completed
	if not is_inside_tree():
		return
	if result.size() == 2 and result[0] == OPENING_ID and result[1] in ["completed", "skipped"]:
		StoryRecruitment.unlock_map_2_characters(get_tree().root)
	else:
		push_error("[RECRUITMENT] Unexpected completion; recruitment remains locked.")
	await _resume_after_hud()

func _resume_after_hud() -> void:
	if gameplay_hud != null:
		await gameplay_hud.show_gameplay_hud()
	if is_inside_tree():
		_restore_controls()

func _lock_physics(node: Node) -> void:
	if not is_instance_valid(node) or _physics_states.has(node):
		return
	_physics_states[node] = node.is_physics_processing()
	node.set_physics_process(false)
	if node is CharacterBody2D:
		node.velocity = Vector2.ZERO

func _restore_controls() -> void:
	for node in _physics_states:
		if is_instance_valid(node):
			node.set_physics_process(_physics_states[node])
	_physics_states.clear()
	character_switcher.set_story_cutscene_locked(false)
