extends CanvasLayer
## Reusable mouse-driven modal. Pending choices are local until the caller commits.
signal selection_confirmed(p1_recruit: String)

const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const P1_HIGHLIGHT = preload("res://Assets/UI/CharacterSelection/card_selected_p1.png")
const P2_HIGHLIGHT = preload("res://Assets/UI/CharacterSelection/card_selected_p2.png")
const P1_BADGE = preload("res://Assets/UI/CharacterSelection/badge_p1.png")
const P2_BADGE = preload("res://Assets/UI/CharacterSelection/badge_p2.png")
const DESIGN_SIZE := Vector2(952, 658)

@export_range(0.5, 1.0, 0.01) var viewport_fit: float = 0.90
## Entrance duration in seconds.
@export_range(0.05, 0.8, 0.01) var entrance_duration: float = 0.22
## Exit duration in seconds.
@export_range(0.05, 0.8, 0.01) var exit_duration: float = 0.18

@onready var shade: ColorRect = $Root/Shade
@onready var layout: Control = $Root/Layout
@onready var panel: Control = $Root/Layout/Panel
@onready var instruction: Label = $Root/Layout/Panel/Instruction
@onready var mage: Control = $Root/Layout/Panel/Cards/Mage
@onready var healer: Control = $Root/Layout/Panel/Cards/Healer
@onready var clear_button: TextureButton = $Root/Layout/Panel/Buttons/Clear
@onready var proceed_button: TextureButton = $Root/Layout/Panel/Buttons/Proceed

var _pending_p1: String = ""
var _interactive: bool = false
var _submitting: bool = false
var _closing: bool = false
var _selection_tween: Tween

func _ready() -> void:
	var font: Font = PixelFont.create_font()
	for child in panel.find_children("*", "Label", true, false):
		var caption := child as Label
		caption.add_theme_font_override("font", font)
	(mage.get_node("Hit") as TextureButton).pressed.connect(_choose.bind("mage"))
	(healer.get_node("Hit") as TextureButton).pressed.connect(_choose.bind("healer"))
	clear_button.pressed.connect(_clear)
	proceed_button.pressed.connect(_confirm)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_render()
	shade.modulate.a = 0.0
	panel.modulate.a = 0.0
	panel.scale = Vector2.ONE * 0.95
	var tween := create_tween().set_parallel(true)
	tween.tween_property(shade, "modulate:a", 1.0, entrance_duration)
	tween.tween_property(panel, "modulate:a", 1.0, entrance_duration)
	tween.tween_property(panel, "scale", Vector2.ONE, entrance_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tween.finished
	if not _closing:
		_interactive = true
		_render()

func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var fit := minf(viewport_size.x / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y) * viewport_fit
	layout.scale = Vector2.ONE * fit
	layout.position = (viewport_size - DESIGN_SIZE * fit) * 0.5

func _input(event: InputEvent) -> void:
	# Escape must never dismiss or bypass the required choice.
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()

func _choose(character_id: String) -> void:
	if not _interactive or _submitting or not _pending_p1.is_empty():
		return
	if character_id not in ["mage", "healer"]:
		return
	Sfx.play(Sfx.CLICK)
	_pending_p1 = character_id
	_render()
	# Brief overlay/badge reveal; the cards never change size.
	_selection_tween = create_tween().set_parallel(true)
	for card: Control in [mage, healer]:
		for path in ["Highlight", "Badge"]:
			var visual := card.get_node(path) as CanvasItem
			visual.modulate.a = 0.0
			_selection_tween.tween_property(visual, "modulate:a", 1.0, 0.12)

func _clear() -> void:
	if not _interactive or _submitting or _pending_p1.is_empty():
		return
	Sfx.play(Sfx.CLICK, 0.85)
	_pending_p1 = ""
	_render()

func _render() -> void:
	if is_instance_valid(_selection_tween):
		_selection_tween.kill()
	var assigned: bool = _pending_p1 in ["mage", "healer"]
	instruction.text = "Both players assigned" if assigned else "Player 1 chooses first"
	_render_card(mage, "mage", assigned)
	_render_card(healer, "healer", assigned)
	clear_button.disabled = not assigned or not _interactive or _submitting
	proceed_button.disabled = not assigned or not _interactive or _submitting

func _render_card(card: Control, character_id: String, assigned: bool) -> void:
	var highlight := card.get_node("Highlight") as TextureRect
	var badge := card.get_node("Badge") as Control
	var badge_art := badge.get_node("Art") as TextureRect
	var badge_text := badge.get_node("Text") as Label
	var hit := card.get_node("Hit") as TextureButton
	highlight.visible = assigned
	badge.visible = assigned
	highlight.modulate.a = 1.0
	badge.modulate.a = 1.0
	hit.disabled = assigned or not _interactive or _submitting
	if assigned:
		var is_p1: bool = _pending_p1 == character_id
		highlight.texture = P1_HIGHLIGHT if is_p1 else P2_HIGHLIGHT
		badge_art.texture = P1_BADGE if is_p1 else P2_BADGE
		badge_text.text = "P1" if is_p1 else "P2"

func _confirm() -> void:
	if not _interactive or _submitting or _pending_p1 not in ["mage", "healer"]:
		return
	_submitting = true
	_interactive = false
	_render()
	Sfx.play(Sfx.CLICK)
	selection_confirmed.emit(_pending_p1)

func reject_confirmation() -> void:
	if _closing:
		return
	_submitting = false
	_interactive = true
	_pending_p1 = ""
	_render()

func close_popup() -> void:
	if _closing:
		return
	_closing = true
	_interactive = false
	_render()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(panel, "scale", Vector2.ONE * 0.95, exit_duration)
	tween.tween_property(panel, "modulate:a", 0.0, exit_duration)
	tween.tween_property(shade, "modulate:a", 0.0, exit_duration)
	await tween.finished
