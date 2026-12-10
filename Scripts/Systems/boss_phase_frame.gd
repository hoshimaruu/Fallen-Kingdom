extends ColorRect

const FRAME_SHADER = preload("res://Scripts/Systems/boss_phase_frame.gdshader")

static func mount(layer: CanvasLayer, tint: Color, matte_height: float = 0.10) -> ColorRect:
	var frame := ColorRect.new()
	var ink := ShaderMaterial.new()
	ink.shader = FRAME_SHADER
	ink.set_shader_parameter("accent", tint)
	ink.set_shader_parameter("matte_height", matte_height)
	frame.material = ink
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.modulate.a = 0.0
	layer.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return frame

# A separate camera keeps the gameplay camera's zoom, limits and follow state intact.
static func make_shot(host: Node) -> Camera2D:
	var original := host.get_viewport().get_camera_2d()
	if not is_instance_valid(original):
		return null
	var shot := Camera2D.new()
	shot.enabled = false
	shot.top_level = true
	shot.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(shot)
	shot.global_position = original.get_screen_center_position()
	shot.zoom = original.zoom
	shot.ignore_rotation = original.ignore_rotation
	shot.global_rotation = original.global_rotation
	shot.enabled = true
	shot.make_current()
	shot.tree_exiting.connect(func():
		if shot.is_current() and is_instance_valid(original) and original.is_inside_tree():
			original.make_current()
	)
	return shot

static func finish_accent(subject: Node2D) -> void:
	var layer := subject.get_node_or_null("PhaseAccent")
	if layer != null:
		subject.remove_child(layer)
		layer.queue_free()

# Combat continues during short phase tells, so leave both players and the arena in view.
static func accent_move(subject: Node2D, focus: Vector2, tint: Color, zoom_factor: float = 1.10) -> void:
	finish_accent(subject)
	var layer := CanvasLayer.new()
	layer.name = "PhaseAccent"
	layer.layer = 1
	subject.add_child(layer)
	var frame := mount(layer, tint, 0.025)
	var shot := make_shot(layer)
	var tween := layer.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(frame, "modulate:a", 0.72, 0.25)
	if shot != null:
		var origin := shot.global_position
		var zoom := shot.zoom
		tween.parallel().tween_property(shot, "global_position", origin.lerp(focus, 0.22), 0.25)
		tween.parallel().tween_property(shot, "zoom", zoom * zoom_factor, 0.25)
		tween.tween_interval(0.14)
		tween.tween_property(shot, "global_position", origin, 0.48)
		tween.parallel().tween_property(shot, "zoom", zoom, 0.48)
		tween.parallel().tween_property(frame, "modulate:a", 0.0, 0.48)
	else:
		tween.tween_property(frame, "modulate:a", 0.0, 0.48)
	tween.tween_callback(layer.queue_free)
