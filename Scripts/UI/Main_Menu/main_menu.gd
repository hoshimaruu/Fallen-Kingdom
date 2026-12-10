@tool
extends Control
## Main menu only. All positions use the supplied 1671 x 941 artwork coordinates.
## Environment uses cover scaling; the interactive menu uses contain scaling.

const DESIGN_SIZE := Vector2(1671.0, 941.0)
const MAX_LAYER_SHIFT := 42.0 # Stay within the 48 px overscan of edge layers.
const INTRO_SESSION_META := &"fallen_kingdom_main_menu_intro_seen"
const RETURN_ANIMATION_LENGTH := 0.45

@export_group("Navigation")
@export_file("*.tscn", "*.scn") var gameplay_destination_scene: String = "res://Scenes/Map_1/Map_1.scn"
@export_file("*.tscn") var leaderboard_destination_scene: String = ""
## Legacy Inspector field retained for compatibility; scene visibility is authoritative.
@export var show_options_button: bool = false

@export_group("Parallax")
@export var parallax_enabled: bool = true
@export_range(0.0, 60.0, 0.5) var global_parallax_intensity: float = 24.0
@export_range(0.0, 30.0, 0.1) var parallax_smoothing_speed: float = 6.0
@export_subgroup("Layer Multipliers")
@export_range(0.0, 2.0, 0.01) var sky_intensity: float = 0.08
@export_range(0.0, 2.0, 0.01) var moon_intensity: float = 0.15
@export_range(0.0, 2.0, 0.01) var forest_intensity: float = 0.32
@export_range(0.0, 2.0, 0.01) var castle_intensity: float = 0.52
@export_range(0.0, 2.0, 0.01) var fog_intensity: float = 0.44
@export_range(0.0, 2.0, 0.01) var foreground_intensity: float = 1.0
@export_range(0.0, 2.0, 0.01) var platform_intensity: float = 0.7

@export_group("Ambient Animation")
@export_range(0.0, 5.0, 0.01) var fog_movement_speed: float = 0.16
## Fog drift distance in pixels.
@export_range(0.0, 24.0, 0.5) var fog_drift_distance: float = 12.0
@export_range(0.0, 1.0, 0.01) var fog_opacity: float = 0.5
@export_range(0.0, 8.0, 0.1) var banner_animation_intensity: float = 1.8
## Banner cycle duration in seconds.
@export_range(0.2, 20.0, 0.1) var banner_cycle_duration: float = 5.5
@export var ambient_particles_enabled: bool = true

@export_group("Button Animation")
@export_range(1.0, 1.2, 0.005) var button_hover_scale: float = 1.045
@export_range(0.8, 1.0, 0.005) var button_pressed_scale: float = 0.975
## Hover animation duration in seconds.
@export_range(0.0, 1.0, 0.01) var hover_animation_duration: float = 0.15
## Pressed animation duration in seconds.
@export_range(0.0, 1.0, 0.01) var pressed_animation_duration: float = 0.08
## Return fade duration only. The full cinematic timing is authored in menu_intro.
@export_range(0.05, 1.0, 0.05) var intro_animation_duration: float = 0.45

@export_group("Cinematic Animation")
## Animated by AnimationPlayer. Leave at 1 in the resting scene.
@export_range(0.0, 1.0, 0.01) var intro_parallax_influence: float = 1.0

@export_group("Team Name Popup")
@export var team_name_font: Font
@export_range(16, 64, 1) var team_input_font_size: int = 32
@export_range(1, 20, 1) var maximum_team_name_length: int = 20
@export_range(0.5, 1.0, 0.01) var popup_open_scale: float = 0.75
## Popup open duration in seconds.
@export_range(0.1, 1.0, 0.01) var popup_open_duration: float = 0.35
## Popup close duration in seconds.
@export_range(0.1, 1.0, 0.01) var popup_close_duration: float = 0.20
@export_range(0.0, 1.0, 0.01) var popup_shade_opacity: float = 0.55
@export_range(0.0, 1.0, 0.01) var popup_parallax_intensity: float = 0.0

