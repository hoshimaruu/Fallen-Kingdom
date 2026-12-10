extends CanvasLayer
## Presentation only. Fade owns the persistent map-transition lifecycle.
signal recovery_selected(action: String)
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const ACTIVE = preload("res://Assets/UI/LoadingScreen/diamond_active.png")
const INACTIVE = preload("res://Assets/UI/LoadingScreen/diamond_inactive.png")
const REFERENCE_SIZE := Vector2(1152, 648)

@export_range(1.0, 8.0, 1.0) var knight_scale: float = 4.0
@export_range(1.0, 30.0, 1.0) var knight_fps: float = 10.0
@export_range(8, 64, 8) var loading_font_size: int = 32
@export var label_center: Vector2 = Vector2(576, 364)
@export_range(8, 64, 1) var diamond_size: int = 24
@export_range(0, 32, 1) var diamond_spacing: int = 8
## Entrance duration in seconds.
@export_range(0.01, 2.0, 0.01) var entrance_duration: float = 0.30
## Exit duration in seconds.
@export_range(0.01, 2.0, 0.01) var exit_duration: float = 0.35
@export_enum("Actual progress", "Looping sequence") var progress_mode: int = 0
@onready var root: Control = $LoadingRoot
@onready var content: Control = $LoadingRoot/Content
@onready var knight: AnimatedSprite2D = $LoadingRoot/Content/KnightIdle
@onready var title: Label = $LoadingRoot/Content/LoadingLabel
@onready var indicators: HBoxContainer = $LoadingRoot/Content/ProgressIndicators
@onready var recovery: Control = $LoadingRoot/Content/Recovery
var _elapsed: float = 0.0
var _indeterminate: bool = false

func _ready() -> void:
	var font: Font = PixelFont.create_font()
	for label in [title, $LoadingRoot/Content/Recovery/Message]:
		label.add_theme_font_override("font", font)
		label.add_theme_color_override("font_color", Color("fff1d7"))
		label.add_theme_color_override("font_shadow_color", Color("17121b"))
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)
	title.add_theme_font_size_override("font_size", loading_font_size)
	for button in [$LoadingRoot/Content/Recovery/Retry, $LoadingRoot/Content/Recovery/Menu]:
		button.add_theme_font_override("font", font)
		button.add_theme_font_size_override("font_size", 24)
	$LoadingRoot/Content/Recovery/Retry.pressed.connect(_choose_recovery.bind("retry"))
	$LoadingRoot/Content/Recovery/Menu.pressed.connect(_choose_recovery.bind("menu"))
	knight.scale = Vector2.ONE * knight_scale
	# Original 100x100 frames share a visual center at (54, 47.5).
	knight.position = Vector2(576, 283) - Vector2(4, -2.5) * knight_scale
	knight.speed_scale = knight_fps / 10.0
	title.position = label_center - title.size * 0.5
	indicators.add_theme_constant_override("separation", diamond_spacing)
	for child in indicators.get_children():
		var diamond := child as TextureRect
		diamond.custom_minimum_size = Vector2.ONE * diamond_size
	indicators.size = Vector2(5 * diamond_size + 4 * diamond_spacing, diamond_size)
	indicators.position = Vector2(576, 413) - indicators.size * 0.5
	get_viewport().size_changed.connect(_resize)
	_resize()
	root.modulate.a = 0.0
	recovery.hide()
	root.hide()
	set_process(false)

func _resize() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var factor: float = minf(viewport_size.x / REFERENCE_SIZE.x, viewport_size.y / REFERENCE_SIZE.y)
	content.scale = Vector2.ONE * factor
	content.position = ((viewport_size - REFERENCE_SIZE * factor) * 0.5).round()

func _input(_event: InputEvent) -> void:
	# During the normal loading phase no input should reach the underlying map.
	# Recovery buttons still need ordinary GUI input dispatch.
	if root.visible and not recovery.visible:
		get_viewport().set_input_as_handled()

func prepare() -> void:
	recovery.hide()
	title.show()
	indicators.show()
	_elapsed = 0.0
	_indeterminate = progress_mode == 1
	_set_diamonds(0)
	knight.play("idle")
	root.show()
	set_process(true)

func enter() -> void:
	prepare()
	await _fade_to(1.0, entrance_duration, Tween.EASE_OUT).finished

func leave() -> void:
	await _fade_to(0.0, exit_duration, Tween.EASE_IN).finished
	knight.stop()
	root.hide()
	set_process(false)

func _fade_to(alpha: float, duration: float, easing: Tween.EaseType) -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(easing)
	tween.tween_property(root, "modulate:a", alpha, duration)
	return tween

func update_progress(progress: float, reliable: bool = true) -> void:
	_indeterminate = progress_mode == 1 or not reliable
	if progress >= 1.0 and reliable:
		_indeterminate = false
		_set_diamonds(5)
	elif not _indeterminate:
		_set_diamonds(clampi(floori(progress * 5.0 + 0.00001), 0, 5))

func _set_diamonds(count: int) -> void:
	for index in indicators.get_child_count():
		var diamond := indicators.get_child(index) as TextureRect
		diamond.texture = ACTIVE if index < count else INACTIVE

func _process(delta: float) -> void:
	if _indeterminate and not recovery.visible:
		_elapsed += delta
		_set_diamonds(int(_elapsed / 0.18) % 6)

func show_failure() -> void:
	_indeterminate = false
	title.hide()
	indicators.hide()
	recovery.show()
	$LoadingRoot/Content/Recovery/Retry.grab_focus()

func _choose_recovery(action: String) -> void:
	if not recovery.visible:
		return
	recovery.hide()
	Sfx.play(Sfx.CLICK)
	recovery_selected.emit(action)
