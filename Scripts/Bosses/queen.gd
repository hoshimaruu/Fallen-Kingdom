class_name Queen
extends Boss

# BOSS 4: THE QUEEN
# She never walks. She stands, casts, and teleports away from danger.
#
#   Fireball       (basic)     A fireball that damages and BURNS.
#   How Cold...    (skill)     Freezes every player in place for a moment, then
#                              slows them, and summons two bats whose bites slow.
#   Meteor Shower  (ultimate)  Below half health. Meteors fall where the players
#                              stand (and around them) and leave burning ground.
#                              It shares its cooldown with How Cold..., so once
#                              she is below half health she alternates the two.
#   Teleport                   Jumps away when a player gets too close, and now
#                              and then on her own to reposition.
#
# Animations in the Queen's SpriteFrames (names can be changed in the Inspector):
#   idle, teleport, fireball, how_cold, meteor_shower, hurt, death
# Effects, also stored in the same SpriteFrames:
#   fireball_projectile, fireball_impact, frost_wave, frost_impact,
#   meteor_projectile, meteor_impact, burning_ground, teleport_particles

signal meteor_shower_started
signal bats_summoned(count: int)

# =========================================================
# ANIMATIONS
# =========================================================

@export_group("Animations")
@export var teleport_animation: StringName = &"teleport"
@export var fireball_animation: StringName = &"fireball"
@export var how_cold_animation: StringName = &"how_cold"
@export var meteor_animation: StringName = &"meteor_shower"
@export var fireball_projectile_animation: StringName = &"fireball_projectile"
@export var fireball_impact_animation: StringName = &"fireball_impact"
@export var frost_wave_animation: StringName = &"frost_wave"
@export var frost_impact_animation: StringName = &"frost_impact"
@export var meteor_projectile_animation: StringName = &"meteor_projectile"
@export var meteor_impact_animation: StringName = &"meteor_impact"
@export var burning_ground_animation: StringName = &"burning_ground"
@export var teleport_particles_animation: StringName = &"teleport_particles"
@export var enraged_aura_animation: StringName = &"enraged_aura"

# =========================================================
# GENERAL
# =========================================================

@export_group("General")
# Global rectangle she, her bats and her meteors stay inside. Leave at size 0 to
# use the BattleRoom she is standing in. Walls are always avoided.
@export var arena_bounds: Rect2 = Rect2()
# Pause after any action. Raise it to make her slower.
@export var action_cooldown: float = 1.2
# 1.0 = normal. 1.5 = every cooldown 50% longer. Use it to balance the fight.
@export var cooldown_multiplier: float = 1.0

# =========================================================
# FIREBALL (basic attack)
# =========================================================

@export_group("Fireball")
@export var fireball_hit_frame: int = 5
@export var fireball_damage: int = 16
@export var fireball_speed: float = 230.0
@export var fireball_hit_radius: float = 14.0
@export var fireball_max_range: float = 650.0
# Where the fireball leaves the staff (facing right, before scaling).
@export var fireball_muzzle: Vector2 = Vector2(16.0, -26.0)
@export var fireball_cooldown: float = 3.5
# She only casts when a player is closer than this.
@export var cast_range: float = 500.0
@export var fireball_burn_damage: int = 3
@export var fireball_burn_interval: float = 0.5
@export var fireball_burn_duration: float = 3.0

# =========================================================
# HOW COLD... (skill)
# =========================================================

@export_group("How Cold")
@export var how_cold_hit_frame: int = 5
@export var how_cold_damage: int = 6
# Seconds the players cannot move.
@export var freeze_duration: float = 1.5
# After the freeze they move at this share of their speed (0.5 = half).
@export_range(0.1, 1.0) var slow_multiplier: float = 0.5
@export var slow_duration: float = 4.0
# Players farther away than this are not frozen.
@export var how_cold_range: float = 800.0
# Size of the frost ring that bursts out of her (1.0 = its normal size).
@export var frost_wave_scale: float = 3.0
@export var freeze_ring_color: Color = Color(0.45, 0.8, 1.0, 0.95)
@export var bat_scene: PackedScene
@export var bats_per_cast: int = 2
@export var max_bats: int = 2
@export var bat_spawn_distance: float = 60.0
@export var bats_die_with_queen: bool = true
# Shared by How Cold... and Meteor Shower.
@export var skill_cooldown: float = 14.0

