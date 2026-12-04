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
# Used when Fit Zone To Screen is off.
@export var zoom: float = 1.0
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
	var middle = _players_middle()
	var target_pos: Vector2 = global_position if mode == Mode.FIXED else _follow_target(middle, cam, target_zoom.x)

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

func _target_zoom(cam: Camera2D) -> float:
	if fit_zone_to_screen:
		var screen: Vector2 = _screen_size()
		return maxf(minf(screen.x / zone_size.x, screen.y / zone_size.y), 0.01)

	return maxf(zoom, 0.01)


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


# Follow the players, but keep the view inside the zone.
func _follow_target(middle: Vector2, cam: Camera2D, zoom_value: float = -1.0) -> Vector2:
	var z: float = zoom_value if zoom_value > 0.0 else cam.zoom.x
	var half_view: Vector2 = _screen_size() / z * 0.5
	var half_zone: Vector2 = zone_size * 0.5
	var local: Vector2 = to_local(middle)
	var result := Vector2.ZERO

	for axis in 2:
		var room: float = half_zone[axis] - half_view[axis]

		if room <= 0.0:
			result[axis] = 0.0   # the zone is smaller than the screen: stay centred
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