@export_group("Menu Audio")
@export var menu_music: AudioStream
@export var button_hover_sound: AudioStream = preload("res://Assets/Audio/SFX/hover.wav")
@export var button_pressed_sound: AudioStream = preload("res://Assets/Audio/SFX/click.wav")
@export var loop_menu_music: bool = true
@export_range(-80.0, 0.0, 0.5) var music_volume_db: float = -12.0
@export_range(-80.0, 0.0, 0.5) var sfx_volume_db: float = -6.0

@onready var environment_layout: Control = $EnvironmentLayout
@onready var environment: Control = $EnvironmentLayout/Environment
@onready var menu_ui: Control = $MenuUI
@onready var sky: TextureRect = $EnvironmentLayout/Environment/SkyLayer
@onready var moon: TextureRect = $EnvironmentLayout/Environment/MoonLayer
@onready var forest: TextureRect = $EnvironmentLayout/Environment/ForestLayer
@onready var castle: Control = $EnvironmentLayout/Environment/CastleLayer
@onready var banner: TextureRect = $EnvironmentLayout/Environment/CastleLayer/RoyalBanner
@onready var fog: TextureRect = $EnvironmentLayout/Environment/FogLayer
@onready var foreground: Control = $EnvironmentLayout/Environment/ForegroundTrees
@onready var platform: TextureRect = $EnvironmentLayout/Environment/StonePlatform
@onready var play_button: TextureButton = $MenuUI/ButtonContainer/PlaySlot/PlayButton
@onready var leaderboard_button: TextureButton = $MenuUI/ButtonContainer/LeaderboardSlot/LeaderboardButton
@onready var options_button: Button = $OptionsButton
@onready var modal: Control = $Modal
@onready var options_panel: PanelContainer = $Modal/Center/Options
@onready var modal_title: Label = $Modal/Center/Options/Margin/Content/Label
@onready var modal_message: Label = $Modal/Center/Options/Margin/Content/Message
@onready var modal_back: Button = $Modal/Center/Options/Margin/Content/Button
@onready var gpu_particles: GPUParticles2D = $AmbientParticles
@onready var cpu_particles: CPUParticles2D = $AmbientParticlesCPU
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var music_player: AudioStreamPlayer = $Audio/Music
@onready var hover_player: AudioStreamPlayer = $Audio/Hover
@onready var click_player: AudioStreamPlayer = $Audio/Click

const TEAM_SESSION = preload("res://Scripts/UI/Main_Menu/team_session.gd")
const PIXEL_FONT = preload("res://Scripts/UI/Main_Menu/team_pixel_font.gd")
const POPUP_SIZE := Vector2(1046, 606)
const POPUP_REFERENCE := Vector2(1672, 941)
const POPUP_OPEN_LENGTH := 0.35
const POPUP_CLOSE_LENGTH := 0.20

@onready var team_modal: Control = $TeamNameModal
@onready var team_shade: ColorRect = $TeamNameModal/Shade
@onready var team_center: Control = $TeamNameModal/Center
@onready var team_popup: Control = $TeamNameModal/Center/PopupAnimationRoot
@onready var team_input: LineEdit = $TeamNameModal/Center/PopupAnimationRoot/TeamNameInput
@onready var team_confirm: TextureButton = $TeamNameModal/Center/PopupAnimationRoot/ConfirmPlayButton
@onready var team_button_visual: TextureRect = $TeamNameModal/Center/PopupAnimationRoot/ConfirmPlayButton/ButtonVisual
@onready var team_validation: Label = $TeamNameModal/Center/PopupAnimationRoot/ValidationMessage
@onready var team_animation: AnimationPlayer = $TeamNameModal/PopupAnimationPlayer

# Closed, opening, open, closing, submitting.
enum TeamPopupState { CLOSED, OPENING, OPEN, CLOSING, SUBMITTING }
var _team_state := TeamPopupState.CLOSED
var _team_background_states: Dictionary = {}
var _team_confirm_down := false
var _team_escape_held := false
var _team_dismiss_mouse_held := false
var _team_visual_tween: Tween
var _team_visual_scale := 1.0
var _team_rule := RegEx.new()