# =========================================================
# METEOR SHOWER (ultimate)
# =========================================================

@export_group("Meteor Shower")
# She unlocks it below this share of her health.
@export_range(0.05, 1.0) var ultimate_health_ratio: float = 0.5
@export var meteor_start_frame: int = 5
@export var meteor_count: int = 9
@export var meteor_interval: float = 0.35
# Red warning circle on the ground before each meteor, so players can dodge.
@export var meteor_warning_time: float = 1.0
@export var meteor_fall_time: float = 0.45
# Where each meteor comes from, relative to where it lands.
@export var meteor_fall_offset: Vector2 = Vector2(-200.0, -200.0)
@export var meteor_radius: float = 70.0
@export var meteor_damage: int = 28
@export var meteor_burn_damage: int = 4
@export var meteor_burn_interval: float = 0.5
@export var meteor_burn_duration: float = 3.0
# Share of meteors that land on or beside a player (the rest land at random).
@export_range(0.0, 1.0) var meteor_aimed_share: float = 0.7
@export var meteor_aim_spread: float = 90.0
@export var burning_ground_duration: float = 5.0
@export var burning_ground_radius: float = 55.0
@export var burning_ground_tick: float = 0.5
@export var burning_ground_damage: int = 3
@export var burning_ground_burn_duration: float = 2.0

# =========================================================
# TELEPORT
# =========================================================

@export_group("Teleport")
# A player closer than this makes her jump away.
@export var teleport_trigger_distance: float = 90.0
@export var teleport_cooldown: float = 7.0
# She also teleports on her own every teleport_cooldown seconds.
@export var teleport_periodically: bool = true
@export var teleport_retry_time: float = 1.0
@export var teleport_min_jump: float = 140.0
@export var teleport_max_jump: float = 340.0
@export var teleport_candidates: int = 16
@export var teleport_safe_distance: float = 110.0
@export var teleport_ideal_distance: float = 260.0
# Frames of the teleport animation: she vanishes, moves, then reappears.
@export var teleport_vanish_frame: int = 3
@export var teleport_move_frame: int = 4
@export var teleport_return_frame: int = 6
@export_group("")

var fireball_cd_left: float = 0.0
var skill_cd_left: float = 0.0
var teleport_cd_left: float = 0.0

var teleporting: bool = false
var bats: Array = []                 # untyped: members can be freed
var _last_skill_was_meteor: bool = true   # so the first skill is How Cold...
var _enrage_sprite = null


# =========================================================
# INNER CLASSES
# =========================================================

class Fireball extends Node2D:
	var queen = null
	var direction: Vector2 = Vector2.RIGHT
	var speed: float = 230.0
	var hit_radius: float = 14.0
	var max_range: float = 650.0
	var _travelled: float = 0.0

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(queen) or queen.dead:
			queue_free()
			return

		var step: Vector2 = direction * speed * delta
		var next_pos: Vector2 = global_position + step

		if queen._wall_between(global_position, next_pos):
			_explode(null)
			return

		global_position = next_pos
		_travelled += step.length()

		for candidate in queen._all_targets():
			if global_position.distance_to(candidate.global_position) <= hit_radius + queen.target_hit_slack:
				_explode(candidate)
				return

		if _travelled >= max_range:
			_explode(null)

	func _explode(victim) -> void:
		set_physics_process(false)

		if is_instance_valid(queen):
			queen._fireball_landed(global_position, victim)

		queue_free()


