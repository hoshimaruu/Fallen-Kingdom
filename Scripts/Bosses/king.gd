class_name King
extends Boss

# BOSS 3: THE KING
# Extremely slow, but his attacks cover huge areas and hit very hard.
#
#   Wide Slash   (basic)    A big cone-shaped slash in front of him.
#   Ground Slam  (skill)    Slams the ground: damages everyone in a circle, then
#                           debris rains down on the whole field.
#   God Descent  (ultimate) Below half health. He turns invulnerable, jumps out
#                           of sight, hovers over a player (a ring on the ground
#                           shows where) and crashes down, hitting a huge circle.
#                           It shares its cooldown with Ground Slam, so below half
#                           health he alternates the two.
#
# Animations in his SpriteFrames (names can be changed in the Inspector):
#   idle, walk, wide_slash, ground_slam, god_descent, hurt, death
# Effects, stored in the same SpriteFrames:
#   wide_slash_effect, slash_impact, slam_impact, slam_shockwave, slam_cracks,
#   slam_dust, falling_debris, debris_impact, descent_launch,
#   descent_target_indicator, descent_falling_silhouette, descent_landing,
#   descent_shockwave, descent_crater, descent_dust, enraged_aura,
#   invulnerability_aura, footstep_dust

signal ground_slammed
signal god_descent_started
signal god_descent_landed

# =========================================================
# ANIMATIONS
# =========================================================

@export_group("Animations")
@export var wide_slash_animation: StringName = &"wide_slash"
@export var ground_slam_animation: StringName = &"ground_slam"
@export var god_descent_animation: StringName = &"god_descent"
@export var wide_slash_effect_animation: StringName = &"wide_slash_effect"
@export var slash_impact_animation: StringName = &"slash_impact"
@export var slam_impact_animation: StringName = &"slam_impact"
@export var slam_shockwave_animation: StringName = &"slam_shockwave"
@export var slam_cracks_animation: StringName = &"slam_cracks"
@export var slam_dust_animation: StringName = &"slam_dust"
@export var falling_debris_animation: StringName = &"falling_debris"
@export var debris_impact_animation: StringName = &"debris_impact"
@export var descent_launch_animation: StringName = &"descent_launch"
@export var descent_indicator_animation: StringName = &"descent_target_indicator"
@export var descent_silhouette_animation: StringName = &"descent_falling_silhouette"
@export var descent_landing_animation: StringName = &"descent_landing"
@export var descent_shockwave_animation: StringName = &"descent_shockwave"
@export var descent_crater_animation: StringName = &"descent_crater"
@export var descent_dust_animation: StringName = &"descent_dust"
@export var enraged_aura_animation: StringName = &"enraged_aura"
@export var invulnerability_aura_animation: StringName = &"invulnerability_aura"
@export var footstep_dust_animation: StringName = &"footstep_dust"

# =========================================================
# GENERAL
# =========================================================

@export_group("General")
# Global rectangle the debris and his jump stay inside. Leave at size 0 to use
# the BattleRoom he is standing in.
@export var arena_bounds: Rect2 = Rect2()
# Pause after any action. Raise it to make him slower.
@export var action_cooldown: float = 1.4
# 1.0 = normal. 1.5 = every cooldown 50% longer. Use it to balance the fight.
@export var cooldown_multiplier: float = 1.0
# Footstep dust while he walks.
@export var footstep_dust_enabled: bool = true

# =========================================================
# WIDE SLASH (basic attack)
# =========================================================

@export_group("Wide Slash")
@export var wide_slash_release_frame: int = 6
@export var wide_slash_damage: int = 32
# How far the cone reaches.
@export var wide_slash_range: float = 150.0
# Full width of the cone in degrees.
@export_range(30.0, 360.0) var wide_slash_angle: float = 130.0
@export var wide_slash_cooldown: float = 2.5
# Where the slash effect appears (facing right, before scaling).
@export var wide_slash_effect_offset: Vector2 = Vector2(46.0, -14.0)
@export var wide_slash_stagger: bool = false

# =========================================================
# GROUND SLAM (skill)
# =========================================================

