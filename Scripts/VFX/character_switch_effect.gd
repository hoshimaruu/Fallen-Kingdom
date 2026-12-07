extends Node2D
## Cosmetic only: follows the replacement character and frees itself after one burst.
## A local 4x2 sheet overrides the built-in pixel effect automatically.

const SHEET_PATH := "res://Assets/VFX/CharacterSwitch/character_switch.png"
var target: Node2D
var duration: float = 0.8
var effect_width: float = 100.0
var feet_offset := Vector2(0, 8)
var _elapsed: float = 0.0
var _sprite: Sprite2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 5
	if ResourceLoader.exists(SHEET_PATH):
		var sheet := load(SHEET_PATH) as Texture2D
		if sheet != null:
			_sprite = Sprite2D.new()
			_sprite.texture = sheet
			_sprite.hframes = 4
			_sprite.vframes = 2
			var cell_size := sheet.get_size() / Vector2(4, 2)
			_sprite.scale = Vector2.ONE * effect_width / cell_size.x
			# Ring baseline sits near 90% of each cell, below its center.
			_sprite.position.y = -cell_size.y * 0.40 * _sprite.scale.y
			add_child(_sprite)
	_sync_position()


func _process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		queue_free()
		return
	_elapsed += delta
	if _elapsed >= duration or target.get("dead") == true:
		queue_free()
		return
	_sync_position()
	if _sprite != null:
		_sprite.frame = mini(7, int(_elapsed / duration * 8.0))
	else:
		queue_redraw()


func _sync_position() -> void:
	if is_instance_valid(target):
		global_position = target.global_position + feet_offset


func _draw() -> void:
	if _sprite != null:
		return
	# Eight discrete poses; square pixels and no opaque background.
	var phase := mini(7, int(_elapsed / duration * 8.0))
	var strength: float = [0.15, 0.4, 0.7, 0.9, 1.0, 0.7, 0.35, 0.1][phase]
	var unit := effect_width / 50.0
	var gold := Color("d5aa50")
	var violet := Color("8855bb")
	var cream := Color("fff0b0")
	if phase > 0 and phase < 7:
		for i in range(28):
			var angle := TAU * float(i) / 28.0
			var point := Vector2(cos(angle) * 19.0, sin(angle) * 5.0) * unit
			draw_rect(Rect2(point.snapped(Vector2.ONE), Vector2.ONE * unit * 2.0), Color(gold, strength))
	for i in range(14):
		var progress := float(phase) / 7.0
		var angle := float(i) * 2.39996 + progress * 5.0
		var height := fmod(float(i) * 3.7 + progress * 40.0, 40.0)
		var point := Vector2(cos(angle) * (12.0 + strength * 6.0), -height) * unit
		var color := violet if i % 3 != 0 else gold
		draw_rect(Rect2(point.snapped(Vector2.ONE), Vector2.ONE * unit * 2.0), Color(color, strength))
	if phase in [3, 4, 5]:
		for side in [-1.0, 1.0]:
			var point := Vector2(side * 12.0, -25.0) * unit
			draw_rect(Rect2(point, Vector2(2, 12) * unit), Color(cream, strength))