class Meteor extends Node2D:
	var queen = null
	var warning_time: float = 1.0
	var fall_time: float = 0.45
	var fall_offset: Vector2 = Vector2(-200.0, -200.0)
	var radius: float = 70.0
	var _time: float = 0.0
	var _landed: bool = false
	var _rock: AnimatedSprite2D = null

	func _ready() -> void:
		z_index = -1
		_rock = queen._make_fx_sprite(queen.meteor_projectile_animation, true)

		if _rock != null:
			_rock.z_index = 60
			_rock.visible = false
			add_child(_rock)
			_rock.global_scale = queen.animated_sprite.global_scale
			_rock.position = fall_offset

	func _process(delta: float) -> void:
		if not is_instance_valid(queen):
			queue_free()
			return

		_time += delta
		queue_redraw()

		if _time < warning_time or _landed:
			return

		var k: float = clampf((_time - warning_time) / maxf(fall_time, 0.05), 0.0, 1.0)

		if _rock != null:
			_rock.visible = true
			_rock.position = fall_offset * (1.0 - k * k)

		if k >= 1.0:
			_landed = true
			queen._meteor_landed(global_position)
			queue_free()

	func _draw() -> void:
		var progress: float = clampf(_time / maxf(warning_time, 0.05), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)

		# A red circle on the ground that fills in as the meteor gets closer.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, radius * progress, Color(1.0, 0.25, 0.1, 0.12 + 0.18 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.3, 0.15, 0.55 + 0.4 * pulse), 2.5)


class BurningGround extends Node2D:
	var queen = null
	var radius: float = 55.0
	var duration: float = 5.0
	var tick: float = 0.5
	var damage: int = 3
	var burn_duration: float = 2.0
	var _time: float = 0.0
	var _tick_left: float = 0.0
	var _fire: AnimatedSprite2D = null

	func _ready() -> void:
		z_index = -1

		if is_instance_valid(queen):
			_fire = queen._make_fx_sprite(queen.burning_ground_animation, true)

			if _fire != null:
				add_child(_fire)
				_fire.global_scale = queen.animated_sprite.global_scale

	func _physics_process(delta: float) -> void:
		_time += delta

		if _time >= duration:
			queue_free()
			return

		# Fade away during the last second.
		modulate.a = clampf((duration - _time) / 1.0, 0.0, 1.0)

		_tick_left -= delta

		if _tick_left > 0.0:
			return

		_tick_left = tick

		for player in get_tree().get_nodes_in_group("players"):
			if not is_instance_valid(player) or player.get("dead") == true:
				continue

			if global_position.distance_to(player.global_position) > radius:
				continue

			# Standing in the fire keeps the burn going.
			StatusEffects.apply_burn(player, damage, tick, burn_duration)


# =========================================================
# HOOKS
# =========================================================

func _on_ready() -> void:
	super._on_ready()

	# She never walks.
	move_speed = 0.0

	var frames: SpriteFrames = animated_sprite.sprite_frames

	for anim_name in [teleport_animation, fireball_animation, how_cold_animation, meteor_animation,
			fireball_impact_animation, frost_wave_animation, frost_impact_animation,
			meteor_impact_animation, teleport_particles_animation]:
		if frames.has_animation(anim_name):
			frames.set_animation_loop(anim_name, false)

	for anim_name in [fireball_projectile_animation, meteor_projectile_animation,
			burning_ground_animation, enraged_aura_animation]:
		if frames.has_animation(anim_name):
			frames.set_animation_loop(anim_name, true)

	if bat_scene == null:
		push_warning("[Queen] bat_scene is empty: How Cold... will summon no bats.")


func _on_interrupted() -> void:
	_restore_after_teleport()


func _on_death() -> void:
	super._on_death()

	if is_instance_valid(_enrage_sprite):
		_enrage_sprite.queue_free()

	if bats_die_with_queen:
		for bat in bats:
			if is_instance_valid(bat) and bat.has_method("die"):
				bat.call("die")


# Every cooldown goes through here, so the enrage shortens all of them.
func _cd(seconds: float) -> float:
	return seconds * cooldown_multiplier * _enrage_cd_scale()


func _on_enrage() -> void:
	fireball_cd_left *= enrage_cooldown_multiplier
	skill_cd_left *= enrage_cooldown_multiplier
	teleport_cd_left *= enrage_cooldown_multiplier

	# The aura animation from her sprite sheet, on top of the usual red glow.
	var aura: AnimatedSprite2D = _make_fx_sprite(enraged_aura_animation, true)

	if aura != null:
		aura.position = Vector2(0.0, -14.0)
		aura.z_index = -1
		add_child(aura)
		_enrage_sprite = aura