@export_group("Ground Slam")
@export var ground_slam_contact_frame: int = 7
@export var ground_slam_damage: int = 28
@export var ground_slam_radius: float = 150.0
# He slams when a player is closer than this.
@export var ground_slam_trigger_range: float = 230.0
@export var ground_slam_stagger: bool = true
# Size of the shockwave, cracks and dust (1.0 = their normal size).
@export var ground_slam_effect_scale: float = 1.4
# Shared by Ground Slam and God Descent.
@export var skill_cooldown: float = 13.0
@export_subgroup("Debris")
@export var debris_count: int = 14
# Seconds over which the debris keeps falling.
@export var debris_duration: float = 2.4
@export var debris_warning_time: float = 0.8
@export var debris_fall_time: float = 0.3
@export var debris_fall_height: float = 260.0
@export var debris_radius: float = 42.0
@export var debris_damage: int = 12
# Share of debris that lands on or beside a player (the rest lands anywhere).
@export_range(0.0, 1.0) var debris_aimed_share: float = 0.55
@export var debris_aim_spread: float = 110.0
@export_group("")

# =========================================================
# GOD DESCENT (ultimate)
# =========================================================

@export_group("God Descent")
# He unlocks it below this share of his health.
@export_range(0.05, 1.0) var ultimate_health_ratio: float = 0.5
@export var god_descent_launch_frame: int = 3
@export var god_descent_land_frame: int = 8
# Frame of the animation where he is gone (the empty frames 5 and 6).
@export var god_descent_airborne_frame: int = 5
# Seconds he stays in the sky. The ring follows a player until the last part.
@export var god_descent_airborne_time: float = 2.2
# The ring stops following this many seconds before he lands.
@export var god_descent_lock_time: float = 0.6
@export var god_descent_fall_height: float = 320.0
@export var god_descent_damage: int = 55
@export var god_descent_radius: float = 200.0
@export var god_descent_stagger: bool = true
@export var god_descent_effect_scale: float = 1.3
@export_group("")

var skill_cd_left: float = 0.0
var wide_slash_cd_left: float = 0.0

var invulnerable: bool = false
var vanished: bool = false
var _last_skill_was_descent: bool = true   # so the first skill is Ground Slam
var _invulnerability_sprite = null
var _enrage_sprite = null


# =========================================================
# INNER CLASS: FALLING DEBRIS
# =========================================================

