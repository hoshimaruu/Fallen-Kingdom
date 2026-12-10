extends CanvasLayer
## One map-local HUD. Transitions are presentation only; stage controllers own gameplay.
signal hud_transition_finished(hud_visible: bool)
const PlayerPanel = preload("res://Scripts/UI/HUD/player_hud.gd")
const RespawnRoster = preload("res://Scripts/UI/HUD/respawn_roster.gd")
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const MAPS := ["res://Scenes/Map_1/Map_1.tscn", "res://Scenes/Map_2/map_2.tscn", "res://Scenes/Map_3/Map_3.tscn"]
@export_range(0.5, 1.3, 0.05) var hud_scale: float = 1.0
@export_range(70.0, 98.0, 1.0) var profile_size: float = 98.0
@export_range(56.0, 76.0, 1.0) var skill_icon_size: float = 76.0
@export_range(12.0, 40.0, 1.0) var panel_spacing: float = 24.0
@export_range(8.0, 40.0, 1.0) var bottom_margin: float = 20.0
@export_range(16, 40, 8) var font_size: int = 24
@export var stage_plaque_position: Vector2 = Vector2(0, 12)
@export var settings_button_position: Vector2 = Vector2(16, 14)
@export var hud_font: Font
@export_group("Cinematic transitions")
@export var enable_hud_animations: bool = true
## Hud entrance duration in seconds.
@export_range(0.01, 2.0, 0.01) var hud_entrance_duration: float = 0.45
## Hud exit duration in seconds.
@export_range(0.01, 2.0, 0.01) var hud_exit_duration: float = 0.30
@export_range(1.0, 1.3, 0.01) var border_entrance_scale: float = 1.08
## Bottom slide distance in pixels.
@export_range(0.0, 200.0, 1.0) var bottom_slide_distance: float = 80.0
## Stage slide distance in pixels.
@export_range(0.0, 200.0, 1.0) var stage_slide_distance: float = 60.0
@onready var screen: Control = $Screen
@onready var royal_border: TextureRect = $Screen/RoyalScreenBorder
@onready var bottom: Control = $Screen/Bottom
@onready var stage_plaque: TextureRect = $Screen/StagePlaque
@onready var stage_label: Label = $Screen/StagePlaque/StageLabel
@onready var respawn_roster: RespawnRoster = $Screen/RespawnRoster
@onready var gear: TextureButton = $Screen/SettingsButton
@onready var panels: Array[PlayerPanel] = [$Screen/Bottom/Player1 as PlayerPanel, $Screen/Bottom/Player2 as PlayerPanel]
var _keycap_font: Font
var _owns_pause: bool = false
var _elapsed: float = 0.1
var _cinematic_hold: bool = false
var _phase: String = "hidden"
var _motion: Tween
var _motion_id: int = 0
var _request_id: int = 0
var _viewport_ratio: float = 1.0
var _bottom_rest: Vector2 = Vector2.ZERO
var _stage_rest: Vector2 = Vector2.ZERO
var _bottom_slide: float = 0.0
var _stage_slide: float = 0.0

func _ready() -> void:
	screen.hide()
	gear.disabled = true
	if hud_font == null:
		hud_font = PixelFont.create_font()
		_keycap_font = _create_keycap_font()
	else:
		_keycap_font = hud_font
	for panel in panels:
		panel.apply_sizes(profile_size, skill_icon_size)
	_apply_font(screen)
	gear.pressed.connect(_toggle_pause)
	get_viewport().size_changed.connect(_resize)
	_resize()

