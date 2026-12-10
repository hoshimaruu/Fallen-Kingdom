extends "res://Scripts/Levels/stage_functions.gd"
## Map 3 opening only. The original stage controller still owns combat.
const DialogueScene = preload("res://Scenes/UI/DialogueUI.tscn")
const StagingScene = preload("res://Scenes/Map_3/OpeningStaging.tscn")
const FadeScene = preload("res://Scenes/UI/Fade.tscn")
const LoadingScreen = preload("res://Scenes/UI/LoadingScreen.tscn")
const Map3StoryRecruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const Map3TestSelection = preload("res://Scenes/UI/CharacterSelection.tscn")

enum OpeningState { MAP_3_ENTERED, CUTSCENE_SETUP, DIALOGUE_ACTIVE,
	DIALOGUE_COMPLETED, LOADING_SCREEN, GAMEPLAY_INITIALIZATION, GAMEPLAY_ACTIVE }

@export_group("Map 3 opening")
@export var opening_dialogue_enabled: bool = true
@export var formation_position_offset := Vector2(60, -33)
## Horizontal character spacing in pixels.
@export_range(1.0, 400.0, 1.0) var horizontal_character_spacing: float = 112.0
## Vertical character spacing in pixels.
@export_range(1.0, 160.0, 1.0) var vertical_character_spacing: float = 48.0
@export var aurelian_faces_left: bool = false
@export var vaelis_faces_left: bool = false
@export var elarith_faces_left: bool = false
@export var sera_faces_left: bool = false
@export var cutscene_camera_offset := Vector2.ZERO
## Cutscene camera zoom relative to the base size or rate.
@export_range(0.5, 3.0, 0.05) var cutscene_camera_zoom: float = 1.6
@export var speaker_indicator_offset := Vector2(0, -42)
## Dialogue text speed for the dialogue typewriter.
@export_range(1.0, 120.0, 1.0) var dialogue_text_speed: float = 35.0
## Fade duration in seconds.
@export_range(0.05, 2.0, 0.05) var fade_duration: float = 0.3

@onready var gameplay_hud = get_node_or_null("../GameplayHUD")
@onready var camera: Camera2D = $Camera2D
@onready var spawn: Node2D = $PlayerSpawn

@export_group("Map 3 direct scene testing (debug only)")
## Only used when no live story session exists. Default restores the last
## actual Map 2 choice. Explicit choices allow F6 testing before a cache exists.
@export_enum("Last confirmed Map 2 choice", "Mage (test only)", "Healer (test only)") var direct_test_recruitment: int = 0

var opening_state: OpeningState = OpeningState.MAP_3_ENTERED
var _opening_started := false
var _direct_debug_run := false
var _physics_states: Dictionary = {}
var _player_states: Dictionary = {}
var _camera_states: Dictionary = {}
var _actors: Dictionary = {}
var _staging: Node2D
var _camera_anchor: Marker2D
var _indicator: Polygon2D
var _dialogue
var _local_fade
var _normal_camera_position: Vector2
var _normal_camera_zoom: Vector2

# The base controller otherwise starts an independent Map 3 arrival coroutine.
# This controller owns the entire arrival and restores the HUD exactly once.
func _hold_arrival_without_dialogue() -> void:
	pass

func _ready() -> void:
	# An F6 launch is a new game process, unlike the Map 2 -> Map 3 transition.
	# Restore only a valid confirmed test assignment; never use a shared pool.
	var test_choice := ""
	match direct_test_recruitment:
		1:
			test_choice = "mage"
		2:
			test_choice = "healer"
	var arrival_fade = get_node_or_null("/root/Fade")
	_direct_debug_run = OS.is_debug_build() and (arrival_fade == null or not arrival_fade.is_map_loading())
	if _direct_debug_run:
		Map3StoryRecruitment.restore_direct_map3_test_selection(get_tree().root, test_choice)
	super._ready()
	opening_state = OpeningState.CUTSCENE_SETUP
	if gameplay_hud != null:
		gameplay_hud.hold_for_cutscene()
	character_switcher.set_story_cutscene_locked(true)
	_lock_physics(character_switcher)
	for room_name in ["Room1", "Room2", "Room3"]:
		_lock_physics(get_node_or_null(room_name))
	for node in get_tree().get_nodes_in_group("players"):
		var player := node as CharacterBody2D
		if player == null or not get_parent().is_ancestor_of(player):
			continue
		_player_states[player] = {"mode": player.process_mode,
			"visible": player.visible, "physics": player.is_physics_processing()}
		player.velocity = Vector2.ZERO
		if opening_dialogue_enabled:
			player.hide()
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.set_physics_process(false)
	_normal_camera_position = camera.global_position
	_normal_camera_zoom = camera.zoom
	for zone in get_tree().get_nodes_in_group("camera_zones"):
		if is_ancestor_of(zone):
			_camera_states[zone] = zone.is_physics_processing()
			zone.set_physics_process(false)
	if opening_dialogue_enabled:
		_setup_staging()
		get_viewport().size_changed.connect(_frame_staging)
		_frame_staging()
	call_deferred("_run_opening")

