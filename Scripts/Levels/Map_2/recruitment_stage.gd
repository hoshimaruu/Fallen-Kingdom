extends "res://Scripts/Levels/stage_functions.gd"
## First arrival only. The existing stage controller still owns combat/progression.
const StoryRecruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const LoadingScreen = preload("res://Scenes/UI/LoadingScreen.tscn")
const FadeScene = preload("res://Scenes/UI/Fade.tscn")
const CharacterSelection = preload("res://Scenes/UI/CharacterSelection.tscn")
const OPENING_ID := "opening"
const SanctisEncounter = preload("res://Scripts/Levels/Map_2/sanctis_encounter.gd")

@export_group("Stage 3 — Sanctis")
@export var sanctis_dialogue_offset := Vector2(216, -90)
@export var sanctis_spawn_offset := Vector2(0, -90)
@export var sanctis_p1_dialogue_offset := Vector2(-240, -110)
@export var sanctis_p2_dialogue_offset := Vector2(-240, -35)
## Sanctis gate distance in pixels.
@export_range(64.0, 240.0, 8.0) var sanctis_gate_distance: float = 112.0
@export var sanctis_camera_offset := Vector2.ZERO
## Sanctis text speed for the dialogue typewriter.
@export_range(1.0, 120.0, 1.0) var sanctis_text_speed: float = 35.0
## Sanctis transition duration in seconds.
@export_range(0.0, 2.0, 0.05) var sanctis_transition_duration: float = 0.35
var _sanctis_encounter

enum OpeningState { MAP_2_ENTERED, CUTSCENE_SETUP, DIALOGUE_ACTIVE,
	DIALOGUE_COMPLETED, CHARACTER_SELECTION, LOADING_SCREEN, GAMEPLAY_INITIALIZATION, GAMEPLAY_ACTIVE }

@export_group("Map 2 opening")
@export var opening_dialogue_enabled: bool = true
@export var aurelian_faces_left: bool = false
@export var vaelis_faces_left: bool = true
@export var elarith_faces_left: bool = false
@export var sera_faces_left: bool = true
## Cutscene camera zoom relative to the base size or rate.
@export_range(0.5, 3.0, 0.05) var cutscene_camera_zoom: float = 1.5
# Defaults match the authored Marker2D formation; offsets are additive.
@export_range(1.0, 400.0, 1.0) var horizontal_character_spacing: float = 112.0
## Vertical character spacing in pixels.
@export_range(1.0, 400.0, 1.0) var vertical_character_spacing: float = 90.0
@export var formation_position_offset := Vector2.ZERO
@export var cutscene_camera_offset := Vector2.ZERO
@export var speaker_indicator_offset := Vector2(0, -42)
## Dialogue text speed for the dialogue typewriter.
@export_range(1.0, 120.0, 1.0) var dialogue_text_speed: float = 35.0
## Fade duration in seconds.
@export_range(0.05, 2.0, 0.05) var fade_duration: float = 0.3

@onready var dialogue = $"../DialogueUI"
@onready var gameplay_hud = get_node_or_null("../GameplayHUD")
@onready var camera: Camera2D = $Camera2D
@onready var staging: Node2D = $OpeningStaging
@onready var camera_anchor: Node2D = $OpeningStaging/CameraAnchor

var opening_state: OpeningState = OpeningState.MAP_2_ENTERED
var _opening_started: bool = false
var _physics_states: Dictionary = {}
var _player_states: Dictionary = {}
var _camera_states: Dictionary = {}
var _actors: Dictionary = {}
var _indicator: Polygon2D
var _local_fade
var _normal_camera_position: Vector2
var _normal_camera_zoom: Vector2

func _ready() -> void:
	super._ready()
	# Room3's standard wave runner is replaced only for this map.
	# Disable it before the opening captures/restores room processing.
	_sanctis_encounter = SanctisEncounter.new()
	_sanctis_encounter.name = "SanctisEncounter"
	add_child(_sanctis_encounter)
	_sanctis_encounter.setup(self)
	# Existing story metadata is the one-shot latch, including scene retries.
	if StoryRecruitment.switching_unlocked(get_tree().root):
		opening_state = OpeningState.GAMEPLAY_ACTIVE
		character_switcher.set_story_cutscene_locked(false)
		_hold_arrival_without_dialogue()
		return
	opening_state = OpeningState.CUTSCENE_SETUP
	if gameplay_hud != null:
		gameplay_hud.hold_for_cutscene()
	character_switcher.set_story_cutscene_locked(true)
	_lock_physics(character_switcher)
	for room_name in ["Room1", "Room2", "Room3"]:
		_lock_physics(get_node_or_null(room_name))
	# The authored rooms all have start_on_ready=false; no enemies exist until
	# their physics checks start an encounter. Freeze the real player subtrees.
	for node in get_tree().get_nodes_in_group("players"):
		var player := node as CharacterBody2D
		if player == null or not get_parent().is_ancestor_of(player):
			continue
		_player_states[player] = {"mode": player.process_mode, "visible": player.visible,
			"physics": player.is_physics_processing()}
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

func _apply_staging_layout() -> void:
	# Apply symmetric spacing deltas to the authored marker positions so
	# individual editor adjustments and the formation center are preserved.
	var half_delta := Vector2((horizontal_character_spacing - 112.0) * 0.5,
		(vertical_character_spacing - 90.0) * 0.5)
	staging.position += formation_position_offset
	$OpeningStaging/Aurelian.position += Vector2(-half_delta.x, -half_delta.y)
	$OpeningStaging/Vaelis.position += Vector2(half_delta.x, -half_delta.y)
	$OpeningStaging/Elarith.position += Vector2(-half_delta.x, half_delta.y)
	$OpeningStaging/Sera.position += Vector2(half_delta.x, half_delta.y)
	camera_anchor.position += cutscene_camera_offset