var _base_positions: Dictionary = {}
var _pressed: Dictionary = {}
var _mouse_offset := Vector2.ZERO
var _elapsed: float = 0.0
var _transitioning: bool = false
var _return_focus: Control
var _intro_active: bool = false
var _intro_button_states: Dictionary = {}
var _intro_focus: Control
var _skip_keycode: int = 0
var _skip_mouse_button: int = 0


func _ready() -> void:
	# The editor displays the actual scene nodes, not a runtime-generated replacement.
	resized.connect(_layout)
	_layout()
	if Engine.is_editor_hint():
		return

	for layer: Control in [sky, moon, forest, castle, fog, foreground, platform]:
		_base_positions[layer] = layer.position
	for button: TextureButton in [play_button, leaderboard_button]:
		_pressed[button] = false
		button.resized.connect(_center_button_pivot.bind(button))
		button.button_down.connect(_set_button_down.bind(button, true))
		button.button_up.connect(_set_button_down.bind(button, false))
		button.mouse_entered.connect(_play_hover_sound)
		_center_button_pivot.call_deferred(button)

	modal.hide()
	_setup_team_popup()
	_setup_audio()
	_update_particles()
	animation_player.animation_finished.connect(_on_intro_animation_finished)
	_begin_menu_intro()


func _layout() -> void:
	if not is_node_ready() and not is_instance_valid(environment):
		return
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var cover_scale: float = maxf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var fit_scale: float = minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	# Only the outer wrapper responds to viewport resizing. AnimationPlayer owns Environment.
	environment_layout.scale = Vector2.ONE * cover_scale
	environment_layout.position = (size - DESIGN_SIZE * cover_scale) * 0.5
	menu_ui.scale = Vector2.ONE * fit_scale
	menu_ui.position = (size - DESIGN_SIZE * fit_scale) * 0.5
	var emitter_position := environment_layout.position + Vector2(835.5, 700.0) * cover_scale
	gpu_particles.position = emitter_position
	cpu_particles.position = emitter_position
	gpu_particles.scale = Vector2.ONE * cover_scale
	cpu_particles.scale = Vector2.ONE * cover_scale
	options_panel.custom_minimum_size.x = minf(440.0, maxf(160.0, size.x - 32.0))
	var popup_fit: float = minf(size.x / POPUP_REFERENCE.x, size.y / POPUP_REFERENCE.y)
	team_center.scale = Vector2.ONE * popup_fit
	team_center.position = (size - POPUP_SIZE * popup_fit) * 0.5


func _process(delta: float) -> void:
	if not is_instance_valid(fog):
		return
	fog.modulate.a = fog_opacity
	# Never overwrite authored visibility (especially the intentionally hidden OptionsButton).
	if Engine.is_editor_hint():
		return
	_elapsed += delta
	_update_environment(delta)
	if not _intro_active:
		_update_button(play_button, delta)
		_update_button(leaderboard_button, delta)
	_update_team_button_visual()
	_update_particles()


func _update_environment(delta: float) -> void:
	var target := Vector2.ZERO
	var local_mouse: Vector2 = get_local_mouse_position()
	if parallax_enabled and not modal.visible and not _transitioning and size.x > 0.0 and size.y > 0.0:
		if Rect2(Vector2.ZERO, size).has_point(local_mouse):
			target = (local_mouse / size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE) * clampf(intro_parallax_influence, 0.0, 1.0)
	if team_modal.visible:
		target *= popup_parallax_intensity
	var blend: float = 1.0 - exp(-parallax_smoothing_speed * delta) if parallax_smoothing_speed > 0.0 else 1.0
	_mouse_offset = _mouse_offset.lerp(target, blend)
	var drift := Vector2(sin(_elapsed * fog_movement_speed * TAU) * fog_drift_distance, 0.0)
	_move_layer(sky, sky_intensity)
	_move_layer(moon, moon_intensity)
	_move_layer(forest, forest_intensity)
	_move_layer(castle, castle_intensity)
	_move_layer(fog, fog_intensity, drift)
	_move_layer(foreground, foreground_intensity)
	_move_layer(platform, platform_intensity)
	banner.rotation_degrees = sin(_elapsed * TAU / maxf(banner_cycle_duration, 0.2)) * banner_animation_intensity


