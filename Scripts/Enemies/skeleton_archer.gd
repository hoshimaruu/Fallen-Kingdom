class_name SkeletonArcher
extends Enemy

# A ranged enemy. It keeps its distance from the players, backs away when they
# get close, and shoots arrows. Every Nth shot is a fan of arrows (a volley).
#
# It extends Enemy, so health, freeze, stagger, hit flash, death and the
# targeting all work like every other enemy. Only the behaviour is new.
#
# Scene needs: AnimatedSprite2D, CollisionShape2D (like every enemy), and
# "Arrow Scene" assigned (the arrow.tscn).
#
# Tip for the Enemy settings in the Inspector:
#   Attack Range    keep it small (about 40). It is only used for wall avoidance.
#   Attack1 Hit Frame   is the frame where the arrow leaves the bow (6).
#   Heavy Attack Every  0 (the volley below replaces it).

@export_group("Arrow")
@export var arrow_scene: PackedScene
## Arrow speed in pixels per second.
@export var arrow_speed: float = 300.0
# Seconds before an arrow that hit nothing disappears.
@export var arrow_lifetime: float = 2.5
# Size of the arrow on screen.
@export var arrow_scale: float = 2.0
# Where the arrow leaves the bow, in sprite pixels from his centre (facing right).
@export var muzzle_offset: Vector2 = Vector2(18.0, -2.0)
# Random aim error in degrees (0 = always dead on).
@export_range(0.0, 20.0) var inaccuracy_degrees: float = 2.0
# 0 = aims where the player IS. 1 = aims where the player WILL be if they keep
# running the same way. Low values are easier to dodge.
@export_range(0.0, 1.0) var lead_strength: float = 0.35

@export_group("Volley")
# Every Nth shot is a volley. 0 = never.
@export var volley_every: int = 3
## Number of arrows in a single fan-shaped volley.
@export_range(2, 7) var volley_arrows: int = 3
# Angle between the first and the last arrow of a volley.
@export_range(5.0, 120.0) var volley_spread_degrees: float = 36.0

@export_group("Spacing")
# He shoots when a player is closer than this.
@export var shoot_range: float = 360.0
# He backs away when a player is closer than this.
@export var retreat_distance: float = 140.0
## Retreat speed scale relative to the base size or rate.
@export_range(0.2, 1.5) var retreat_speed_scale: float = 0.9
# Walks sideways between shots so he is harder to hit.
@export var strafe: bool = true
## Strafe speed scale relative to the base size or rate.
@export_range(0.1, 1.0) var strafe_speed_scale: float = 0.45
# Does not shoot if a wall is in the way: he moves to get a clear shot instead.
@export var need_line_of_sight: bool = true
# Cornered against a wall for this long: he stops backing away and shoots.
@export var cornered_time: float = 0.35

@export_group("Spawn")
# Plays the "summon" animation when he appears (and cannot act during it).
@export var spawn_in: bool = true

var _spawning: bool = false
var _strafe_dir: float = 1.0
var _strafe_left: float = 0.0
var _cornered_for: float = 0.0


func _on_ready() -> void:
	_strafe_dir = 1.0 if randf() < 0.5 else -1.0
	_strafe_left = randf_range(1.0, 2.0)

	if spawn_in and _has_animation(&"summon"):
		_spawning = true
		animated_sprite.sprite_frames.set_animation_loop(&"summon", false)
		animated_sprite.play(&"summon")
		await animated_sprite.animation_finished

		if dead:
			return

		_spawning = false
		_play_if_not(idle_animation)


# =========================================================
# BEHAVIOUR
# =========================================================

func _physics_process(delta: float) -> void:
	_update_freeze(delta)

	velocity = Vector2.ZERO

	if dead or frozen or attacking or hurt or _spawning:
		return

	var target: Node2D = find_nearest_target()

	if target == null:
		_play_if_not(idle_animation)
		return

	_face(target.global_position.x)

	var distance: float = global_position.distance_to(target.global_position)

	# 1) Too close: back away (and shoot if there is nowhere left to go).
	if distance < retreat_distance:
		if can_attack and _cornered_for >= cornered_time and _can_shoot_at(target):
			_cornered_for = 0.0
			start_attack(target)
			return

		_retreat_from(target, delta)
		return

	_cornered_for = 0.0

	# 2) In range with a clear shot: shoot, or strafe while the bow reloads.
	if distance <= shoot_range and _can_shoot_at(target):
		if can_attack:
			start_attack(target)
		else:
			_strafe_around(target, delta)

		return

	# 3) Too far, or a wall is in the way: move closer.
	move_toward_position(target.global_position, move_speed)
	_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)