func _setup_staging() -> void:
	# Optional editor-authored instance; otherwise instantiate the reusable scene.
	_staging = get_node_or_null("OpeningStaging") as Node2D
	if _staging == null:
		_staging = StagingScene.instantiate() as Node2D
		add_child(_staging)
	_staging.global_position = spawn.global_position + formation_position_offset
	var dx := (horizontal_character_spacing - 112.0) * 0.5
	var dy := vertical_character_spacing - 48.0
	var knight_marker := _staging.get_node("Aurelian") as Marker2D
	var archer_marker := _staging.get_node("Vaelis") as Marker2D
	var mage_marker := _staging.get_node("Elarith") as Marker2D
	var healer_marker := _staging.get_node("Sera") as Marker2D
	knight_marker.position += Vector2(-dx, -1.5 * dy)
	archer_marker.position += Vector2(dx, -0.5 * dy)
	mage_marker.position += Vector2(-dx, 0.5 * dy)
	healer_marker.position += Vector2(dx, 1.5 * dy)
	_camera_anchor = _staging.get_node("CameraAnchor") as Marker2D
	_add_actor("Aurelian", character_switcher.knight_scene, aurelian_faces_left)
	_add_actor("Vaelis", character_switcher.archer_scene, vaelis_faces_left)
	_add_actor("Elarith", character_switcher.mage_scene, elarith_faces_left)
	_add_actor("Sera", character_switcher.healer_scene, sera_faces_left)
	_indicator = Polygon2D.new()
	_indicator.name = "ActiveSpeaker"
	_indicator.polygon = PackedVector2Array([Vector2(0, -5), Vector2(5, 0),
		Vector2(0, 5), Vector2(-5, 0)])
	_indicator.color = Color("f7d78a")
	_indicator.z_index = 2
	_staging.add_child(_indicator)
	_indicator.hide()

func _add_actor(speaker: String, scene: PackedScene, faces_left: bool) -> void:
	if scene == null:
		push_error("[MAP 3 OPENING] Missing character scene: " + speaker)
		return
	var body := scene.instantiate() as Node2D
	if body == null:
		return
	var source := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if source == null or source.sprite_frames == null or not source.sprite_frames.has_animation(&"idle"):
		body.free()
		push_error("[MAP 3 OPENING] Missing idle sprite: " + speaker)
		return
	var marker := _staging.get_node(speaker) as Marker2D
	var actor := AnimatedSprite2D.new()
	actor.name = "IdleVisual"
	actor.sprite_frames = source.sprite_frames
	actor.transform = body.transform * source.transform
	actor.centered = source.centered
	actor.offset = source.offset
	actor.flip_h = faces_left
	actor.flip_v = source.flip_v
	actor.speed_scale = source.speed_scale
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marker.add_child(actor)
	actor.play(&"idle")
	_actors[speaker] = marker
	body.free()

func _frame_staging() -> void:
	if opening_state not in [OpeningState.CUTSCENE_SETUP, OpeningState.DIALOGUE_ACTIVE]:
		return
	var vp := get_viewport().get_visible_rect().size
	var factor := minf(vp.x / 1152.0, vp.y / 648.0)
	camera.global_position = _camera_anchor.global_position + cutscene_camera_offset
	camera.zoom = Vector2.ONE * maxf(0.05, cutscene_camera_zoom * factor)
	camera.force_update_scroll()

func _on_speaker_changed(speaker: String) -> void:
	if not is_instance_valid(_indicator):
		return
	var marker := _actors.get(speaker) as Marker2D
	_indicator.visible = is_instance_valid(marker)
	if is_instance_valid(marker):
		_indicator.global_position = marker.global_position + speaker_indicator_offset

