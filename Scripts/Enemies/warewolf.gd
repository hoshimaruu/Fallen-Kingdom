extends Enemy

# Werewolf. Attack 1 is the normal claw swing (the Enemy script does it).
# Attack 2 is a DASH:
#
#   1. Wind-up (frames 0-3): a red line on the floor shows where he is going.
#      The line follows the player until the "lock" frame, then it freezes.
#      That is the moment to move.
#   2. Dash (frames 4-6): he streaks along the line, in step with the animation.
#      Walls and players stop him.
#   3. Slash (hit frame): everything around him is hit.
#
# He uses it from a distance as a gap-closer (every few seconds), and also when
# it is his turn for the heavy attack (Heavy Attack Every, from Enemy).
#
# Set these on the werewolf in the Inspector:
#   Attack2 Hit Frame   7    (the frame of the slash)
#   Attack2 Damage      the damage of the dash slash
#   Heavy Attack Every  3 (or 0 to only use the dash as a gap-closer)

@export_group("Dash")
# Frame of the attack2 animation where he starts to move.
@export var dash_start_frame: int = 4
# Last frame where the red line still follows the player. After it, it is locked.
@export var dash_lock_frame: int = 2
# The farthest he will travel in one dash (world pixels).
@export var dash_max_distance: float = 340.0
# He only dashes from a distance when a player is at least this far...
@export var dash_min_distance: float = 130.0
# ...and no farther than this.
@export var dash_trigger_range: float = 320.0
# Seconds between gap-closing dashes.
@export var dash_cooldown: float = 4.5
# Use the dash from a distance at all. Off: only as the Nth heavy attack.
@export var dash_from_distance: bool = true
# He needs a clear path (no wall in between) to start a dash from a distance.
@export var dash_needs_clear_path: bool = true

@export_group("Dash Slash")
# Radius of the slash at the end of the dash, in front of him (world pixels).
@export var slash_radius: float = 90.0
# How far in front of his body the slash is centred.
@export var slash_forward: float = 30.0
# Stagger a player who is hit (interrupts what they are doing).
@export var slash_staggers: bool = true

@export_group("Telegraph")
@export var telegraph_color: Color = Color(1.0, 0.25, 0.2, 1.0)
## Telegraph width in pixels.
@export var telegraph_width: float = 34.0
@export var afterimage_color: Color = Color(1.0, 0.5, 0.4, 0.5)

var _dash_cd_left: float = 1.5


func _on_ready() -> void:
	if not _has_animation(attack2_animation):
		push_warning("[%s] has no '%s' animation: the dash will not work." % [name, attack2_animation])


# =========================================================
# BEHAVIOUR
# =========================================================

func _physics_process(delta: float) -> void:
	_update_freeze(delta)

	_dash_cd_left = maxf(_dash_cd_left - delta, 0.0)

	velocity = Vector2.ZERO

	if dead or frozen or attacking or hurt:
		return

	var target: Node2D = find_nearest_target()

	if target == null:
		_play_if_not(idle_animation)
		return

	_face(target.global_position.x)

	var distance: float = global_position.distance_to(target.global_position)

	# A dash from a distance, to close the gap.
	if (
		dash_from_distance
		and can_attack
		and _dash_cd_left <= 0.0
		and distance >= dash_min_distance
		and distance <= dash_trigger_range
		and (not dash_needs_clear_path or not _wall_between(target))
	):
		_start_dash_attack(target)
		return

	if distance > attack_range:
		move_toward_position(target.global_position, move_speed)
		_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)
	else:
		_play_if_not(idle_animation)

		if can_attack:
			start_attack(target)


# Every Nth attack is the heavy one: here that is the dash.
func start_attack(target: Node2D) -> void:
	var heavy_turn: bool = (
		heavy_attack_every > 0
		and (attack_count + 1) % heavy_attack_every == 0
		and _has_animation(attack2_animation)
	)

	if heavy_turn and can_attack and not attacking and not dead and not frozen:
		attack_count += 1
		_start_dash_attack(target)
		return

	super.start_attack(target)


# =========================================================
# THE DASH
# =========================================================

func _slash_frame() -> int:
	# The slash must come after the dash starts.
	return maxi(attack2_hit_frame, dash_start_frame + 2)