func _create_keycap_font() -> Font:
	# Use the same original pixel font, with only keycap punctuation enlarged.
	# Dialogue and decimal countdown punctuation retain their original glyphs.
	var font: Font = PixelFont.create_font()
	if not font is FontFile:
		return font
	var bitmap: FontFile = font as FontFile
	var glyph_size: Vector2i = Vector2i(8, 0)
	var atlas: Image = bitmap.get_texture_image(0, glyph_size, 0)
	if atlas == null or atlas.is_empty():
		return font
	var marks: Dictionary = {".": [0, 0, 6, 6, 0, 0, 0], ",": [0, 0, 6, 6, 4, 8, 0]}
	for character: String in marks:
		var code: int = character.unicode_at(0)
		var uv: Rect2 = bitmap.get_glyph_uv_rect(0, glyph_size, code)
		if uv.size.x < 5 or uv.size.y < 7:
			continue
		var origin: Vector2i = Vector2i(uv.position)
		var rows: Array = marks[character]
		for y in range(7):
			for x in range(5):
				var on: bool = (int(rows[y]) & (1 << (4 - x))) != 0
				atlas.set_pixel(origin.x + x, origin.y + y, Color.WHITE if on else Color(1, 1, 1, 0))
	bitmap.set_texture_image(0, glyph_size, 0, atlas)
	return bitmap

func _apply_font(node: Node) -> void:
	if node == respawn_roster:
		return
	if node is Label:
		var label: Label = node as Label
		var selected_font: Font = _keycap_font if label.name == "Key" else hud_font
		label.add_theme_font_override("font", selected_font)
		var authored_size: int = label.get_theme_font_size("font_size")
		# Sizes are authored in panel coordinates: 32 * 0.61 = 19.52 px.
		# The original integer pixel font is retained. Fit only when needed.
		var requested_size: int = maxi(8, roundi(float(authored_size) * font_size / 24.0 / 8.0) * 8)
		var sample: String = label.text
		if label.name == "CharacterName":
			sample = "Aurelian"
		elif label.name == "Time":
			sample = "9.9"
		elif label.name == "SwitchHint":
			sample = "R SWITCH"
		while requested_size > 8 and (selected_font.get_string_size(sample, HORIZONTAL_ALIGNMENT_LEFT, -1, requested_size).x + 4.0 > label.size.x or selected_font.get_height(requested_size) + 4.0 > label.size.y):
			requested_size -= 8
		label.add_theme_font_size_override("font_size", requested_size)
		# Bitmap fonts may have no outline cache. A tiny hard shadow provides
		# contrast even on engines that do not draw the native outline.
		if label.name != "NumberLabel":
			label.add_theme_color_override("font_shadow_color", Color("17121b"))
			label.add_theme_constant_override("shadow_offset_x", 1)
			label.add_theme_constant_override("shadow_offset_y", 1)
	for child in node.get_children():
		_apply_font(child)

func _resize() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var ratio: float = minf(vp.x / 1152.0, vp.y / 648.0)
	_viewport_ratio = ratio
	royal_border.pivot_offset = vp * 0.5
	var first_width: float = panels[0].panel_width()
	var second_width: float = panels[1].panel_width()
	var total: float = first_width + second_width + panel_spacing
	var factor: float = minf(ratio * 0.61 * hud_scale, maxf(0.05, (vp.x - 24.0 * ratio) / total))
	bottom.scale = Vector2.ONE * factor
	bottom.size = Vector2(total, 130.0)
	_bottom_rest = Vector2((vp.x - total * factor) * 0.5, vp.y - 130.0 * factor - bottom_margin * ratio).round()
	panels[1].position.x = first_width + panel_spacing
	stage_plaque.scale = Vector2.ONE * ratio * 0.50
	_stage_rest = Vector2((vp.x - 557.0 * ratio * 0.50) * 0.5 + stage_plaque_position.x * ratio, stage_plaque_position.y * ratio)
	gear.scale = Vector2.ONE * ratio * 0.50
	gear.position = Vector2(vp.x - 98.0 * ratio * 0.50 - settings_button_position.x * ratio, settings_button_position.y * ratio)

	respawn_roster.scale = Vector2.ONE * ratio
	respawn_roster.size = Vector2(vp.x / maxf(ratio, 0.01), 60.0 * float(respawn_roster.portrait_size) / 56.0)
	_apply_slide_positions()

