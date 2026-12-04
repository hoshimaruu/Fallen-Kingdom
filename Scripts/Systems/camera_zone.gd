@tool
class_name CameraZone
extends Node2D

# DRAG-AND-DROP CAMERA ZONE. Size it over a room or area. When the players walk
# into it, the camera glides to it. Put one on each room or area.
#
# How to use
#   1. Add a Camera2D to your map (just one, anywhere). Leave it enabled.
#   2. Add a Node2D, attach this script, move it to the CENTRE of the area.
#   3. Set Zone Size so the outline covers the area.
#   4. Pick a Mode:
#        Fixed  = the camera sits still at the zone's centre (classic room camera)
#        Follow = the camera follows the players but never leaves the zone
#   5. Repeat for every area. Zones may touch; the camera switches when the
#      players' middle point crosses into the next zone.

enum Mode { FIXED, FOLLOW }

@export var zone_size: Vector2 = Vector2(640.0, 360.0):
	set(value):
		zone_size = value
		queue_redraw()
@export var mode: Mode = Mode.FIXED

@export_group("Camera")
# Empty = the Camera2D that is active in the scene.
@export var camera: Camera2D
# true = zoom so the whole zone fits the screen (Fixed mode).
@export var fit_zone_to_screen: bool = false
# Manual zoom, or the maximum zoom for HUD-safe fixed arena framing.
@export_range(0.05, 3.0, 0.001, "or_greater") var zoom: float = 1.0
# Per-zone camera offset in world units; positive Y moves the camera down.
@export var camera_position_offset: Vector2 = Vector2.ZERO
@export_group("HUD-safe framing")
@export var hud_safe_framing: bool = false
# Actual combat room size, independent of the zone's trigger size.
@export var framing_room_size: Vector2 = Vector2.ZERO
@export var entity_padding: Vector2 = Vector2(24.0, 24.0)
# Reference screen margins (left, top, right, bottom) at 1152 x 648.
@export var safe_margins: Vector4 = Vector4(36.0, 84.0, 36.0, 116.0)
@export_group("Camera transition")
# Seconds the camera takes to glide into this zone. 0 = instant cut.
@export var transition_time: float = 0.6
@export var transition: Tween.TransitionType = Tween.TRANS_SINE
# Follow mode: how quickly the camera catches up (higher = snappier).
@export var follow_speed: float = 8.0
# The first zone the players start in cuts instantly instead of gliding.
@export var snap_on_first_zone: bool = true
# If two zones overlap, the higher one wins.
@export var priority: int = 0

@export_group("Look")
@export var outline_color: Color = Color(1.0, 0.8, 0.2, 0.7)
@export var show_outline_in_game: bool = false

static var _active: CameraZone = null
static var _has_any_zone: bool = false

var _tween: Tween = null
var _gliding: bool = false
var _last_screen_size: Vector2 = Vector2.ZERO


# =========================================================
# EDITOR OUTLINE
# =========================================================

func _draw() -> void:
	if not Engine.is_editor_hint() and not show_outline_in_game:
		return

	var rect := Rect2(-zone_size * 0.5, zone_size)
	draw_rect(rect, Color(outline_color.r, outline_color.g, outline_color.b, 0.06), true)
	draw_rect(rect, outline_color, false, 2.0)

	if Engine.is_editor_hint():
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(6.0, 16.0), "Camera: " + name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, outline_color)


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	add_to_group("camera_zones")
	_active = null
	_has_any_zone = false


# =========================================================
# ZONE UPDATE
# =========================================================

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var middle = _players_middle()

	if middle == null:
		return

	var inside: bool = _contains(middle)

	if inside and _is_best_zone(middle) and _active != self:
		_activate()

	# Recalculate a fixed frame when the logical viewport changes.
	if _active == self and _last_screen_size != _screen_size():
		_activate()

	if _active == self and mode == Mode.FOLLOW and not _gliding:
		var cam: Camera2D = _get_camera()

		if cam != null:
			var weight: float = 1.0 - exp(-follow_speed * delta)
			cam.global_position = cam.global_position.lerp(_follow_target(middle, cam), weight)


# =========================================================
# ZONE SELECTION
# =========================================================

func _contains(point: Vector2) -> bool:
	return Rect2(-zone_size * 0.5, zone_size).has_point(to_local(point))