class Debris extends Node2D:
	var king = null
	var warning_time: float = 0.8
	var fall_time: float = 0.3
	var fall_height: float = 260.0
	var radius: float = 42.0
	var _time: float = 0.0
	var _landed: bool = false
	var _rock: AnimatedSprite2D = null

	func _ready() -> void:
		z_index = -1
		_rock = king._make_fx_sprite(king.falling_debris_animation)

		if _rock != null:
			_rock.z_index = 61
			_rock.visible = false
			add_child(_rock)
			_rock.global_scale = king.animated_sprite.global_scale
			_rock.position = Vector2(0.0, -fall_height)

	func _process(delta: float) -> void:
		if not is_instance_valid(king):
			queue_free()
			return

		_time += delta
		queue_redraw()

		if _time < warning_time or _landed:
			return

		var k: float = clampf((_time - warning_time) / maxf(fall_time, 0.05), 0.0, 1.0)

		if _rock != null:
			_rock.visible = true
			_rock.position = Vector2(0.0, -fall_height * (1.0 - k * k))

		if k >= 1.0:
			_landed = true
			king._debris_landed(global_position)
			queue_free()

	func _draw() -> void:
		var progress: float = clampf(_time / maxf(warning_time, 0.05), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, radius * progress, Color(1.0, 0.7, 0.2, 0.10 + 0.15 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(1.0, 0.75, 0.25, 0.5 + 0.4 * pulse), 2.0)


# =========================================================
# HOOKS
# =========================================================

func _on_ready() -> void:
	super._on_ready()

	var frames: SpriteFrames = animated_sprite.sprite_frames

	for anim_name in [wide_slash_animation, ground_slam_animation, god_descent_animation,
			wide_slash_effect_animation, slash_impact_animation, slam_impact_animation,
			slam_shockwave_animation, slam_cracks_animation, slam_dust_animation,
			debris_impact_animation, descent_launch_animation, descent_landing_animation,
			descent_shockwave_animation, descent_crater_animation, descent_dust_animation,
			footstep_dust_animation]:
		if frames.has_animation(anim_name):
			frames.set_animation_loop(anim_name, false)

	for anim_name in [falling_debris_animation, descent_indicator_animation,
			descent_silhouette_animation, enraged_aura_animation, invulnerability_aura_animation]:
		if frames.has_animation(anim_name):
			frames.set_animation_loop(anim_name, true)

	animated_sprite.frame_changed.connect(_on_frame_changed)


func _on_frame_changed() -> void:
	if not footstep_dust_enabled or dead or animated_sprite.animation != walk_animation:
		return

	if animated_sprite.frame == 0 or animated_sprite.frame == 4:
		_fx(footstep_dust_animation, global_position + Vector2(-_facing_x() * 8.0, 2.0) * animated_sprite.global_scale)


func _on_interrupted() -> void:
	_end_descent_state()


func _on_death() -> void:
	super._on_death()
	_end_descent_state()

	if is_instance_valid(_enrage_sprite):
		_enrage_sprite.queue_free()


# Every cooldown goes through here, so the enrage shortens all of them.
func _cd(seconds: float) -> float:
	return seconds * cooldown_multiplier * _enrage_cd_scale()


func _on_enrage() -> void:
	wide_slash_cd_left *= enrage_cooldown_multiplier
	skill_cd_left *= enrage_cooldown_multiplier

	var aura: AnimatedSprite2D = _make_fx_sprite(enraged_aura_animation)

	if aura != null:
		aura.position = Vector2(0.0, -14.0)
		aura.z_index = -1
		add_child(aura)
		_enrage_sprite = aura


func _scaled(amount: int) -> int:
	return maxi(1, roundi(float(amount) * damage_multiplier))


# While he is in the air he takes no damage at all.
func take_damage(damage: int, do_stagger: bool = false) -> void:
	if invulnerable:
		return

	super.take_damage(damage, do_stagger)


# =========================================================
# MAIN LOOP
# =========================================================

func _physics_process(delta: float) -> void:
	_update_freeze(delta)

	attack_cd_left = maxf(attack_cd_left - delta, 0.0)
	wide_slash_cd_left = maxf(wide_slash_cd_left - delta, 0.0)
	skill_cd_left = maxf(skill_cd_left - delta, 0.0)

	velocity = Vector2.ZERO

	if dead:
		return

	if frozen or attacking or hurt:
		return

	var target: Node2D = find_nearest_target()

	if target == null:
		_play_if_not(idle_animation)
		return

	_face(target.global_position.x)

	var distance: float = global_position.distance_to(target.global_position)

	if attack_cd_left <= 0.0:
		# 1) The skill: Ground Slam, or God Descent below half health.
		if skill_cd_left <= 0.0:
			var descent_unlocked: bool = (
				health <= int(max_health * ultimate_health_ratio)
				and _has_animation(god_descent_animation)
			)

			if descent_unlocked and not _last_skill_was_descent:
				_do_god_descent(target)
				return

			if distance <= ground_slam_trigger_range and _has_animation(ground_slam_animation):
				_do_ground_slam(target)
				return

			if descent_unlocked:
				_do_god_descent(target)
				return

		# 2) Wide Slash.
		if wide_slash_cd_left <= 0.0 and distance <= wide_slash_range * 0.9:
			_do_wide_slash(target)
			return

	# 3) Walk, very slowly, towards the nearest player.
	if distance > wide_slash_range * 0.7:
		move_toward_position(target.global_position, move_speed)
		_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)
	else:
		_play_if_not(idle_animation)


# =========================================================
# WIDE SLASH
# =========================================================