func _scaled(amount: int) -> int:
	return maxi(1, roundi(float(amount) * damage_multiplier))


# =========================================================
# MAIN LOOP
# =========================================================

func _physics_process(delta: float) -> void:
	_update_freeze(delta)

	attack_cd_left = maxf(attack_cd_left - delta, 0.0)
	fireball_cd_left = maxf(fireball_cd_left - delta, 0.0)
	skill_cd_left = maxf(skill_cd_left - delta, 0.0)
	teleport_cd_left = maxf(teleport_cd_left - delta, 0.0)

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

	# 1) A player too close: teleport away.
	if teleport_cd_left <= 0.0 and distance <= teleport_trigger_distance:
		_do_teleport(target)
		return

	if attack_cd_left <= 0.0:
		# 2) The skill: How Cold... or, below half health, Meteor Shower.
		if skill_cd_left <= 0.0:
			var meteor_unlocked: bool = (
				health <= int(max_health * ultimate_health_ratio)
				and _has_animation(meteor_animation)
			)

			if meteor_unlocked and not _last_skill_was_meteor:
				_do_meteor_shower(target)
				return

			if _has_animation(how_cold_animation):
				_do_how_cold(target)
				return

			if meteor_unlocked:
				_do_meteor_shower(target)
				return

		# 3) Fireball.
		if fireball_cd_left <= 0.0 and distance <= cast_range:
			_do_fireball(target)
			return

	# 4) Now and then she repositions on her own.
	if teleport_periodically and teleport_cd_left <= 0.0:
		_do_teleport(target)
		return

	_play_if_not(idle_animation)


# =========================================================
# FIREBALL
# =========================================================