func _start_dash_attack(target: Node2D) -> void:
	if dead or frozen or attacking or not can_attack:
		return

	if not is_instance_valid(target) or not _has_animation(attack2_animation):
		return

	attack_id += 1
	var my_id: int = attack_id

	attack_target = target
	attacking = true
	can_attack = false
	damage_dealt = false
	velocity = Vector2.ZERO
	_dash_cd_left = dash_cooldown

	_face(target.global_position.x)
	_restart_animation(attack2_animation)

	_log("ATTACK2 DASH | TARGET: %s | DAMAGE: %d" % [target.name, attack2_damage])

	var line := _DashLine.new()
	line.color = telegraph_color
	line.width = telegraph_width
	get_parent().add_child(line)

	var aim: Vector2 = target.global_position
	var end: Vector2 = _dash_end(aim)

	# 1) Wind-up: the line follows the player until the lock frame.
	while animated_sprite.frame < dash_start_frame:
		await get_tree().process_frame

		if dead or my_id != attack_id:
			if is_instance_valid(line):
				line.queue_free()

			return

		var locked: bool = animated_sprite.frame > dash_lock_frame

		if not locked and _is_valid_target(target):
			aim = target.global_position
			_face(aim.x)

		end = _dash_end(aim)
		line.setup(global_position, end, locked)

	# 2) The dash, in step with the animation: from the dash frame to the slash.
	var start: Vector2 = global_position
	Sfx.play(Sfx.DASH, 0.68)
	var slash_frame: int = _slash_frame()
	var span: float = float(slash_frame - dash_start_frame)

	if is_instance_valid(line):
		line.fade_out()

	while animated_sprite.frame < slash_frame:
		await get_tree().physics_frame

		if dead or my_id != attack_id:
			return

		var progress: float = (float(animated_sprite.frame - dash_start_frame) + animated_sprite.frame_progress) / span
		progress = clampf(progress, 0.0, 1.0)

		var eased: float = 1.0 - (1.0 - progress) * (1.0 - progress)
		var wanted: Vector2 = start.lerp(end, eased)
		var collision: KinematicCollision2D = move_and_collide(wanted - global_position)

		_afterimage()

		# A wall or a player is in the way: stay where he stopped.
		if collision != null:
			end = global_position

	# 3) The slash.
	if dead or my_id != attack_id:
		return

	Sfx.play(Sfx.CLAW)
	_dash_slash(attack2_damage)

	await animated_sprite.animation_finished

	if dead or my_id != attack_id:
		return

	attacking = false
	damage_dealt = false
	attack_target = null

	_play_if_not(idle_animation)

	await get_tree().create_timer(attack_cooldown).timeout

	if dead or my_id != attack_id:
		return

	can_attack = true


# Where the dash ends: toward the aim point, not farther than the maximum.
func _dash_end(aim: Vector2) -> Vector2:
	var direction: Vector2 = global_position.direction_to(aim)

	if direction == Vector2.ZERO:
		direction = Vector2.LEFT if animated_sprite.flip_h == sprite_faces_right else Vector2.RIGHT

	var travel: float = minf(global_position.distance_to(aim), dash_max_distance)
	return global_position + direction * travel


func _dash_slash(damage: int) -> void:
	damage_dealt = true

	var facing: float = -1.0 if animated_sprite.flip_h == sprite_faces_right else 1.0
	var center: Vector2 = global_position + Vector2(facing * slash_forward, 0.0)
	var hit_any: bool = false

	for group_name in target_groups:
		for candidate in get_tree().get_nodes_in_group(group_name):
			if not _is_valid_target(candidate):
				continue

			if center.distance_to(candidate.global_position) > slash_radius:
				continue

			hit_any = true
			_log("HIT: %s | DAMAGE: %d" % [candidate.name, damage])

			if group_name == &"players":
				candidate.call("take_damage", damage, slash_staggers)
			else:
				candidate.call("take_damage", damage)

	if not hit_any:
		_log("DASH SLASH MISSED")


func _wall_between(target: Node2D) -> bool:
	# Walls only (physics layer 5): players are not on that layer.
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 16)
	query.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# A fading copy of the current frame, left behind while he dashes.
func _afterimage() -> void:
	if not _has_animation(animated_sprite.animation):
		return

	var texture: Texture2D = animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame)

	if texture == null:
		return

	var ghost := Sprite2D.new()
	ghost.texture = texture
	ghost.centered = animated_sprite.centered
	ghost.offset = animated_sprite.offset
	ghost.flip_h = animated_sprite.flip_h
	ghost.modulate = afterimage_color
	ghost.z_index = -1

	get_parent().add_child(ghost)
	ghost.global_position = animated_sprite.global_position
	ghost.global_scale = animated_sprite.global_scale

	var fade: Tween = ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, 0.3)
	fade.tween_callback(ghost.queue_free)


# The red line on the floor that shows where the dash will go.
class _DashLine extends Node2D:
	var color: Color = Color(1.0, 0.25, 0.2)
	var width: float = 34.0
	var _from: Vector2 = Vector2.ZERO
	var _to: Vector2 = Vector2.ZERO
	var _locked: bool = false
	var _time: float = 0.0
	var _fading: bool = false

	func _ready() -> void:
		z_index = -1

	func setup(from: Vector2, to: Vector2, locked: bool) -> void:
		_from = from
		_to = to
		_locked = locked
		queue_redraw()

	func fade_out() -> void:
		_fading = true
		var tween: Tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.2)
		tween.tween_callback(queue_free)

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var along: Vector2 = _to - _from

		if along.length() < 2.0:
			return

		var direction: Vector2 = along.normalized()
		var side: Vector2 = Vector2(-direction.y, direction.x) * width * 0.5
		var a: Vector2 = to_local(_from)
		var b: Vector2 = to_local(_to)

		# Before the lock the line is faint and flickers; after it, solid.
		var alpha: float = 0.55 if _locked else 0.18 + 0.1 * sin(_time * 24.0)
		draw_colored_polygon(PackedVector2Array([a + side, b + side, b - side, a - side]), Color(color.r, color.g, color.b, alpha))

		var edge: Color = Color(1.0, 1.0, 1.0, 0.9) if _locked else Color(color.r, color.g, color.b, 0.6)
		draw_polyline(PackedVector2Array([a + side, b + side, b - side, a - side, a + side]), edge, 1.5)