func _move_layer(layer: Control, intensity: float, extra: Vector2 = Vector2.ZERO) -> void:
	# Round native-art coordinates, so the layers do not crawl across fractional pixels.
	var displacement: Vector2 = -_mouse_offset * global_parallax_intensity * intensity + extra
	var limit := Vector2.ONE * MAX_LAYER_SHIFT
	var base: Vector2 = _base_positions[layer]
	layer.position = base + displacement.clamp(-limit, limit).round()


func _center_button_pivot(button: TextureButton) -> void:
	button.pivot_offset = button.size * 0.5


func _set_button_down(button: TextureButton, down: bool) -> void:
	_pressed[button] = down


func _update_button(button: TextureButton, delta: float) -> void:
	var down: bool = _pressed.get(button, false) and not button.disabled
	var highlighted: bool = (button.is_hovered() or button.has_focus()) and not button.disabled
	var target_scale: float = 1.0
	var target_color := Color.WHITE
	var duration: float = hover_animation_duration
	if down:
		target_scale = button_pressed_scale
		target_color = Color(0.82, 0.75, 0.8, 1.0)
		duration = pressed_animation_duration
	elif highlighted:
		target_scale = button_hover_scale
		target_color = Color(1.1, 1.05, 0.97, 1.0)
	var weight: float = 1.0 - exp(-3.0 * delta / duration) if duration > 0.0 else 1.0
	button.scale = button.scale.lerp(Vector2.ONE * target_scale, weight)
	button.self_modulate = button.self_modulate.lerp(target_color, weight)


func _update_particles() -> void:
	# The supplied project uses GL Compatibility. Keep a CPU fallback for it.
	var compatibility: bool = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var use_gpu: bool = ambient_particles_enabled and not compatibility
	var use_cpu: bool = ambient_particles_enabled and compatibility
	if gpu_particles.emitting != use_gpu:
		gpu_particles.emitting = use_gpu
	if cpu_particles.emitting != use_cpu:
		cpu_particles.emitting = use_cpu


func _setup_audio() -> void:
	music_player.stream = menu_music
	hover_player.stream = button_hover_sound
	click_player.stream = button_pressed_sound
	music_player.volume_db = music_volume_db
	hover_player.volume_db = sfx_volume_db
	click_player.volume_db = sfx_volume_db
	if music_player.stream != null:
		music_player.play()


func _play_hover_sound() -> void:
	if not _intro_active and not _transitioning and not modal.visible and not team_modal.visible and hover_player.stream != null:
		hover_player.play()


func _play_click_sound() -> void:
	if click_player.stream != null:
		click_player.play()


func _on_music_finished() -> void:
	if not Engine.is_editor_hint() and loop_menu_music and music_player.stream != null:
		music_player.play()


# Keep the original Play and Options callback names for integration compatibility.
func _on_texture_button_pressed() -> void:
	if not _intro_active and not _transitioning and not modal.visible and not team_modal.visible:
		_play_click_sound()
		_open_team_popup()


func _on_leaderboard_pressed() -> void:
	if not _intro_active and not _transitioning and not modal.visible and not team_modal.visible:
		_play_click_sound()
		if leaderboard_destination_scene.is_empty():
			_open_modal("Leaderboard", "No leaderboard has been connected yet.", leaderboard_button)
		else:
			_navigate(leaderboard_destination_scene, "Leaderboard")


func _navigate(scene_path: String, action: String) -> void:
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path, "PackedScene"):
		_open_modal(action, "The destination scene is not available. Check the Main_menu Inspector.")
		return
	var fade_node: Node = get_node_or_null("/root/Fade")
	if fade_node == null or not fade_node.has_method("change_scene_with_fade"):
		_open_modal(action, "The existing Fade autoload is unavailable.")
		return
	_transitioning = true
	_set_menu_enabled(false)
	# Do not recreate or alter the existing project-wide Fade implementation.
	var result: int = await fade_node.call("change_scene_with_fade", scene_path)
	if result != OK and is_inside_tree():
		_transitioning = false
		_set_menu_enabled(true)
		push_error("Main menu scene transition failed: %s" % result)
		_open_modal(action, "The scene could not be opened. Please try again.")


