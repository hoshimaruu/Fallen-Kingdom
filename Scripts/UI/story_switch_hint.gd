extends CanvasLayer
## There is no pre-existing switch prompt in the supplied project. This
## non-interactive hint leaves all character health/skill displays alone.
const InputKeyLabel = preload("res://Scripts/UI/input_key_label.gd")
const DialoguePixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
@onready var switcher: CharacterSwitcher = get_parent() as CharacterSwitcher
@onready var hint: Label = $Hint

func _ready() -> void:
	hint.add_theme_font_override("font", DialoguePixelFont.create_font())
	if switcher == null:
		hint.hide()
		return
	switcher.story_availability_changed.connect(_refresh)
	call_deferred("_refresh")

func _refresh() -> void:
	hint.text = "P1: %s to switch   P2: %s to switch" % [
		InputKeyLabel.for_action(&"p1_switch"), InputKeyLabel.for_action(&"p2_switch")]
	hint.visible = switcher.can_story_switch()
