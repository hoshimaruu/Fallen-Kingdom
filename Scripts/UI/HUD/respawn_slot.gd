@tool
extends Control
## Presentation only: all countdown values come from the existing character timer.
@onready var head: TextureRect = $Head
@onready var dim: TextureRect = $Dim
@onready var radial: TextureProgressBar = $Radial
@onready var radial_track: TextureRect = $RadialTrack
@onready var badge: TextureRect = $Badge
@onready var countdown: Label = $Badge/Countdown
@onready var ring: TextureRect = $Ring
var _was_dead: bool = false
var _initialized: bool = false
var _flash: Tween

func configure(portrait: Texture2D, head_size: float, text_size: int, font: Font, ring_color: Color, dim_strength: float) -> void:
	head.texture = portrait
	# The artwork is authored in 56 px slot coordinates.
	head.size = Vector2.ONE * head_size
	head.position = ((Vector2(56, 56) - head.size) * 0.5).round()
	countdown.add_theme_font_size_override("font_size", text_size)
	if font != null:
		countdown.add_theme_font_override("font", font)
	radial.tint_progress = ring_color
	dim.modulate.a = dim_strength

func set_status(dead: bool, counting: bool, remaining: float, duration: float, feedback_duration: float) -> void:
	var recovered: bool = _initialized and _was_dead and not dead
	_initialized = true
	_was_dead = dead
	dim.visible = dead
	radial.visible = dead and counting and remaining > 0.0 and duration > 0.0
	radial_track.visible = radial.visible
	badge.visible = radial.visible
	if radial.visible:
		radial.value = clampf(remaining / duration * 100.0, 0.0, 100.0)
		countdown.text = str(ceili(remaining))
	else:
		radial.value = 0.0
		countdown.text = ""
	if dead and _flash != null and _flash.is_valid():
		_flash.kill()
		ring.modulate = Color.WHITE
	if recovered and feedback_duration > 0.0 and is_visible_in_tree():
		if _flash != null and _flash.is_valid():
			_flash.kill()
		ring.modulate = Color(1.45, 1.25, 0.75, 1.0)
		_flash = create_tween()
		_flash.tween_property(ring, "modulate", Color.WHITE, feedback_duration)
