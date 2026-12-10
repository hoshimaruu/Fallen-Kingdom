extends CanvasLayer
## Reusable lower-third. It knows only dialogue data and never starts a battle.
signal completed(cutscene_id: String, reason: String)
signal speaker_changed(speaker: String)

const DialoguePixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const REFERENCE_SIZE := Vector2(1820, 560)
const REFERENCE_VIEWPORT := Vector2(1920, 1080)

@export_file("*.json") var dialogue_data_path: String = "res://Data/map_1_dialogue.json"
@export var lowerboxes: Dictionary = {}
@export var dialogue_font: Font
@export_range(1.0, 120.0, 1.0) var typing_speed: float = 35.0
## Entrance duration in seconds.
@export_range(0.05, 2.0, 0.05) var entrance_duration: float = 0.35
## Exit duration in seconds.
@export_range(0.05, 2.0, 0.05) var exit_duration: float = 0.25
## Entrance distance in pixels.
@export_range(0.0, 400.0, 1.0) var entrance_distance: float = 100.0
@export var skip_available: bool = true
@export_range(0.0, 0.5, 0.01) var advance_debounce: float = 0.0
@export_range(16, 64, 8) var dialogue_text_size: int = 40
@export_range(16, 64, 8) var speaker_name_size: int = 40
@export var interface_offset: Vector2 = Vector2.ZERO

@onready var screen: Control = $Screen
@onready var layout: Control = $Screen/Layout
@onready var dialogue_root: Control = $Screen/Layout/DialogueRoot
@onready var lowerbox: TextureRect = $Screen/Layout/DialogueRoot/Lowerbox
@onready var speaker_name: Label = $Screen/Layout/DialogueRoot/SpeakerName
@onready var dialogue_text: RichTextLabel = $Screen/Layout/DialogueRoot/DialogueText
@onready var click_area: Control = $Screen/Layout/DialogueRoot/DialogueClickArea
@onready var skip_button: TextureButton = $Screen/Layout/DialogueRoot/SkipButton
@onready var animation_player: AnimationPlayer = $Screen/Layout/DialogueRoot/AnimationPlayer

var _cutscenes: Dictionary = {}
var _pages: Array[Dictionary] = []
var _page_index: int = 0
var _active_id: String = ""
var _phase: String = "idle"
var _reveal: float = 0.0
var _total: int = 0
var _panel_image: Image
var _finish_reason: String = ""
var _last_advance_ms: int = -1000

func _ready() -> void:
	get_viewport().size_changed.connect(_resize)
	click_area.gui_input.connect(_on_lowerbox_input)
	skip_button.pressed.connect(_on_skip)
	animation_player.animation_finished.connect(_on_animation_finished)
	if dialogue_font == null:
		dialogue_font = DialoguePixelFont.create_font()
	speaker_name.add_theme_font_override("font", dialogue_font)
	speaker_name.add_theme_font_size_override("font_size", speaker_name_size)
	dialogue_text.add_theme_font_override("normal_font", dialogue_font)
	dialogue_text.add_theme_font_size_override("normal_font_size", dialogue_text_size)
	var skip_image: Image = skip_button.texture_normal.get_image()
	if skip_image != null:
		if skip_image.is_compressed():
			skip_image.decompress()
		var mask := BitMap.new()
		mask.create_from_image_alpha(skip_image, 0.1)
		skip_button.texture_click_mask = mask
	_load_data()
	_configure_animation_distance()
	_resize()
	dialogue_root.hide()
	set_process(false)

func _load_data() -> void:
	if not FileAccess.file_exists(dialogue_data_path):
		push_error("[DIALOGUE] Missing JSON: " + dialogue_data_path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dialogue_data_path))
	if parsed is Dictionary and parsed.get("cutscenes") is Dictionary:
		_cutscenes = parsed["cutscenes"]
	else:
		push_error("[DIALOGUE] Invalid cutscene JSON")

func _resize() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := minf(viewport_size.x / REFERENCE_VIEWPORT.x, viewport_size.y / REFERENCE_VIEWPORT.y)
	layout.scale = Vector2.ONE * factor
	layout.position = Vector2((viewport_size.x - REFERENCE_SIZE.x * factor) * 0.5,
		viewport_size.y - REFERENCE_SIZE.y * factor) + interface_offset * factor

func _configure_animation_distance() -> void:
	# Each animation is local to its instantiated scene, so Inspector edits do
	# not affect another dialogue instance. Position track is authored in the scene.
	for anim_name in ["lowerbox_enter", "lowerbox_exit"]:
		var anim: Animation = animation_player.get_animation(anim_name)
		var track := anim.find_track(NodePath(".:position"), Animation.TYPE_VALUE)
		if track >= 0:
			var key := 0 if anim_name == "lowerbox_enter" else 1
			anim.track_set_key_value(track, key, Vector2(0, entrance_distance))