func _set_menu_enabled(enabled: bool) -> void:
	play_button.disabled = not enabled
	leaderboard_button.disabled = not enabled
	options_button.disabled = not enabled
	_pressed[play_button] = false
	_pressed[leaderboard_button] = false


func _open_modal(title_text: String, message_text: String, return_focus: Control = null) -> void:
	if _transitioning:
		return
	_return_focus = return_focus if return_focus != null else get_viewport().gui_get_focus_owner()
	modal_title.text = title_text
	modal_message.text = message_text
	_set_menu_enabled(false)
	modal.show()
	modal_back.grab_focus()


func _on_texture_button_options_pressed() -> void:
	if not _intro_active and not _transitioning and not modal.visible and not team_modal.visible:
		_play_click_sound()
		_open_modal("Options", "No settings are configured yet.", options_button if options_button.visible else play_button)


func _on_options_exit_pressed() -> void:
	if not modal.visible:
		return
	_play_click_sound()
	modal.hide()
	_set_menu_enabled(true)
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	else:
		play_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _intro_active or _transitioning or team_modal.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if modal.visible:
			_on_options_exit_pressed()
		else:
			_on_texture_button_options_pressed()
		get_viewport().set_input_as_handled()


# Opening cinematic ------------------------------------------------------------
# The scene tree root lives across scene changes, but is recreated on a new game run.
func _begin_menu_intro() -> void:
	var session_root: Window = get_tree().root
	var first_appearance: bool = not session_root.has_meta(INTRO_SESSION_META)
	session_root.set_meta(INTRO_SESSION_META, true)
	_intro_active = true
	_intro_focus = get_viewport().gui_get_focus_owner()
	_mouse_offset = Vector2.ZERO
	intro_parallax_influence = 0.0
	_intro_button_states.clear()

	for button: BaseButton in [play_button, leaderboard_button, options_button]:
		_intro_button_states[button] = [button.disabled, button.focus_mode, button.mouse_filter]
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pressed[play_button] = false
	_pressed[leaderboard_button] = false

	if first_appearance:
		animation_player.play(&"menu_intro")
	else:
		var return_speed: float = RETURN_ANIMATION_LENGTH / clampf(intro_animation_duration, 0.05, 1.0)
		animation_player.play(&"menu_return", -1.0, return_speed)
	# Apply time zero immediately, before the first rendered frame.
	animation_player.advance(0.0)


func _on_intro_animation_finished(animation_name: StringName) -> void:
	if _intro_active and (animation_name == &"menu_intro" or animation_name == &"menu_return"):
		_finish_menu_intro(false)


func _finish_menu_intro(skipped: bool) -> void:
	if not _intro_active:
		return
	if skipped:
		# RESET is the same authored resting pose used by the Animation panel.
		animation_player.play(&"RESET")
		animation_player.advance(0.0)
		animation_player.stop(true)
	intro_parallax_influence = 1.0
	for button: BaseButton in _intro_button_states:
		var saved: Array = _intro_button_states[button]
		button.disabled = saved[0]
		button.focus_mode = saved[1]
		button.mouse_filter = saved[2]
	_intro_button_states.clear()
	_pressed[play_button] = false
	_pressed[leaderboard_button] = false
	_intro_active = false
	if is_instance_valid(_intro_focus) and _intro_focus.is_visible_in_tree() and _intro_focus.focus_mode != Control.FOCUS_NONE:
		_intro_focus.grab_focus()
	_intro_focus = null


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	# Consume the backdrop click release even if the closing animation has finished.
	if _team_dismiss_mouse_held and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if not event.pressed:
			_team_dismiss_mouse_held = false
		return
	# Consume Escape press AND release, even if the modal has finished closing.
	if event is InputEventKey and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		if team_modal.visible or _team_escape_held:
			_team_escape_held = event.pressed
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo and _team_state == TeamPopupState.OPEN:
				_close_team_popup()
			return
	# No input reaches the GUI during popup animations or a pending transition.
	if team_modal.visible and _team_state != TeamPopupState.OPEN:
		if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
			get_viewport().set_input_as_handled()
		return
	# _input precedes GUI dispatch. Swallow both the skip press and its release,
	# including key repeats, so a click on Play cannot also navigate.
	if event is InputEventKey:
		var key: int = event.keycode if event.keycode != 0 else event.physical_keycode
		if _skip_keycode != 0 and key == _skip_keycode:
			get_viewport().set_input_as_handled()
			if not event.pressed:
				_skip_keycode = 0
			return
		if _intro_active and event.pressed and not event.echo and key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_skip_keycode = key
			get_viewport().set_input_as_handled()
			_finish_menu_intro(true)
	elif event is InputEventMouseButton:
		if _skip_mouse_button != 0 and event.button_index == _skip_mouse_button:
			get_viewport().set_input_as_handled()
			if not event.pressed:
				_skip_mouse_button = 0
			return
		if _intro_active and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_skip_mouse_button = event.button_index
			get_viewport().set_input_as_handled()
			_finish_menu_intro(true)