# Among all zones that contain the middle point, the highest priority wins.
func _is_best_zone(middle: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group("camera_zones"):
		if node == self or not node is CameraZone:
			continue

		if node._contains(middle) and (node.priority > priority or (node.priority == priority and node == _active)):
			return false

	return true


# =========================================================
# CAMERA TRANSITION
# =========================================================

func _activate() -> void:
	var cam: Camera2D = _get_camera()

	if cam == null:
		push_warning("[CAMERA] %s: no Camera2D found." % name)
		return

	if is_instance_valid(_active) and _active != self:
		if _active._tween != null and _active._tween.is_valid():
			_active._tween.kill()
		_active._gliding = false

	var first: bool = not _has_any_zone
	_has_any_zone = true
	_active = self

	var target_zoom: Vector2 = Vector2.ONE * _target_zoom(cam)
	_last_screen_size = _screen_size()
	var middle = _players_middle()
	var target_pos: Vector2 = _fixed_target(target_zoom.x) if mode == Mode.FIXED else _follow_target(middle, cam, target_zoom.x)

	if _tween != null and _tween.is_valid():
		_tween.kill()

	print("[CAMERA] %s active" % name)

	if (first and snap_on_first_zone) or transition_time <= 0.0:
		cam.global_position = target_pos
		cam.zoom = target_zoom
		_gliding = false
		return

	_gliding = true
	_tween = create_tween().set_parallel(true).set_trans(transition).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(cam, "global_position", target_pos, transition_time)
	_tween.tween_property(cam, "zoom", target_zoom, transition_time)
	_tween.chain().tween_callback(func(): _gliding = false)


# =========================================================
# CAMERA ZOOM AND FOLLOW
# =========================================================

func _target_zoom(_cam: Camera2D) -> float:
	if fit_zone_to_screen:
		var screen: Vector2 = _screen_size()
		if hud_safe_framing:
			var usable: Vector2 = _safe_rect().size
			var room: Vector2 = _framing_size()
			# Zoom is an Inspector-controlled ceiling, not an ignored setting.
			return maxf(0.01, minf(zoom, minf(usable.x / room.x, usable.y / room.y)))
		return maxf(minf(screen.x / zone_size.x, screen.y / zone_size.y), 0.01)
	return maxf(zoom, 0.01)


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _safe_rect() -> Rect2:
	var screen: Vector2 = _screen_size()
	var ratio: float = minf(screen.x / 1152.0, screen.y / 648.0)
	var start: Vector2 = Vector2(safe_margins.x, safe_margins.y) * ratio
	var end: Vector2 = screen - Vector2(safe_margins.z, safe_margins.w) * ratio
	return Rect2(start, Vector2(maxf(1.0, end.x - start.x), maxf(1.0, end.y - start.y)))


func _framing_size() -> Vector2:
	var room: Vector2 = framing_room_size if framing_room_size.x > 0.0 and framing_room_size.y > 0.0 else zone_size
	return room + entity_padding * 2.0


func _safe_center_offset(z: float) -> Vector2:
	if not hud_safe_framing:
		return Vector2.ZERO
	return (_screen_size() * 0.5 - _safe_rect().get_center()) / z


func _fixed_target(z: float) -> Vector2:
	var offset: Vector2 = camera_position_offset
	if hud_safe_framing and fit_zone_to_screen:
		# Keep the entire padded arena inside the HUD-safe rectangle, even
		# when the designer nudges the camera in the Inspector.
		var slack: Vector2 = (_safe_rect().size / z - _framing_size()) * 0.5
		slack = Vector2(maxf(0.0, slack.x), maxf(0.0, slack.y))
		offset = offset.clamp(-slack, slack)
	return global_position + _safe_center_offset(z) + offset


# Follow the players, but keep the view inside the existing travel zone.
func _follow_target(middle: Vector2, cam: Camera2D, zoom_value: float = -1.0) -> Vector2:
	var z: float = zoom_value if zoom_value > 0.0 else cam.zoom.x
	var half_view: Vector2 = _screen_size() / z * 0.5
	var half_zone: Vector2 = zone_size * 0.5
	var local: Vector2 = to_local(middle + _safe_center_offset(z) + camera_position_offset)
	var result := Vector2.ZERO

	for axis in 2:
		var room: float = half_zone[axis] - half_view[axis]
		if room <= 0.0:
			result[axis] = 0.0
		else:
			result[axis] = clampf(local[axis], -room, room)

	return to_global(result)


# =========================================================
# CAMERA AND PLAYER LOOKUP
# =========================================================

func _get_camera() -> Camera2D:
	if camera != null and is_instance_valid(camera):
		return camera

	return get_viewport().get_camera_2d()


# The middle point of all living players (null if none).
func _players_middle():
	var total := Vector2.ZERO
	var count: int = 0

	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player) or not player is Node2D:
			continue

		var id_value = player.get("player_id")

		if id_value == null or int(id_value) < 1 or player.get("dead") == true:
			continue

		total += player.global_position
		count += 1

	if count == 0:
		return null

	return total / float(count)