func _run_opening() -> void:
	if _opening_started:
		return
	_opening_started = true
	var map_fade = get_node_or_null("/root/Fade")
	if map_fade != null:
		await map_fade.wait_for_map_loading()
	if not is_inside_tree():
		return
	if gameplay_hud != null:
		await gameplay_hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	if opening_dialogue_enabled and _actors.size() == 4:
		_dialogue = DialogueScene.instantiate()
		_dialogue.name = "Map3OpeningDialogue"
		_dialogue.dialogue_data_path = "res://Data/map_3_dialogue.json"
		_dialogue.typing_speed = dialogue_text_speed
		_dialogue.skip_available = true
		_dialogue.advance_debounce = 0.12
		add_child(_dialogue)
		_dialogue.speaker_changed.connect(_on_speaker_changed)
		opening_state = OpeningState.DIALOGUE_ACTIVE
		if _dialogue.begin_cutscene("opening"):
			await _dialogue.completed
		else:
			push_error("[MAP 3 OPENING] Dialogue unavailable.")
	elif opening_dialogue_enabled:
		push_error("[MAP 3 OPENING] Incomplete staging.")
	if not is_inside_tree():
		return
	opening_state = OpeningState.DIALOGUE_COMPLETED
	# A fresh F6 process has no Map 2 session. If no cached or explicit
	# assignment is available, ask for a test assignment while controls
	# remain locked. Never silently choose a recruit or expose all classes.
	if _direct_debug_run and not Map3StoryRecruitment.switching_unlocked(get_tree().root):
		await _resolve_direct_test_assignment()
		if not is_inside_tree():
			return
	await _finish_opening()

func _resolve_direct_test_assignment() -> void:
	if not _direct_debug_run or Map3StoryRecruitment.switching_unlocked(get_tree().root):
		return
	if is_instance_valid(_dialogue):
		_dialogue.queue_free()
	if is_instance_valid(_indicator):
		_indicator.hide()
	var popup = Map3TestSelection.instantiate()
	add_child(popup)
	print("[MAP 3 SWITCH] Fresh debug run: choose the same P1 recruit as Map 2.")
	while is_inside_tree():
		var choice: String = await popup.selection_confirmed
		if not is_inside_tree():
			return
		if Map3StoryRecruitment.restore_direct_map3_test_selection(get_tree().root, choice):
			break
		popup.reject_confirmation()
	if not is_inside_tree():
		return
	await popup.close_popup()
	if is_inside_tree():
		popup.queue_free()

func _finish_opening() -> void:
	if opening_state != OpeningState.DIALOGUE_COMPLETED or is_instance_valid(_local_fade):
		return
	_local_fade = FadeScene.instantiate()
	add_child(_local_fade)
	await _local_fade.fade(1.0, fade_duration).finished
	if not is_inside_tree():
		return
	_remove_staging()
	opening_state = OpeningState.LOADING_SCREEN
	var overlay = LoadingScreen.instantiate()
	add_child(overlay)
	await overlay.enter()
	if not is_inside_tree():
		return
	overlay.update_progress(0.2)
	opening_state = OpeningState.GAMEPLAY_INITIALIZATION
	# PlayerSpawn already ran during arrival. Do not respawn, reset or switch.
	for player in _player_states:
		if is_instance_valid(player):
			player.visible = _player_states[player]["visible"]
	_restore_gameplay_camera()
	overlay.update_progress(0.6)
	for frame in range(2):
		await get_tree().process_frame
	if not is_inside_tree():
		return
	overlay.update_progress(1.0)
	await _local_fade.fade(0.0, fade_duration).finished
	if not is_inside_tree():
		return
	await overlay.leave()
	if not is_inside_tree():
		return
	overlay.queue_free()
	_local_fade.queue_free()
	if gameplay_hud != null:
		await gameplay_hud.show_gameplay_hud()
	if not is_inside_tree():
		return
	_restore_controls()
	opening_state = OpeningState.GAMEPLAY_ACTIVE

func _remove_staging() -> void:
	if get_viewport().size_changed.is_connected(_frame_staging):
		get_viewport().size_changed.disconnect(_frame_staging)
	if is_instance_valid(_dialogue):
		_dialogue.queue_free()
	if is_instance_valid(_staging):
		_staging.hide()
		_staging.queue_free()
	_actors.clear()

func _restore_gameplay_camera() -> void:
	camera.global_position = _normal_camera_position
	camera.zoom = _normal_camera_zoom
	# Existing zone system selects its normal gameplay view under the overlay.
	for zone in _camera_states:
		if is_instance_valid(zone):
			zone.set_physics_process(_camera_states[zone])
			if _camera_states[zone]:
				zone.call("_physics_process", 0.0)
	_camera_states.clear()
	camera.force_update_scroll()

func _lock_physics(node: Node) -> void:
	if not is_instance_valid(node) or _physics_states.has(node):
		return
	_physics_states[node] = node.is_physics_processing()
	node.set_physics_process(false)

func _restore_controls() -> void:
	for player in _player_states:
		if is_instance_valid(player):
			player.process_mode = _player_states[player]["mode"]
			player.set_physics_process(_player_states[player]["physics"])
	_player_states.clear()
	for node in _physics_states:
		if is_instance_valid(node):
			node.set_physics_process(_physics_states[node])
	_physics_states.clear()
	# Activate the actual gameplay switcher only after HUD/loading finish.
	if not is_instance_valid(character_switcher):
		push_error("[MAP 3 SWITCH] Missing CharacterSwitcher.")
		return
	character_switcher.activate_map3_gameplay()