func _retreat_from(target: Node2D, delta: float) -> void:
	var away: Vector2 = target.global_position.direction_to(global_position)
	var before: Vector2 = global_position

	move_toward_position(global_position + away * 220.0, move_speed * retreat_speed_scale)
	_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)

	# Barely moved while backing away: he is against a wall.
	if global_position.distance_to(before) < move_speed * retreat_speed_scale * delta * 0.3:
		_cornered_for += delta
	else:
		_cornered_for = 0.0


func _strafe_around(target: Node2D, delta: float) -> void:
	if not strafe:
		_play_if_not(idle_animation)
		return

	_strafe_left -= delta

	if _strafe_left <= 0.0:
		_strafe_left = randf_range(1.0, 2.2)
		_strafe_dir = -_strafe_dir

	var to_target: Vector2 = global_position.direction_to(target.global_position)
	var sideways: Vector2 = to_target.rotated(PI * 0.5 * _strafe_dir)
	var before: Vector2 = global_position

	move_toward_position(global_position + sideways * 160.0, move_speed * strafe_speed_scale)
	_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)

	# Blocked: go the other way next.
	if global_position.distance_to(before) < 0.2:
		_strafe_dir = -_strafe_dir
		_strafe_left = randf_range(1.0, 2.2)


# =========================================================
# SHOOTING
# =========================================================

func _can_shoot_at(target: Node2D) -> bool:
	if not need_line_of_sight:
		return true

	# Walls only (physics layer 5). Players are not on that layer.
	var query := PhysicsRayQueryParameters2D.create(_muzzle_position(), target.global_position, 16)
	query.exclude = [get_rid()]

	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _muzzle_position() -> Vector2:
	var facing: float = -1.0 if animated_sprite.flip_h == sprite_faces_right else 1.0
	return global_position + Vector2(muzzle_offset.x * facing, muzzle_offset.y) * global_scale


# Runs on the bow's release frame. Fires the arrow(s).
func _on_attack_hit(_damage: int) -> void:
	damage_dealt = true

	if arrow_scene == null:
		push_warning("[%s] arrow_scene is empty: assign arrow.tscn on the archer." % name)
		return

	if not _is_valid_target(attack_target):
		return

	var origin: Vector2 = _muzzle_position()
	var aim_point: Vector2 = attack_target.global_position

	# Aims a little ahead of a player who is running.
	if lead_strength > 0.0 and attack_target is CharacterBody2D:
		var travel_time: float = origin.distance_to(aim_point) / maxf(arrow_speed, 1.0)
		aim_point += (attack_target as CharacterBody2D).velocity * travel_time * lead_strength

	var base_direction: Vector2 = origin.direction_to(aim_point)

	if base_direction == Vector2.ZERO:
		base_direction = Vector2.RIGHT if animated_sprite.flip_h != sprite_faces_right else Vector2.LEFT

	var volley: bool = volley_every > 0 and attack_count % volley_every == 0
	var count: int = volley_arrows if volley else 1
	Sfx.play(Sfx.HEAVY_BOW if volley else Sfx.ARROW, 0.9, -15.0)

	_log("SHOOT | %s" % ("VOLLEY x%d" % count if volley else "ARROW"))

	for i in count:
		var angle: float = 0.0

		if count > 1:
			angle = lerpf(-volley_spread_degrees * 0.5, volley_spread_degrees * 0.5, float(i) / float(count - 1))

		angle += randf_range(-inaccuracy_degrees, inaccuracy_degrees)
		_fire_arrow(origin, base_direction.rotated(deg_to_rad(angle)))


func _fire_arrow(origin: Vector2, direction: Vector2) -> void:
	var arrow: Node = arrow_scene.instantiate()

	get_parent().add_child(arrow)
	arrow.global_position = origin
	arrow.scale = Vector2(arrow_scale, arrow_scale)

	if arrow.has_method("launch"):
		arrow.call("launch", direction, arrow_speed, attack_damage, self, target_groups, arrow_lifetime)