func _setup_staging() -> void:
	_apply_staging_layout()
	_add_actor("Aurelian", character_switcher.knight_scene, $OpeningStaging/Aurelian, aurelian_faces_left)
	_add_actor("Vaelis", character_switcher.archer_scene, $OpeningStaging/Vaelis, vaelis_faces_left)
	_add_actor("Elarith", character_switcher.mage_scene, $OpeningStaging/Elarith, elarith_faces_left)
	_add_actor("Sera", character_switcher.healer_scene, $OpeningStaging/Sera, sera_faces_left)
	# Small gold diamond, no animation or collision. Only one is ever visible.
	_indicator = Polygon2D.new()
	_indicator.name = "ActiveSpeaker"
	_indicator.polygon = PackedVector2Array([Vector2(0, -5), Vector2(5, 0),
		Vector2(0, 5), Vector2(-5, 0)])
	_indicator.color = Color("f7d78a")
	_indicator.z_index = 2
	staging.add_child(_indicator)
	_indicator.hide()

func _add_actor(speaker: String, scene: PackedScene, marker: Marker2D, faces_left: bool) -> void:
	# Instantiate OFF TREE to read the actual sprite resources and authored
	# transform. Never add the CharacterBody2D, scripts, groups or hitboxes.
	if scene == null:
		push_error("[MAP 2 OPENING] Missing scene for " + speaker)
		return
	var body := scene.instantiate() as Node2D
	if body == null:
		return
	var source := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if source == null or source.sprite_frames == null or not source.sprite_frames.has_animation(&"idle"):
		push_error("[MAP 2 OPENING] Missing idle sprite for " + speaker)
		body.free()
		return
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
	if opening_state not in [OpeningState.CUTSCENE_SETUP, OpeningState.DIALOGUE_ACTIVE, OpeningState.CHARACTER_SELECTION]:
		return
	var vp := get_viewport().get_visible_rect().size
	var factor := minf(vp.x / 1152.0, vp.y / 648.0)
	camera.global_position = camera_anchor.global_position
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
		opening_state = OpeningState.DIALOGUE_ACTIVE
		dialogue.typing_speed = dialogue_text_speed
		dialogue.skip_available = true
		dialogue.speaker_changed.connect(_on_speaker_changed)
		if dialogue.begin_cutscene(OPENING_ID):
			# Both normal completion and Skip use this same signal and path.
			await dialogue.completed
			if not is_inside_tree():
				return
		else:
			push_error("[MAP 2 OPENING] Dialogue unavailable; selection is still required.")
	elif opening_dialogue_enabled:
		push_error("[MAP 2 OPENING] Incomplete staging; selection is still required.")
	opening_state = OpeningState.DIALOGUE_COMPLETED
	await _select_recruits()

func _select_recruits() -> void:
	if opening_state != OpeningState.DIALOGUE_COMPLETED:
		return
	opening_state = OpeningState.CHARACTER_SELECTION
	if is_instance_valid(_indicator):
		_indicator.hide()
	var popup = CharacterSelection.instantiate()
	add_child(popup)
	while is_inside_tree():
		var p1_recruit: String = await popup.selection_confirmed
		if not is_inside_tree():
			return
		if StoryRecruitment.confirm_map_2_selection(get_tree().root, p1_recruit):
			break
		push_error("[MAP 2 OPENING] Invalid recruitment selection.")
		popup.reject_confirmation()
	if not is_inside_tree():
		return
	await popup.close_popup()
	if not is_inside_tree():
		return
	popup.queue_free()
	opening_state = OpeningState.DIALOGUE_COMPLETED
	await _finish_opening()

func _finish_opening() -> void:
	if opening_state != OpeningState.DIALOGUE_COMPLETED or is_instance_valid(_local_fade):
		return
	if not StoryRecruitment.switching_unlocked(get_tree().root):
		return
	# A local instance of the EXISTING fade scene avoids leaving a persistent
	# black overlay behind if this map is removed during a transition.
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
	# Real instances were initialized exactly once by the map. No replacement
	# or reload: keep HP, cooldowns, ownership and switcher state as-is.
	_restore_player_visibility()
	_restore_gameplay_camera()
	overlay.update_progress(0.6)
	for frame in range(2):
		await get_tree().process_frame
	if not is_inside_tree():
		return
	overlay.update_progress(1.0)
	# Fade beneath the loading screen; its exit reveals the restored map.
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
	if dialogue.speaker_changed.is_connected(_on_speaker_changed):
		dialogue.speaker_changed.disconnect(_on_speaker_changed)
	if is_instance_valid(staging):
		staging.hide()
		staging.queue_free()
	_actors.clear()

func _restore_player_visibility() -> void:
	for player in _player_states:
		if is_instance_valid(player):
			player.visible = _player_states[player]["visible"]

func _restore_gameplay_camera() -> void:
	camera.global_position = _normal_camera_position
	camera.zoom = _normal_camera_zoom
	# Let the original zone algorithm select its first view while hidden.
	# The camera uses the existing real player group and unchanged zones.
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
	character_switcher.set_story_cutscene_locked(false)

# Stage 3 clear is not the same as gate progression. The existing base
# stage connects this override to Room3.cleared; the controller alone
# calls the explicit gate entry point after both living heroes arrive.
func _on_final_room_cleared() -> void:
	pass

func advance_sanctis_gate() -> void:
	await super._on_final_room_cleared()

func sanctis_gameplay_ready() -> bool:
	return opening_state == OpeningState.GAMEPLAY_ACTIVE and not _transition_started
