extends Control
## UI only: all cooldown values come from the actual character script.
@onready var icon: TextureRect = $Icon
@onready var ring: TextureRect = $EmptyRing
@onready var radial: TextureProgressBar = $Cooldown
@onready var time_label: Label = $Time
@onready var key_label: Label = $Keycap/Key
@onready var slot_number: Label = $Number/NumberLabel
const COOLDOWN_TEXTURE = preload("res://Assets/UI/GameplayHUD/Overlays/cooldown.png")

func _ready() -> void:
	# Explicit assignment also guards against stale inherited scene overrides.
	radial.texture_progress = COOLDOWN_TEXTURE
	radial.min_value = 0.0
	radial.max_value = 100.0
	radial.step = 0.0
	radial.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	radial.hide()
	time_label.hide()

func apply_icon_size(requested: float) -> void:
	# The cell and chips stay fixed; only the art and radial overlay resize.
	var side: float = clampf(roundf(requested), 56.0, 76.0)
	var origin: Vector2 = Vector2(roundf((86.0 - side) * 0.5), roundf((78.0 - side) * 0.5))
	for item in [icon, ring, time_label]:
		var control: Control = item as Control
		control.position = origin
		control.size = Vector2.ONE * side
	radial.position = origin
	radial.size = Vector2(COOLDOWN_TEXTURE.get_size())
	radial.scale = Vector2.ONE * side / float(COOLDOWN_TEXTURE.get_width())


func configure(art: Texture2D, key: String, number: int, ability: String) -> void:
	if icon.texture != art:
		icon.texture = art
	icon.visible = art != null
	ring.visible = art == null
	key_label.text = key
	slot_number.text = str(number)
	# No invented icon: a missing matching source is an empty supplied ring.
	tooltip_text = ability if art != null else ability + " (matching icon not supplied)"

func update_cooldown(remaining: float, duration: float, unavailable: bool) -> void:
	var cooling: bool = remaining > 0.001
	radial.visible = cooling or unavailable
	radial.value = clampf(remaining / maxf(duration, 0.001) * 100.0, 0.0, 100.0) if cooling else (100.0 if unavailable else 0.0)
	icon.modulate = Color(0.70, 0.70, 0.70) if cooling or unavailable else Color.WHITE
	ring.modulate = icon.modulate
	time_label.visible = cooling
	# Three characters fit the 76-pixel circle at the reference font size.
	# Keep tenths below ten seconds; use whole seconds above that.
	if cooling:
		time_label.text = "%.1f" % (ceilf(remaining * 10.0) / 10.0) if remaining <= 9.9 else str(ceili(remaining))
	else:
		time_label.text = ""