# Team-name modal --------------------------------------------------------------
func _setup_team_popup() -> void:
	_team_rule.compile("^[A-Za-z0-9 _-]+$")
	team_input.max_length = maximum_team_name_length
	team_input.add_theme_font_size_override("font_size", team_input_font_size)
	var chosen_font: Font = team_name_font if team_name_font != null else PIXEL_FONT.create_font()
	team_input.add_theme_font_override("font", chosen_font)
	team_shade.color.a = popup_shade_opacity
	team_input.text_changed.connect(_on_team_text_changed)
	team_input.text_submitted.connect(_on_team_text_submitted)
	team_confirm.pressed.connect(_submit_team_name)
	team_confirm.button_down.connect(_on_team_confirm_down.bind(true))
	team_confirm.button_up.connect(_on_team_confirm_down.bind(false))
	team_confirm.mouse_entered.connect(_on_team_hover)
	team_animation.animation_finished.connect(_on_team_animation_finished)
	# Copy the opening resource before applying the Inspector's starting scale.
	var library: AnimationLibrary = team_animation.get_animation_library(&"").duplicate() as AnimationLibrary
	var opening: Animation = library.get_animation(&"popup_open").duplicate() as Animation
	opening.track_set_key_value(0, 0, Vector2.ONE * popup_open_scale)
	library.remove_animation(&"popup_open")
	library.add_animation(&"popup_open", opening)
	team_animation.remove_animation_library(&"")
	team_animation.add_animation_library(&"", library)
	team_modal.hide()
	_set_team_interaction(false)


func _open_team_popup() -> void:
	if _team_state != TeamPopupState.CLOSED:
		return
	_team_background_states.clear()
	for button: BaseButton in [play_button, leaderboard_button, options_button]:
		_team_background_states[button] = [button.disabled, button.focus_mode, button.mouse_filter]
		button.release_focus()
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pressed[play_button] = false
	_pressed[leaderboard_button] = false
	_team_state = TeamPopupState.OPENING
	# Keep the draft team name for subsequent openings of this menu instance.
	team_validation.text = ""
	_set_team_interaction(false)
	team_modal.show()
	team_animation.play(&"popup_open", -1.0, POPUP_OPEN_LENGTH / popup_open_duration)
	team_animation.advance(0.0)


func _set_team_interaction(enabled: bool) -> void:
	team_input.editable = enabled
	team_input.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	team_input.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	team_confirm.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	team_confirm.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	team_confirm.disabled = not enabled or not _is_valid_team_name(team_input.text)
	if not enabled:
		team_input.release_focus()
		team_confirm.release_focus()
		_team_confirm_down = false
	_update_team_button_visual()


func _is_valid_team_name(raw: String) -> bool:
	var cleaned := raw.strip_edges()
	return not cleaned.is_empty() and cleaned.length() <= maximum_team_name_length and _team_rule.search(cleaned) != null


func _on_team_text_changed(value: String) -> void:
	if _team_state != TeamPopupState.OPEN:
		return
	var valid := _is_valid_team_name(value)
	team_confirm.disabled = not valid
	if valid or value.is_empty():
		team_validation.text = ""
	elif value.strip_edges().is_empty():
		team_validation.text = "Enter a team name."
	else:
		team_validation.text = "Use letters, numbers, spaces, _ or -."
	_update_team_button_visual()