# Animate offsets from the latest layout, never from a previous tween's end.
# Bottom is already a group containing both players, not a Container child.
func _apply_slide_positions() -> void:
	bottom.position = _bottom_rest + Vector2(0, _bottom_slide * _viewport_ratio)
	stage_plaque.position = _stage_rest + Vector2(0, _stage_slide * _viewport_ratio)
	var plaque_size: Vector2 = stage_plaque.size * stage_plaque.scale
	respawn_roster.position = (stage_plaque.position + Vector2(plaque_size.x * 0.5 - respawn_roster.size.x * respawn_roster.scale.x * 0.5, plaque_size.y) + respawn_roster.roster_offset * _viewport_ratio).round()

func _set_bottom_slide(value: float) -> void:
	_bottom_slide = value
	_apply_slide_positions()

func _set_stage_slide(value: float) -> void:
	_stage_slide = value
	_apply_slide_positions()

# Called by a stage's _ready before the HUD itself may be ready.
func hold_for_cutscene() -> void:
	_request_id += 1
	_cinematic_hold = true
	if is_node_ready():
		gear.disabled = true

func _map_transitioning() -> bool:
	var controller: Node = get_parent().get_node_or_null("Functions")
	return controller != null and controller.get("_transition_started") == true

func _can_draw() -> bool:
	var map: Node = get_parent()
	if map == null or get_tree().current_scene != map or map.scene_file_path not in MAPS:
		return false
	var dialogue: Control = map.get_node_or_null("DialogueUI/Screen/Layout/DialogueRoot") as Control
	var fade: ColorRect = get_node_or_null("/root/Fade/ColorRect") as ColorRect
	return not _map_transitioning() and not (dialogue != null and dialogue.is_visible_in_tree()) and not (fade != null and fade.modulate.a > 0.001)

# Overhead bars can stay visible while the HUD exits, but not while a lowerbox
# is active, during a fade, or until the full entrance has finished.
func allows_overhead_healthbars() -> bool:
	return is_node_ready() and _phase in ["visible", "exiting"] and _can_draw()

func hide_gameplay_hud() -> void:
	hold_for_cutscene()
	if _phase != "hidden":
		_start_transition(false)
	while is_inside_tree() and _phase == "exiting":
		await get_tree().process_frame

func show_gameplay_hud() -> void:
	# Keep the automatic visibility loop from racing the stage continuation.
	_request_id += 1
	var request: int = _request_id
	_cinematic_hold = true
	while is_inside_tree() and request == _request_id:
		if _map_transitioning():
			return
		if _can_draw():
			_start_transition(true)
			if _phase == "visible":
				break
		await get_tree().process_frame
	if is_inside_tree() and request == _request_id:
		_cinematic_hold = false
		gear.disabled = _phase != "visible"

func _stop_motion() -> void:
	_motion_id += 1
	if _motion != null and _motion.is_valid():
		_motion.kill()
	_motion = null

func _snap_transition(entering: bool) -> void:
	var alpha: float = 1.0 if entering else 0.0
	royal_border.scale = Vector2.ONE * (1.0 if entering else border_entrance_scale)
	royal_border.modulate.a = alpha
	bottom.modulate.a = alpha
	stage_plaque.modulate.a = alpha
	respawn_roster.modulate.a = alpha
	gear.modulate.a = alpha
	_set_bottom_slide(0.0 if entering else bottom_slide_distance)
	_set_stage_slide(0.0 if entering else -stage_slide_distance)

func _force_hidden() -> void:
	if _phase == "hidden":
		return
	_stop_motion()
	_phase = "hidden"
	gear.disabled = true
	screen.hide()
	_snap_transition(false)