func _do_fireball(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(fireball_animation)

	fireball_cd_left = _cd(fireball_cooldown)

	_log("FIREBALL")

	await _wait_hit_frame(fireball_hit_frame, id, has_anim)

	if _aborted(id):
		return

	if _is_valid_target(target):
		_launch_fireball(target.global_position)

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _launch_fireball(aim_at: Vector2) -> void:
	var muzzle := Vector2(fireball_muzzle.x * _facing_x(), fireball_muzzle.y) * animated_sprite.global_scale
	var origin: Vector2 = global_position + muzzle
	var direction: Vector2 = origin.direction_to(aim_at)

	if direction == Vector2.ZERO:
		direction = Vector2(_facing_x(), 0.0)

	var ball := Fireball.new()
	ball.queen = self
	ball.direction = direction
	ball.speed = fireball_speed
	ball.hit_radius = fireball_hit_radius
	ball.max_range = fireball_max_range
	ball.z_index = animated_sprite.z_index + 1

	var parent_node: Node = get_parent()
	parent_node.add_child(ball)
	ball.global_position = origin

	var sprite: AnimatedSprite2D = _make_fx_sprite(fireball_projectile_animation, true)

	if sprite != null:
		ball.add_child(sprite)
		sprite.global_scale = animated_sprite.global_scale
		sprite.rotation = direction.angle()


# Called by the fireball when it hits someone or a wall.
func _fireball_landed(world_pos: Vector2, victim) -> void:
	_spawn_effect(fireball_impact_animation, world_pos)

	if victim != null and _is_valid_target(victim):
		_hurt(victim, fireball_damage)
		StatusEffects.apply_burn(victim, _scaled(fireball_burn_damage), fireball_burn_interval, fireball_burn_duration)


# =========================================================
# SKILL: HOW COLD...
# =========================================================

func _do_how_cold(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(how_cold_animation)

	skill_cd_left = _cd(skill_cooldown)
	_last_skill_was_meteor = false

	_log("HOW COLD...")

	await _wait_hit_frame(how_cold_hit_frame, id, has_anim)

	if _aborted(id):
		return

	_freeze_everyone()
	_summon_bats()

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _freeze_everyone() -> void:
	var wave: AnimatedSprite2D = _spawn_effect(frost_wave_animation, global_position + Vector2(0.0, -12.0) * animated_sprite.global_scale)

	if wave != null:
		wave.global_scale *= frost_wave_scale

	for victim in _all_targets():
		if global_position.distance_to(victim.global_position) > how_cold_range:
			continue

		_hurt(victim, how_cold_damage)
		_spawn_effect(frost_impact_animation, victim.global_position + Vector2(0.0, -12.0))

		# Frozen in place first, slowed afterwards.
		StatusEffects.apply_root(victim, freeze_duration, freeze_ring_color)
		_slow_after_freeze(victim)


func _slow_after_freeze(victim) -> void:
	await get_tree().create_timer(freeze_duration + 0.05).timeout

	if is_instance_valid(victim):
		StatusEffects.apply_slow(victim, slow_multiplier, slow_duration)


func _summon_bats() -> void:
	if bat_scene == null:
		return

	_prune_bats()

	var spawned: int = 0

	for i in bats_per_cast:
		if bats.size() >= max_bats:
			break

		var bat = bat_scene.instantiate()
		var side: float = -1.0 if i % 2 == 0 else 1.0

		get_parent().add_child(bat)
		bat.global_position = _clamp_to_arena(global_position + Vector2(side * bat_spawn_distance, -24.0))
		_spawn_effect(teleport_particles_animation, bat.global_position)

		bats.append(bat)
		spawned += 1

	_log("BATS SUMMONED: %d" % spawned)
	bats_summoned.emit(spawned)


func _prune_bats() -> void:
	var alive: Array = []

	for bat in bats:
		if is_instance_valid(bat) and not bat.get("dead"):
			alive.append(bat)

	bats = alive


# =========================================================
# ULTIMATE: METEOR SHOWER
# =========================================================

func _do_meteor_shower(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(meteor_animation)

	skill_cd_left = _cd(skill_cooldown)
	_last_skill_was_meteor = true

	_log("METEOR SHOWER")
	meteor_shower_started.emit()

	await _wait_hit_frame(meteor_start_frame, id, has_anim)

	if _aborted(id):
		return

	for i in meteor_count:
		if _aborted(id):
			return

		_launch_meteor(_pick_meteor_spot(i))
		await get_tree().create_timer(meteor_interval).timeout

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _player_targets() -> Array:
	var result: Array = []

	for candidate in _all_targets():
		if candidate.is_in_group("players"):
			result.append(candidate)

	return result


# The first meteors go on the players, then a mix of beside-them and random.
func _pick_meteor_spot(index: int) -> Vector2:
	var players: Array = _player_targets()
	var spot: Vector2 = global_position

	if not players.is_empty() and (index < players.size() or randf() < meteor_aimed_share):
		var chosen: Node2D = players[index % players.size()] if index < players.size() else players.pick_random()
		spot = chosen.global_position

		if index >= players.size():
			spot += Vector2.from_angle(randf() * TAU) * randf_range(0.0, meteor_aim_spread)
	else:
		var bounds: Rect2 = _allowed_bounds()

		if bounds.size != Vector2.ZERO:
			spot = Vector2(
				randf_range(bounds.position.x, bounds.end.x),
				randf_range(bounds.position.y, bounds.end.y)
			)
		else:
			spot = global_position + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 320.0)

	return _clamp_to_arena(spot, 30.0)


func _launch_meteor(world_pos: Vector2) -> void:
	var meteor := Meteor.new()
	meteor.queen = self
	meteor.warning_time = meteor_warning_time
	meteor.fall_time = meteor_fall_time
	meteor.fall_offset = meteor_fall_offset
	meteor.radius = meteor_radius

	get_parent().add_child(meteor)
	meteor.global_position = world_pos


# Called by a meteor when it lands.
func _meteor_landed(world_pos: Vector2) -> void:
	_spawn_effect(meteor_impact_animation, world_pos)

	for victim in _hit_circle(world_pos, meteor_radius, meteor_damage):
		StatusEffects.apply_burn(victim, _scaled(meteor_burn_damage), meteor_burn_interval, meteor_burn_duration)

	var fire := BurningGround.new()
	fire.queen = self
	fire.radius = burning_ground_radius
	fire.duration = burning_ground_duration
	fire.tick = burning_ground_tick
	fire.damage = _scaled(burning_ground_damage)
	fire.burn_duration = burning_ground_burn_duration

	get_parent().add_child(fire)
	fire.global_position = world_pos


# =========================================================
# TELEPORT
# =========================================================

func _do_teleport(target) -> void:
	var destination = _find_teleport_spot()

	if destination == null:
		teleport_cd_left = _cd(teleport_retry_time)
		return

	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(teleport_animation)

	teleport_cd_left = _cd(teleport_cooldown)

	_log("TELEPORT")

	await _wait_hit_frame(teleport_vanish_frame, id, has_anim)

	if _aborted(id):
		_restore_after_teleport()
		return

	_set_vanished(true)
	_spawn_effect(teleport_particles_animation, global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale)

	await _wait_hit_frame(teleport_move_frame, id, has_anim)

	if _aborted(id):
		_restore_after_teleport()
		return

	global_position = destination
	_spawn_effect(teleport_particles_animation, global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale)

	if _is_valid_target(target):
		_face(target.global_position.x)

	await _wait_hit_frame(teleport_return_frame, id, has_anim)

	_restore_after_teleport()

	if _aborted(id):
		return

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown * 0.5))