func _on_team_text_submitted(_value: String) -> void:
	_submit_team_name()


func _on_team_hover() -> void:
	if _team_state == TeamPopupState.OPEN and not team_confirm.disabled and hover_player.stream != null:
		hover_player.play()


func _on_team_confirm_down(down: bool) -> void:
	_team_confirm_down = down
	_update_team_button_visual()


func _update_team_button_visual() -> void:
	var target := 1.0
	var duration := 0.15
	var texture: Texture2D = team_confirm.texture_normal
	var highlighted := team_confirm.is_hovered() or team_confirm.has_focus()
	if team_confirm.disabled:
		texture = team_confirm.texture_disabled
	elif _team_confirm_down:
		texture = team_confirm.texture_pressed
		target = 0.97
		duration = 0.08
	elif highlighted:
		texture = team_confirm.texture_hover
		target = 1.03
	team_button_visual.texture = texture
	# Only the art scales; the actual TextureButton and its hit rect never move.
	if not is_equal_approx(target, _team_visual_scale):
		_team_visual_scale = target
		if _team_visual_tween != null and _team_visual_tween.is_valid():
			_team_visual_tween.kill()
		_team_visual_tween = create_tween()
		_team_visual_tween.tween_property(team_button_visual, "scale", Vector2.ONE * target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_team_shade_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# Only the backdrop receives outside clicks; the popup root stops inside clicks.
		team_shade.accept_event()
		if _team_state == TeamPopupState.OPEN:
			_team_dismiss_mouse_held = true
			_close_team_popup()


func _close_team_popup() -> void:
	if _team_state != TeamPopupState.OPEN:
		return
	_team_state = TeamPopupState.CLOSING
	_set_team_interaction(false)
	team_animation.play(&"popup_close", -1.0, POPUP_CLOSE_LENGTH / popup_close_duration)
	team_animation.advance(0.0)


func _on_team_animation_finished(animation_name: StringName) -> void:
	if animation_name == &"popup_open" and _team_state == TeamPopupState.OPENING:
		_team_state = TeamPopupState.OPEN
		_set_team_interaction(true)
		_on_team_text_changed(team_input.text)
		team_input.grab_focus()
	elif animation_name == &"popup_close" and _team_state == TeamPopupState.CLOSING:
		team_modal.hide()
		_team_state = TeamPopupState.CLOSED
		for button: BaseButton in _team_background_states:
			var saved: Array = _team_background_states[button]
			button.disabled = saved[0]
			button.focus_mode = saved[1]
			button.mouse_filter = saved[2]
		_team_background_states.clear()
		if not play_button.disabled and play_button.focus_mode != Control.FOCUS_NONE:
			play_button.grab_focus()


func _submit_team_name() -> void:
	if _team_state != TeamPopupState.OPEN or _transitioning:
		return
	var cleaned := team_input.text.strip_edges()
	if not _is_valid_team_name(cleaned):
		team_validation.text = "Enter a valid team name."
		return
	if gameplay_destination_scene.is_empty() or not ResourceLoader.exists(gameplay_destination_scene, "PackedScene"):
		team_validation.text = "Gameplay scene is unavailable."
		return
	var fade_node: Node = get_node_or_null("/root/Fade")
	if fade_node == null or not fade_node.has_method("change_scene_with_fade"):
		team_validation.text = "Fade transition is unavailable."
		return
	_team_state = TeamPopupState.SUBMITTING
	_transitioning = true
	_set_team_interaction(false)
	var session_root: Window = get_tree().root
	var previous_name: String = TEAM_SESSION.get_team_name(session_root)
	TEAM_SESSION.set_team_name(session_root, cleaned)
	GameStats.begin_run(cleaned)
	_play_click_sound()
	# The existing Fade autoload outlives the main menu and owns scene navigation.
	var result: int = await fade_node.call("change_scene_with_fade", gameplay_destination_scene)
	if result != OK and is_inside_tree():
		TEAM_SESSION.set_team_name(session_root, previous_name)
		GameStats.cancel_run()
		_transitioning = false
		_team_state = TeamPopupState.OPEN
		_set_team_interaction(true)
		team_validation.text = "Could not start the game. Please try again."
		team_input.grab_focus()