func _start_transition(entering: bool) -> void:
	if entering and _phase in ["entering", "visible"]:
		return
	if not entering and _phase in ["exiting", "hidden"]:
		return
	var was_hidden: bool = _phase == "hidden"
	_stop_motion()
	var ticket: int = _motion_id
	gear.disabled = true
	if entering:
		_refresh(get_parent())
		if was_hidden:
			_snap_transition(false)
		screen.show()
	_phase = "entering" if entering else "exiting"
	if not enable_hud_animations:
		_finish_transition(entering, ticket)
		return
	var duration: float = hud_entrance_duration if entering else hud_exit_duration
	var bottom_time: float = duration * (0.40 / 0.45) if entering else duration
	var stage_time: float = duration * (0.35 / 0.45) if entering else duration
	var gear_time: float = duration * (0.30 / 0.45) if entering else duration
	var alpha: float = 1.0 if entering else 0.0
	_motion = create_tween().set_parallel(true)
	_motion.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_motion.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if entering else Tween.EASE_IN)
	_motion.tween_property(royal_border, "scale", Vector2.ONE * (1.0 if entering else border_entrance_scale), duration)
	_motion.tween_property(royal_border, "modulate:a", alpha, duration)
	_motion.tween_method(_set_bottom_slide, _bottom_slide, 0.0 if entering else bottom_slide_distance, bottom_time)
	_motion.tween_property(bottom, "modulate:a", alpha, bottom_time)
	_motion.tween_method(_set_stage_slide, _stage_slide, 0.0 if entering else -stage_slide_distance, stage_time)
	_motion.tween_property(stage_plaque, "modulate:a", alpha, stage_time)
	_motion.tween_property(respawn_roster, "modulate:a", alpha, stage_time)
	_motion.tween_property(gear, "modulate:a", alpha, gear_time)
	_motion.finished.connect(_finish_transition.bind(entering, ticket), CONNECT_ONE_SHOT)

func _finish_transition(entering: bool, ticket: int) -> void:
	if ticket != _motion_id:
		return
	_motion = null
	_snap_transition(entering)
	_phase = "visible" if entering else "hidden"
	screen.visible = entering
	gear.disabled = not entering or _cinematic_hold
	hud_transition_finished.emit(entering)

func _process(delta: float) -> void:
	if not _can_draw():
		_force_hidden()
		return
	if not _cinematic_hold and _phase == "hidden":
		_start_transition(true)
	if _phase == "hidden":
		return
	_elapsed += delta
	if _elapsed >= 0.05:
		_elapsed = 0.0
		_refresh(get_parent())

func _refresh(map: Node) -> void:
	var current: Dictionary = {}
	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player) or player.is_queued_for_deletion() or not map.is_ancestor_of(player):
			continue
		var id: int = int(player.get("player_id"))
		if id in [1, 2]:
			current[id] = player
	respawn_roster.refresh(map, current)
	var switcher: CharacterSwitcher = map.get_node_or_null("Functions/CharacterSwitcher") as CharacterSwitcher
	for index in range(2):
		var can_switch: bool = switcher != null and switcher.can_story_switch(index + 1)
		panels[index].refresh(current.get(index + 1) as Node, can_switch)
	var stage: int = 1
	for index in range(1, 4):
		var room: Node = map.get_node_or_null("Functions/Room%d" % index)
		if room == null:
			continue
		if room.get("has_started") == true:
			stage = maxi(stage, index)
		if room.get("is_cleared") == true:
			stage = maxi(stage, mini(index + 1, 3))
	stage_label.text = "STAGE %d/3" % stage

func _toggle_pause() -> void:
	# The supplied project has no pause/settings controller to connect to.
	# A minimal pause/resume toggle uses the existing SceneTree pause facility.
	if _phase != "visible" or _cinematic_hold or not _can_draw():
		return
	if _owns_pause:
		get_tree().paused = false
		_owns_pause = false
	elif not get_tree().paused:
		_owns_pause = true
		get_tree().paused = true
	gear.tooltip_text = "Resume" if _owns_pause else "Pause"

func _exit_tree() -> void:
	_stop_motion()
	if _owns_pause:
		get_tree().paused = false