# While vanished she cannot be hit, targeted or bumped.
func _set_vanished(vanished: bool) -> void:
	teleporting = vanished
	collision_shape.set_deferred("disabled", vanished)

	if vanished:
		remove_from_group("enemies")
	elif not dead:
		add_to_group("enemies")


func _restore_after_teleport() -> void:
	if teleporting and not dead:
		_set_vanished(false)
	else:
		teleporting = false


# A spot inside the arena, away from walls and from the players, as close as
# possible to teleport_ideal_distance from the nearest player.
func _find_teleport_spot():
	var targets: Array = _all_targets()

	if targets.is_empty():
		return null

	var best = null
	var best_score: float = INF
	var bounds: Rect2 = _allowed_bounds()
	var start_angle: float = randf() * TAU
	var count: int = maxi(teleport_candidates, 1)

	for i in count:
		var angle: float = start_angle + TAU * float(i) / float(count)
		var jump: float = randf_range(teleport_min_jump, maxf(teleport_max_jump, teleport_min_jump))
		var spot: Vector2 = global_position + Vector2.from_angle(angle) * jump

		if bounds.size != Vector2.ZERO and not bounds.grow(-24.0).has_point(spot):
			continue

		if test_move(Transform2D(0.0, spot), Vector2.ZERO):
			continue

		if _wall_between(global_position, spot):
			continue

		var nearest: float = INF

		for candidate in targets:
			nearest = minf(nearest, spot.distance_to(candidate.global_position))

		if nearest < teleport_safe_distance:
			continue

		var score: float = absf(nearest - teleport_ideal_distance)

		if score < best_score:
			best_score = score
			best = spot

	return best


# =========================================================
# HELPERS
# =========================================================

# arena_bounds if you set it, otherwise the BattleRoom she is standing in.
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


# true if a wall (map boundary or room wall) is between the two points. The
# players' own bodies are ignored.
func _wall_between(from: Vector2, to: Vector2) -> bool:
	var exclude: Array[RID] = [get_rid()]

	for player in get_tree().get_nodes_in_group("players"):
		if player is CollisionObject2D:
			exclude.append(player.get_rid())

	var query := PhysicsRayQueryParameters2D.create(from, to, 17)
	query.exclude = exclude

	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# A new AnimatedSprite2D playing one of the Queen's effect animations.
func _make_fx_sprite(anim_name: StringName, looping: bool) -> AnimatedSprite2D:
	if not _has_animation(anim_name):
		return null

	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = animated_sprite.sprite_frames
	sprite.animation = anim_name
	sprite.play(anim_name)

	return sprite
