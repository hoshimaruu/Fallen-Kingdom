extends CanvasLayer
## Presentation only: the Map 1 controller owns restarting the encounter.
signal retry_requested
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
## Entrance duration in seconds.
@export var entrance_duration: float = 0.25
## Exit duration in seconds.
@export var exit_duration: float = 0.18
@onready var screen: Control = $Screen
@onready var panel: Control = $Screen/Center/Panel
@onready var shade: ColorRect = $Screen/Shade
@onready var restart: Button = $Screen/Center/Panel/Restart
var _busy: bool = false

func _ready() -> void:
	var font: Font = PixelFont.create_font()
	for node in [$Screen/Center/Panel/Title, $Screen/Center/Panel/Stage, $Screen/Center/Panel/Message, restart]:
		node.add_theme_font_override("font", font)
	restart.pressed.connect(_on_restart_pressed)
	restart.disabled = true
	screen.hide()

func show_retry() -> void:
	if screen.visible:
		return
	_busy = true
	restart.disabled = true
	screen.show()
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2.ONE * 0.88
	panel.modulate.a = 0.0
	shade.modulate.a = 0.0
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2.ONE, entrance_duration)
	tween.tween_property(panel, "modulate:a", 1.0, entrance_duration)
	tween.tween_property(shade, "modulate:a", 1.0, entrance_duration)
	await tween.finished
	if not is_inside_tree():
		return
	_busy = false
	restart.disabled = false

func _on_restart_pressed() -> void:
	if _busy or restart.disabled:
		return
	_busy = true
	restart.disabled = true
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(panel, "scale", Vector2.ONE * 0.9, exit_duration)
	tween.tween_property(panel, "modulate:a", 0.0, exit_duration)
	tween.tween_property(shade, "modulate:a", 0.0, exit_duration)
	await tween.finished
	if not is_inside_tree():
		return
	screen.hide()
	_busy = false
	Sfx.play(Sfx.CLICK)
	retry_requested.emit()