func _do_wide_slash(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(wide_slash_animation)

	wide_slash_cd_left = _cd(wide_slash_cooldown)

	_log("WIDE SLASH")

	await _wait_hit_frame(wide_slash_release_frame, id, has_anim)

	if _aborted(id):
		return

	_slash_cone()

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _slash_cone() -> void:
	var facing: float = _facing_x()
	var scale_factor: Vector2 = animated_sprite.global_scale
	var offset := Vector2(wide_slash_effect_offset.x * facing, wide_slash_effect_offset.y) * scale_factor
	var fx: AnimatedSprite2D = _fx(wide_slash_effect_animation, global_position + offset)

	if fx != null and facing < 0.0:
		fx.flip_h = true

	var forward := Vector2(facing, 0.0)
	var origin: Vector2 = global_position + Vector2(0.0, -14.0 * scale_factor.y)
	var half_angle: float = deg_to_rad(wide_slash_angle * 0.5)

	for victim in _all_targets():
		var offset_to: Vector2 = victim.global_position - origin

		if offset_to.length() > wide_slash_range + target_hit_slack:
			continue

		# Right on top of him counts as in front.
		if offset_to.length() > 24.0 and absf(forward.angle_to(offset_to)) > half_angle:
			continue

		_hurt(victim, wide_slash_damage, wide_slash_stagger)
		_fx(slash_impact_animation, victim.global_position + Vector2(0.0, -12.0))


# =========================================================
# GROUND SLAM
# =========================================================

func _do_ground_slam(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(ground_slam_animation)

	skill_cd_left = _cd(skill_cooldown)
	_last_skill_was_descent = false

	_log("GROUND SLAM")

	await _wait_hit_frame(ground_slam_contact_frame, id, has_anim)

	if _aborted(id):
		return

	_slam_ground()
	ground_slammed.emit()

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _slam_ground() -> void:
	var feet: Vector2 = global_position + Vector2(_facing_x() * 30.0, 0.0) * animated_sprite.global_scale
	var big: float = ground_slam_effect_scale

	_fx(slam_impact_animation, feet)
	_fx(slam_shockwave_animation, feet, big)
	_fx(slam_cracks_animation, feet, big)
	_fx(slam_dust_animation, feet, big)

	_hit_circle(feet, ground_slam_radius, _scaled_raw(ground_slam_damage), ground_slam_stagger)

	_rain_debris()


# _hit_circle -> _hurt already applies damage_multiplier; this keeps the call readable.
func _scaled_raw(amount: int) -> int:
	return amount


func _rain_debris() -> void:
	var interval: float = debris_duration / float(maxi(debris_count, 1))

	for i in debris_count:
		if dead:
			return

		_launch_debris(_pick_debris_spot(i))
		await get_tree().create_timer(interval).timeout


func _player_targets() -> Array:
	var result: Array = []

	for candidate in _all_targets():
		if candidate.is_in_group("players"):
			result.append(candidate)

	return result


# The first pieces go on the players, the rest across the whole field.
func _pick_debris_spot(index: int) -> Vector2:
	var players: Array = _player_targets()
	var spot: Vector2 = global_position

	if not players.is_empty() and (index < players.size() or randf() < debris_aimed_share):
		var chosen: Node2D = players[index % players.size()] if index < players.size() else players.pick_random()
		spot = chosen.global_position

		if index >= players.size():
			spot += Vector2.from_angle(randf() * TAU) * randf_range(0.0, debris_aim_spread)
	else:
		var bounds: Rect2 = _allowed_bounds()

		if bounds.size != Vector2.ZERO:
			spot = Vector2(
				randf_range(bounds.position.x, bounds.end.x),
				randf_range(bounds.position.y, bounds.end.y)
			)
		else:
			spot = global_position + Vector2.from_angle(randf() * TAU) * randf_range(80.0, 380.0)

	return _clamp_to_arena(spot, 30.0)


func _launch_debris(world_pos: Vector2) -> void:
	var piece := Debris.new()
	piece.king = self
	piece.warning_time = debris_warning_time
	piece.fall_time = debris_fall_time
	piece.fall_height = debris_fall_height
	piece.radius = debris_radius

	get_parent().add_child(piece)
	piece.global_position = world_pos


# Called by a piece of debris when it lands.
func _debris_landed(world_pos: Vector2) -> void:
	_fx(debris_impact_animation, world_pos)
	_hit_circle(world_pos, debris_radius, debris_damage)


# =========================================================
# GOD DESCENT
# =========================================================

func _do_god_descent(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(god_descent_animation)

	skill_cd_left = _cd(skill_cooldown)
	_last_skill_was_descent = true

	_log("GOD DESCENT")
	god_descent_started.emit()

	# 1) Crouch and launch.
	await _wait_hit_frame(god_descent_launch_frame, id, has_anim)

	if _aborted(id):
		_end_descent_state()
		return

	invulnerable = true
	_show_invulnerability(true)
	_fx(descent_launch_animation, global_position + Vector2(0.0, -10.0) * animated_sprite.global_scale)

	# 2) Out of sight: hold on the empty frame.
	await _wait_hit_frame(god_descent_airborne_frame, id, has_anim)

	if _aborted(id):
		_end_descent_state()
		return

	animated_sprite.pause()
	_set_vanished(true)
	_show_invulnerability(false)

	var landing: Vector2 = _clamp_to_arena(target.global_position if _is_valid_target(target) else global_position, 30.0)
	var indicator: AnimatedSprite2D = _make_fx_sprite(descent_indicator_animation)

	if indicator != null:
		indicator.z_index = -1
		get_parent().add_child(indicator)
		indicator.global_scale = animated_sprite.global_scale * god_descent_effect_scale
		indicator.global_position = landing

	var silhouette = null
	var elapsed: float = 0.0
	var fall_time: float = minf(god_descent_lock_time, god_descent_airborne_time)

	while elapsed < god_descent_airborne_time:
		await get_tree().process_frame
		elapsed += get_process_delta_time()

		if dead:
			break

		# The ring follows a player, then locks in place for the last moments.
		if elapsed < god_descent_airborne_time - god_descent_lock_time:
			var follow: Node2D = target if _is_valid_target(target) else find_nearest_target()

			if follow != null:
				landing = _clamp_to_arena(follow.global_position, 30.0)

		if is_instance_valid(indicator):
			indicator.global_position = landing

		# The shadow of him falling, for the last part of the hover.
		if elapsed >= god_descent_airborne_time - fall_time:
			if silhouette == null:
				silhouette = _make_fx_sprite(descent_silhouette_animation)

				if silhouette != null:
					silhouette.z_index = 61
					get_parent().add_child(silhouette)
					silhouette.global_scale = animated_sprite.global_scale

			if is_instance_valid(silhouette):
				var k: float = clampf((elapsed - (god_descent_airborne_time - fall_time)) / maxf(fall_time, 0.05), 0.0, 1.0)
				silhouette.global_position = landing + Vector2(0.0, -god_descent_fall_height * (1.0 - k * k))

	if is_instance_valid(indicator):
		indicator.queue_free()

	if is_instance_valid(silhouette):
		silhouette.queue_free()

	if dead:
		_end_descent_state()
		return

	# 3) Land, and play the rest of the animation.
	global_position = landing
	_set_vanished(false)

	if _is_valid_target(target):
		_face(target.global_position.x)

	animated_sprite.frame = mini(god_descent_airborne_frame + 2, animated_sprite.sprite_frames.get_frame_count(god_descent_animation) - 1)
	animated_sprite.play()

	await _wait_hit_frame(god_descent_land_frame, id, has_anim)

	_land_hit()
	_end_descent_state()

	if _aborted(id):
		return

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _land_hit() -> void:
	var feet: Vector2 = global_position
	var big: float = god_descent_effect_scale

	_fx(descent_landing_animation, feet + Vector2(0.0, -8.0) * animated_sprite.global_scale, big)
	_fx(descent_shockwave_animation, feet, big)
	_fx(descent_crater_animation, feet, big)
	_fx(descent_dust_animation, feet, big)

	_hit_circle(feet, god_descent_radius, god_descent_damage, god_descent_stagger)

	god_descent_landed.emit()


# Back to normal: visible, hittable, no aura.
func _end_descent_state() -> void:
	invulnerable = false
	_show_invulnerability(false)

	if vanished:
		_set_vanished(false)


# While he is in the sky he cannot be hit, targeted or bumped.
func _set_vanished(value: bool) -> void:
	vanished = value
	collision_shape.set_deferred("disabled", value)

	if value:
		remove_from_group("enemies")
	elif not dead:
		add_to_group("enemies")


func _show_invulnerability(on: bool) -> void:
	if on:
		if is_instance_valid(_invulnerability_sprite):
			return

		var aura: AnimatedSprite2D = _make_fx_sprite(invulnerability_aura_animation)

		if aura != null:
			aura.position = Vector2(0.0, -14.0)
			aura.z_index = 1
			add_child(aura)
			_invulnerability_sprite = aura
	else:
		if is_instance_valid(_invulnerability_sprite):
			_invulnerability_sprite.queue_free()

		_invulnerability_sprite = null


# =========================================================
# HELPERS
# =========================================================

# arena_bounds if you set it, otherwise the BattleRoom he is standing in.
func _allowed_bounds() -> Rect2:
	if arena_bounds.size != Vector2.ZERO:
		return arena_bounds

	for room in get_tree().get_nodes_in_group("battle_rooms"):
		if room.has_method("get_global_rect"):
			var rect: Rect2 = room.get_global_rect()

			if rect.has_point(global_position):
				return rect

	return Rect2()


func _clamp_to_arena(point: Vector2, margin: float = 24.0) -> Vector2:
	var bounds: Rect2 = _allowed_bounds()

	if bounds.size == Vector2.ZERO:
		return point

	var inner: Rect2 = bounds.grow(-margin)

	return Vector2(
		clampf(point.x, inner.position.x, inner.end.x),
		clampf(point.y, inner.position.y, inner.end.y)
	)


# A new AnimatedSprite2D playing one of his effect animations.
func _make_fx_sprite(anim_name: StringName) -> AnimatedSprite2D:
	if not _has_animation(anim_name):
		return null

	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = animated_sprite.sprite_frames
	sprite.animation = anim_name
	sprite.play(anim_name)

	return sprite


# One-shot effect at a world position, optionally bigger than normal.
func _fx(anim_name: StringName, world_pos: Vector2, size_factor: float = 1.0) -> AnimatedSprite2D:
	var fx: AnimatedSprite2D = _spawn_effect(anim_name, world_pos)

	if fx != null and size_factor != 1.0:
		fx.global_scale *= size_factor

	return fx