func begin_cutscene(cutscene_id: String) -> bool:
	if _phase != "idle":
		push_warning("[DIALOGUE] Busy; rejected " + cutscene_id)
		return false
	var entries: Variant = _cutscenes.get(cutscene_id, [])
	if not entries is Array or entries.is_empty():
		push_error("[DIALOGUE] No entries for " + cutscene_id)
		return false
	_pages.clear()
	for entry in entries:
		if not entry is Dictionary:
			continue
		var texture_key := String(entry.get("lowerbox", ""))
		if not lowerboxes.get(texture_key) is Texture2D:
			push_error("[DIALOGUE] Missing lowerbox: " + texture_key)
			_pages.clear()
			return false
		for page in _paginate(String(entry.get("text", ""))):
			_pages.append({"speaker": String(entry.get("speaker", "")),
				"lowerbox": texture_key, "text": page})
	if _pages.is_empty():
		return false
	_active_id = cutscene_id
	_last_advance_ms = -1000
	_page_index = 0
	_phase = "entering"
	_finish_reason = ""
	_show_page()
	skip_button.visible = skip_available
	skip_button.disabled = true
	dialogue_root.position = Vector2(0, entrance_distance)
	dialogue_root.modulate.a = 0.0
	dialogue_root.show()
	animation_player.play("lowerbox_enter", -1.0, 0.35 / maxf(entrance_duration, 0.01))
	return true

func _paginate(text: String) -> Array[String]:
	# Measure actual font widths with a conservative wrap margin. Keep all
	# characters (including spaces) exactly as supplied, even at page breaks.
	var pages: Array[String] = []
	var width_limit := dialogue_text.size.x - 24.0
	var line_height := dialogue_font.get_height(dialogue_text_size) + 8.0
	var max_lines := maxi(1, floori((dialogue_text.size.y - 12.0) / line_height))
	var page_start: int = 0
	var line := ""
	var lines: int = 1
	var cursor: int = 0
	while cursor < text.length():
		var next_space := text.find(" ", cursor)
		var end := text.length() if next_space < 0 else next_space + 1
		var word := text.substr(cursor, end - cursor)
		var trial := line + word
		if not line.is_empty() and dialogue_font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, dialogue_text_size).x > width_limit:
			lines += 1
			line = ""
			if lines > max_lines:
				pages.append(text.substr(page_start, cursor - page_start))
				page_start = cursor
				lines = 1
		line += word
		cursor = end
	pages.append(text.substr(page_start))
	return pages

func _show_page() -> void:
	var page: Dictionary = _pages[_page_index]
	lowerbox.texture = lowerboxes[page["lowerbox"]] as Texture2D
	_panel_image = lowerbox.texture.get_image()
	if _panel_image != null and _panel_image.is_compressed():
		_panel_image.decompress()
	speaker_name.text = page["speaker"]
	Sfx.play(Sfx.VOICE, 1.0, -19.0)
	speaker_changed.emit(speaker_name.text)
	dialogue_text.text = page["text"]
	dialogue_text.visible_characters = 0
	_total = dialogue_text.get_total_character_count()
	_reveal = 0.0

func _process(delta: float) -> void:
	if _phase != "reading":
		return
	_reveal = minf(float(_total), _reveal + typing_speed * delta)
	dialogue_text.visible_characters = floori(_reveal)
	if _reveal >= _total:
		dialogue_text.visible_characters = -1
		set_process(false)

func _on_lowerbox_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	click_area.accept_event()
	if not event.pressed or _phase != "reading":
		return
	# The full 1820x560 texture contains transparent margins. Only artwork
	# pixels advance, not the empty space around it.
	var pixel := Vector2i(event.position)
	if _panel_image == null or not Rect2i(Vector2i.ZERO, _panel_image.get_size()).has_point(pixel):
		return
	if _panel_image.get_pixelv(pixel).a < 0.1:
		return
	var now := Time.get_ticks_msec()
	if now - _last_advance_ms < int(advance_debounce * 1000.0):
		return
	_last_advance_ms = now
	if _reveal < _total:
		_reveal = float(_total)
		dialogue_text.visible_characters = -1
		set_process(false)
		return
	if _page_index + 1 < _pages.size():
		_page_index += 1
		_show_page()
		set_process(true)
	else:
		_finish("completed")

func _on_skip() -> void:
	if _phase == "reading" and skip_available:
		_finish("skipped")

func _finish(reason: String) -> void:
	if _phase != "reading":
		return
	_phase = "exiting"
	_finish_reason = reason
	set_process(false)
	skip_button.disabled = true
	animation_player.play("lowerbox_exit", -1.0, 0.25 / maxf(exit_duration, 0.01))

func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"lowerbox_enter" and _phase == "entering":
		_phase = "reading"
		skip_button.disabled = not skip_available
		set_process(true)
	elif anim_name == &"lowerbox_exit" and _phase == "exiting":
		var finished_id := _active_id
		var reason := _finish_reason
		dialogue_root.hide()
		_active_id = ""
		_phase = "idle"
		_pages.clear()
		completed.emit(finished_id, reason)
