class_name BossCinematic
extends Node

# Building blocks for a boss cutscene: letterbox bars, captions, a big title,
# a screen flash, a camera that zooms onto something, and a camera shake.
# Everything runs on real time and keeps working while the game is paused.
#
#   var cine := BossCinematic.new()
#   get_tree().root.add_child(cine)
#   await cine.bars_in()
#   await cine.focus_camera(position, 1.5)
#   await cine.caption("Some line")
#   cine.flash()
#   await cine.title("THE KING UNBOUND")
#   await cine.finish()          # bars out, camera back, removes itself

var bar_height: float = 0.0
var title_color: Color = Color(1.0, 0.85, 0.35)
var title_font_size: int = 52
var caption_font_size: int = 22

var _layer: CanvasLayer
var _top: ColorRect
var _bottom: ColorRect
var _flash: ColorRect
var _caption: Label
var _title: Label
var _screen: Vector2 = Vector2.ZERO
var _camera: Camera2D
var _camera_start_pos: Vector2 = Vector2.ZERO
var _camera_start_zoom: Vector2 = Vector2.ONE
var _camera_moved: bool = false
var _shake_token: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_camera = get_viewport().get_camera_2d()

	if _camera != null:
		_camera_start_pos = _camera.global_position
		_camera_start_zoom = _camera.zoom

	_layer = CanvasLayer.new()
	_layer.layer = 100
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)

	_screen = get_viewport().get_visible_rect().size
	bar_height = _screen.y * 0.14

	_top = _bar(Vector2(0.0, -bar_height))
	_bottom = _bar(Vector2(0.0, _screen.y))

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash.size = _screen
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_flash)

	_caption = Label.new()
	_caption.size = Vector2(_screen.x, 40.0)
	_caption.position = Vector2(0.0, _screen.y - bar_height * 0.72)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", caption_font_size)
	_caption.add_theme_color_override("font_color", Color(0.95, 0.93, 1.0))
	_caption.modulate.a = 0.0
	_layer.add_child(_caption)

	_title = Label.new()
	_title.size = Vector2(_screen.x, 80.0)
	_title.position = Vector2(0.0, _screen.y * 0.2)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", title_font_size)
	_title.add_theme_color_override("font_color", title_color)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 10)
	_title.modulate.a = 0.0
	_layer.add_child(_title)


func _bar(pos: Vector2) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color.BLACK
	bar.size = Vector2(_screen.x, bar_height)
	bar.position = pos
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bar)
	return bar


# Waits real seconds, even in slow motion or while the game is paused.
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func bars_in(seconds: float = 0.7) -> void:
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_top, "position:y", 0.0, seconds)
	tween.tween_property(_bottom, "position:y", _screen.y - bar_height, seconds)
	await wait(seconds)


func bars_out(seconds: float = 0.6) -> void:
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_top, "position:y", -bar_height, seconds)
	tween.tween_property(_bottom, "position:y", _screen.y, seconds)
	await wait(seconds)


# Slides the camera to a world position and zooms in (factor 1.5 = 50% closer).
func focus_camera(world_pos: Vector2, zoom_factor: float = 1.5, seconds: float = 1.1) -> void:
	if _camera == null or not is_instance_valid(_camera):
		await wait(seconds)
		return

	_camera_moved = true

	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "global_position", world_pos, seconds)
	tween.tween_property(_camera, "zoom", _camera_start_zoom * zoom_factor, seconds)
	await wait(seconds)


# A slow push towards the subject while a line plays.
func creep_camera(world_pos: Vector2, zoom_factor: float, seconds: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return

	_camera_moved = true

	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "global_position", world_pos, seconds)
	tween.tween_property(_camera, "zoom", _camera_start_zoom * zoom_factor, seconds)


func restore_camera(seconds: float = 0.7) -> void:
	if _camera == null or not is_instance_valid(_camera) or not _camera_moved:
		return

	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "global_position", _camera_start_pos, seconds)
	tween.tween_property(_camera, "zoom", _camera_start_zoom, seconds)


func caption(line: String, hold: float = 1.5) -> void:
	_caption.text = line

	var fade_in: Tween = create_tween()
	fade_in.tween_property(_caption, "modulate:a", 1.0, 0.45)
	await wait(0.45 + hold)

	var fade_out: Tween = create_tween()
	fade_out.tween_property(_caption, "modulate:a", 0.0, 0.4)
	await wait(0.45)


func flash(peak: float = 0.9, fade_in: float = 0.1, fade_out: float = 0.55, color: Color = Color.WHITE) -> void:
	_flash.color = Color(color.r, color.g, color.b, 0.0)

	var tween: Tween = create_tween()
	tween.tween_property(_flash, "color:a", peak, fade_in)
	tween.tween_property(_flash, "color:a", 0.0, fade_out)


func title(text: String, hold: float = 1.8) -> void:
	_title.text = text
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2(1.6, 1.6)

	var pop: Tween = create_tween().set_parallel(true)
	pop.tween_property(_title, "modulate:a", 1.0, 0.4)
	pop.tween_property(_title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await wait(hold)

	var out: Tween = create_tween()
	out.tween_property(_title, "modulate:a", 0.0, 0.5)


# A rumble on the camera.
func shake(strength: float = 5.0, duration: float = 1.0) -> void:
	if _camera == null or not is_instance_valid(_camera):
		return

	_shake_token += 1
	var token: int = _shake_token
	var elapsed: float = 0.0

	while elapsed < duration and is_instance_valid(_camera) and token == _shake_token:
		var falloff: float = 1.0 - elapsed / maxf(duration, 0.01)
		_camera.offset = Vector2(randf_range(-strength, strength), randf_range(-strength, strength)) * falloff
		await wait(0.03)
		elapsed += 0.03

	if is_instance_valid(_camera) and token == _shake_token:
		_camera.offset = Vector2.ZERO


# Bars away, camera back, then this node removes itself.
func finish(bars_seconds: float = 0.6, camera_seconds: float = 0.7) -> void:
	restore_camera(camera_seconds)
	await bars_out(bars_seconds)
	await wait(maxf(camera_seconds - bars_seconds, 0.0) + 0.05)

	if is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO

	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO
