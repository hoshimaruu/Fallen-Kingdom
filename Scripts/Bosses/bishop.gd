class_name Bishop
extends Boss

# Boss 2: The Bishop (necromancer look).
# Attach to a CharacterBody2D with an AnimatedSprite2D and a CollisionShape2D.
#
# Animations (all inside the one AnimatedSprite2D / SpriteFrames):
#   idle, walk, hurt, death
#   attack2         casting pose of the green fire
#   attack2_effect  the green fire falling and exploding (shown where it lands)
#   summon          casting pose of the chant and of the ultimate
#   summon_effect   the circle on the ground while he chants
#
# Moveset
#   Teleport         when a player gets too close he vanishes and reappears
#                    farther away, out of reach. Enraged: he also teleports
#                    around on his own, even when nobody is near.
#   Green Fire       attack2: fire lands on a player's position and explodes
#                    after a delay (dodge it). Damage + poison.
#   Skeleton Chant   chants 3 s, then 4 weaker skeletons appear in a + or x
#                    shape around him (alternating). When he is enraged they
#                    are stronger and bigger.
#   Dance of the Shadow  below half health: after a short warm-up he spins out
#                    a swirl of shadow orbs, like the arms of a galaxy, that
#                    drift outward. Stand in the gaps between the arms. Damage +
#                    poison. He stands still and open for a moment afterwards.
#
# Suggested Inspector values (Enemy section): max_health 700, move_speed 60,
# attack2_damage 22 (fire).
# attack2_hit_frame = frame of the cast animation where the fire appears.
# (The attack1 animation is no longer used.)

signal ultimate_cast
signal skeletons_summoned(count: int)

# --- Quick balance knobs ---
# Scale everything at once: 0.5 = half damage, 1.5 = 50% more.
@export_range(0.1, 3.0) var cooldown_multiplier: float = 1.0   # above 1 = slower attacks
# (damage_multiplier is in the Boss section of the Inspector.)

# --- Behaviour ---
# Pause after each of his actions before the next one.
@export var action_cooldown: float = 3.0
# He walks closer until this far from the nearest player. If a player is nearer
# than keep_distance and he cannot teleport yet, he walks backwards.
@export var cast_range: float = 300.0
## Keep distance in pixels.
@export var keep_distance: float = 110.0
## Retreat speed multiplier. A value of 1 uses the base value.
@export_range(0.1, 1.0) var retreat_speed_multiplier: float = 0.7

# --- Teleport (replaces the melee slash) ---
# A player closer than this makes him teleport away.
@export var teleport_trigger_distance: float = 80.0
## Teleport cooldown in seconds.
@export var teleport_cooldown: float = 4.0
# If no safe spot was found, try again after this many seconds.
@export var teleport_retry_time: float = 0.8
# How far from his current spot he can land.
@export var teleport_min_jump: float = 140.0
## Teleport max jump in pixels.
@export var teleport_max_jump: float = 260.0
# He never lands closer than this to a player, and prefers this distance.
@export var teleport_safe_distance: float = 160.0
## Teleport ideal distance in pixels.
@export var teleport_ideal_distance: float = 220.0
# How many spots he considers around himself.
@export var teleport_candidates: int = 16
# Seconds to fade out, and again to fade in.
@export var teleport_fade_time: float = 0.15
# Pause before his next action after arriving.
@export var teleport_after_delay: float = 0.5
@export var teleport_tint: Color = Color(0.6, 0.3, 0.9, 0.6)
# When enraged he also teleports on his own (every teleport_cooldown), even
# if nobody is near, to reposition around the players.
@export var enraged_teleports_anywhere: bool = true
# Optional: global rectangle he may teleport inside (for example your room).
# Leave at size 0 to allow anywhere. Walls are always avoided.
@export var teleport_bounds: Rect2 = Rect2()

# --- Green Fire (attack2) ---
@export var fire_effect_animation: StringName = &"attack2_effect"
@export var fire_effect_hit_frame: int = 6       # frame of the effect where it explodes
@export var fire_effect_offset: Vector2 = Vector2.ZERO
## Fire radius in pixels.
@export var fire_radius: float = 60.0
## Fire cooldown in seconds.
@export var fire_cooldown: float = 8.0
## Fire poison damage in hit points.
@export var fire_poison_damage: int = 2
## Fire poison interval in seconds.
@export var fire_poison_interval: float = 1.0
## Fire poison duration in seconds.
@export var fire_poison_duration: float = 4.0

# --- Skeleton Chant (summon) ---
@export var summon_animation: StringName = &"summon"
@export var summon_effect_animation: StringName = &"summon_effect"
# Offset of the circle under the Bishop himself (pixels).
@export var summon_effect_offset: Vector2 = Vector2.ZERO
# Show the circle on every spot where a skeleton will appear (4 at once, in the
# same + or x shape as the skeletons).
@export var summon_effect_at_spawn_points: bool = true
# Also keep one circle under the Bishop while chanting.
@export var summon_effect_at_caster: bool = false
# Nudge the 4 circles (pixels), for example to line them up with the ground.
@export var summon_effect_spawn_offset: Vector2 = Vector2.ZERO
# Drag your skeleton scene in here.
@export var skeleton_scene: PackedScene
## Chant time in seconds.
@export var chant_time: float = 3.0
## Chant cooldown in seconds.
@export var chant_cooldown: float = 28.0
## Skeletons per cast per activation.
@export var skeletons_per_cast: int = 3
## Maximum skeletons the Bishop can maintain.
@export var max_skeletons: int = 3
## Skeleton spawn radius in pixels.
@export var skeleton_spawn_radius: float = 90.0
# The summoned skeletons fall apart when the Bishop dies.
@export var skeletons_die_with_bishop: bool = true
# Summoned skeletons are weaker than the same skeleton found in the level.
# 1.0 = same as the skeleton scene; 0.7 = 30% less.
@export_range(0.1, 3.0) var skeleton_health_multiplier: float = 0.6
## Skeleton damage multiplier. A value of 1 uses the base value.
@export_range(0.1, 3.0) var skeleton_damage_multiplier: float = 0.55
# While the Bishop is enraged: stronger and bigger (same scale of 1.0 = the
# skeleton scene). Skeletons already out there grow when the rage starts.
@export_range(0.1, 3.0) var enraged_skeleton_health_multiplier: float = 1.0
## Enraged skeleton damage multiplier. A value of 1 uses the base value.
@export_range(0.1, 3.0) var enraged_skeleton_damage_multiplier: float = 0.9
## Enraged skeleton scale relative to the base size or rate.
@export_range(1.0, 3.0) var enraged_skeleton_scale: float = 1.4

# --- Dance of the Shadow (ultimate) ---
@export var ultimate_health_ratio: float = 0.5
## Ultimate cooldown in seconds.
@export var ultimate_cooldown: float = 30.0
# The swirl: a spinning emitter in the middle sends orbs outward, so they form
# curved arms. Fewer arms, slower orbs and a slower spin are all easier.
@export var swirl_arms: int = 3
@export var orb_spin_speed: float = 1.0           # how fast the arms turn (radians per second)
@export var swirl_orb_speed: float = 80.0        # how fast orbs drift outward (pixels per second)
@export var swirl_density: float = 0.1            # seconds between orbs on an arm (bigger = sparser)
@export var swirl_windup: float = 1.0             # warm-up before the first orb, with a warning ring
@export var swirl_duration: float = 1.5           # how long new orbs keep coming
## Swirl start radius in pixels.
@export var swirl_start_radius: float = 40.0
@export var swirl_max_radius: float = 300.0       # reach of the swirl (the warning ring)
## Orb size in pixels.
@export var orb_size: float = 10.0
## Orb damage in hit points.
@export var orb_damage: int = 12
## Orb hit interval in seconds.
@export var orb_hit_interval: float = 1.0
## Orb poison damage in hit points.
@export var orb_poison_damage: int = 1
## Orb poison duration in seconds.
@export var orb_poison_duration: float = 4.0
@export var orb_center_offset: Vector2 = Vector2.ZERO
# He stands still after the swirl so players can hit back.
@export var ultimate_recovery_time: float = 1.5

# --- Music ---
# Drop ONE mp3/ogg here. It plays from the start when he first sees a player,
# loops with a crossfade (no click or gap), and fades out when he dies.
@export_group("Music")
@export var boss_music: AudioStream
## Music volume db in decibels.
@export_range(-40.0, 6.0) var music_volume_db: float = -6.0
@export var music_bus: StringName = &"Master"
## Music fade in in seconds.
@export var music_fade_in: float = 1.5
## Music fade out in seconds.
@export var music_fade_out: float = 2.5
# Every loop point crossfades over this many seconds.
@export var music_loop_crossfade: float = 1.0
# Optional second part: when his health drops to the Dance of the Shadow
# threshold (Ultimate Health Ratio) the song crossfades to this time in the song
# (seconds, for example 130 = 2:10) and loops from there to the end.
# 0 = off: the whole song just loops.
@export var music_second_part_start: float = 0.0
## Music second part fade for this encounter.
@export var music_second_part_fade: float = 1.5
# Off: the music starts when he first sees a player. On: as soon as he exists.
@export var music_start_on_ready: bool = false
@export_group("")

# --- State ---
var _music = null
var _music_started: bool = false
var _music_switched: bool = false
var fire_cd_left: float = 0.0
var chant_cd_left: float = 0.0
var ultimate_cd_left: float = 0.0
var teleport_cd_left: float = 0.0

var teleporting: bool = false
var _teleport_tween: Tween = null

var chant_fxs: Array = []            # untyped on purpose: effects get freed
var chant_start_angle: float = 0.0
var vortex = null                    # untyped: may be freed
var chant_skeletons: Array = []      # untyped on purpose: skeletons get freed
var use_plus_pattern: bool = true


# =========================================================
# SHADOW ORB VORTEX (drawn in code, no scene needed)
# =========================================================

class ShadowOrbs extends Node2D:
	signal finished

	var boss = null
	var arms: int = 3
	var orb_radius: float = 10.0
	var start_radius: float = 40.0
	var max_radius: float = 300.0
	var radial_speed: float = 100.0
	var emitter_spin: float = 1.0
	var emit_interval: float = 0.1
	var emit_duration: float = 3.5
	var windup: float = 1.0
	var hit_interval: float = 1.0
	var hit_slack: float = 4.0

	var _time: float = 0.0
	var _emit_timer: float = 0.0
	var _emitter_angle: float = 0.0
	var _orbs: Array = []          # each orb is [angle, radius]
	var _hit_cooldowns: Dictionary = {}

	func _physics_process(delta: float) -> void:
		_time += delta

		# The emitter turns and sends one orb down every arm each interval.
		if _time >= windup and _time < windup + emit_duration:
			_emitter_angle += emitter_spin * delta
			_emit_timer -= delta

			while _emit_timer <= 0.0:
				_emit_timer += maxf(emit_interval, 0.02)

				for arm in arms:
					_orbs.append([_emitter_angle + TAU * float(arm) / float(maxi(arms, 1)), start_radius])

		# Orbs drift straight outward; the turning emitter makes them curve into arms.
		var alive: Array = []

		for orb in _orbs:
			orb[1] += radial_speed * delta

			if orb[1] <= max_radius:
				alive.append(orb)

		_orbs = alive

		if _time >= windup + emit_duration and _orbs.is_empty():
			finished.emit()
			queue_free()
			return

		for key in _hit_cooldowns.keys():
			_hit_cooldowns[key] -= delta

			if _hit_cooldowns[key] <= 0.0:
				_hit_cooldowns.erase(key)

		_check_hits()
		queue_redraw()

	func _check_hits() -> void:
		if not is_instance_valid(boss) or boss.get("dead") == true:
			return

		for target in boss._all_targets():
			var target_id: int = target.get_instance_id()

			if _hit_cooldowns.has(target_id):
				continue

			for orb in _orbs:
				var world_pos: Vector2 = to_global(Vector2.from_angle(orb[0]) * orb[1])

				if world_pos.distance_to(target.global_position) <= orb_radius + hit_slack:
					_hit_cooldowns[target_id] = hit_interval
					boss.vortex_hit(target)
					break

	func _draw() -> void:
		# Faint ring showing how far the swirl reaches.
		draw_arc(Vector2.ZERO, max_radius, 0.0, TAU, 72, Color(0.4, 1.0, 0.5, 0.18), 2.0)

		# During the warm-up a ring shrinks toward him: the swirl is about to start.
		if _time < windup:
			var progress: float = _time / maxf(windup, 0.01)
			draw_arc(Vector2.ZERO, lerpf(max_radius, start_radius, progress), 0.0, TAU, 72, Color(0.6, 1.0, 0.7, 0.6), 3.0)

		for orb in _orbs:
			var pos: Vector2 = Vector2.from_angle(orb[0]) * orb[1]
			# Orbs fade out over their last stretch.
			var fade: float = clampf((max_radius - orb[1]) / 60.0, 0.0, 1.0)

			draw_circle(pos, orb_radius + 6.0, Color(0.3, 1.0, 0.45, 0.22 * fade))
			draw_circle(pos, orb_radius, Color(0.12, 0.05, 0.2, 0.95 * fade))
			draw_arc(pos, orb_radius, 0.0, TAU, 20, Color(0.4, 1.0, 0.5, 0.9 * fade), 2.0)
			draw_circle(pos + Vector2(-4.0, -4.0), orb_radius * 0.28, Color(0.7, 1.0, 0.75, 0.8 * fade))


# =========================================================
# HOOKS
# =========================================================

# Balance: multiplies the Inspector values when the boss spawns.
@export_range(0.1, 2.0) var boss_hp_scale: float = 0.8
@export_range(0.1, 2.0) var boss_damage_scale: float = 0.8


func _on_ready() -> void:
	super._on_ready()
	max_health = maxi(1, roundi(float(max_health) * boss_hp_scale))
	health = max_health
	attack2_damage = maxi(1, roundi(float(attack2_damage) * boss_damage_scale))

	# The effect animations live in this same SpriteFrames: the circle repeats
	# for as long as he chants, the fire plays once.
	if _has_animation(summon_animation):
		animated_sprite.sprite_frames.set_animation_loop(summon_animation, true)

	if _has_animation(summon_effect_animation):
		animated_sprite.sprite_frames.set_animation_loop(summon_effect_animation, true)

	if _has_animation(fire_effect_animation):
		animated_sprite.sprite_frames.set_animation_loop(fire_effect_animation, false)

	if skeleton_scene == null:
		push_warning("[Bishop] skeleton_scene is empty: Skeleton Chant will summon nothing.")


func _on_interrupted() -> void:
	_free_chant_fx()
	_restore_after_teleport()


func _on_death() -> void:
	super._on_death()
	_music_stop()
	_free_chant_fx()

	if is_instance_valid(vortex):
		vortex.queue_free()

	vortex = null

	if skeletons_die_with_bishop:
		for skeleton in chant_skeletons:
			if is_instance_valid(skeleton) and skeleton.has_method("die"):
				skeleton.call("die")


# Every cooldown goes through here, so the enrage halves all of them.
func _cd(seconds: float) -> float:
	return seconds * cooldown_multiplier * _enrage_cd_scale()


# Cooldowns already running are shortened too, so the rage is felt right away.
const PhaseFrame = preload("res://Scripts/Systems/boss_phase_frame.gd")

func _on_enrage() -> void:
	PhaseFrame.accent_move(self, global_position, enrage_aura_color)
	fire_cd_left *= enrage_cooldown_multiplier
	chant_cd_left *= enrage_cooldown_multiplier
	ultimate_cd_left *= enrage_cooldown_multiplier
	teleport_cd_left *= enrage_cooldown_multiplier

	_buff_existing_skeletons()


func _scaled(amount: int) -> int:
	return maxi(1, roundi(float(amount) * damage_multiplier))


# Called by the vortex for every target an orb touches.
func vortex_hit(target) -> void:
	_hurt(target, orb_damage)
	StatusEffects.apply_poison(target, _scaled(orb_poison_damage), fire_poison_interval, orb_poison_duration)


# =========================================================
# MAIN LOOP
# =========================================================

func _physics_process(delta: float) -> void:
	_update_freeze(delta)

	_update_music()

	attack_cd_left = maxf(attack_cd_left - delta, 0.0)
	fire_cd_left = maxf(fire_cd_left - delta, 0.0)
	chant_cd_left = maxf(chant_cd_left - delta, 0.0)
	ultimate_cd_left = maxf(ultimate_cd_left - delta, 0.0)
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

	# 1) Ultimate below half health.
	if (
		ultimate_cd_left <= 0.0
		and health <= int(max_health * ultimate_health_ratio)
		and _has_animation(summon_animation)
	):
		_do_ultimate(target)
		return

	# 2) A player too close: teleport away.
	if teleport_cd_left <= 0.0 and distance <= teleport_trigger_distance:
		_do_teleport(target)
		return

	# 3) Skeleton Chant.
	if chant_cd_left <= 0.0 and skeleton_scene != null and _alive_skeleton_count() < max_skeletons:
		_do_chant(target)
		return

	# 4) Green fire from range.
	if attack_cd_left <= 0.0 and distance <= cast_range and fire_cd_left <= 0.0:
		_do_fire(target)
		return

	# 4b) Enraged: keeps teleporting around, even when nobody is near.
	if is_enraged and enraged_teleports_anywhere and teleport_cd_left <= 0.0:
		_do_teleport(target)
		return

	# 5) Move: close in, hold position, or back away.
	if distance > cast_range * 0.85:
		move_toward_position(target.global_position, move_speed)
		_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)
	elif distance < keep_distance:
		var away: Vector2 = target.global_position.direction_to(global_position)
		move_toward_position(global_position + away * 100.0, move_speed * retreat_speed_multiplier)
		_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)
	else:
		_play_if_not(idle_animation)


# =========================================================
# MUSIC
# =========================================================

func _update_music() -> void:
	if dead or boss_music == null:
		return

	# The theme starts when he first notices a player.
	if not _music_started:
		if music_start_on_ready or find_nearest_target() != null:
			_start_music()

		return

	# Optional second part of the song once he is below the ultimate threshold.
	if (
		not _music_switched
		and music_second_part_start > 0.0
		and health <= int(max_health * ultimate_health_ratio)
	):
		_music_switched = true

		if is_instance_valid(_music):
			_music.go_phase_two(music_second_part_fade)


func _start_music(intro: BossMusicPlayer = null) -> void:
	if _music_started:
		return
	_music_started = true
	if is_instance_valid(intro) and intro.stream == boss_music:
		intro.continue_into_combat(music_bus, music_volume_db, music_loop_crossfade, music_second_part_start, true)
		_music = intro
		return
	if is_instance_valid(intro):
		intro.stop(0.2)

	var player := BossMusicPlayer.new()
	player.name = "BishopMusic"
	get_tree().root.add_child(player)
	player.setup(boss_music, music_bus, music_volume_db, music_second_part_start, 0.0)
	player.loop_crossfade = music_loop_crossfade
	player.start(music_fade_in)
	_music = player


func _music_stop() -> void:
	if is_instance_valid(_music):
		_music.stop(music_fade_out)

	_music = null


func _exit_tree() -> void:
	# Removed mid-fight (room reset, scene change): don't leave the song playing.
	if not dead:
		_music_stop()


# =========================================================
# TELEPORT (replaces the melee slash)
# =========================================================

func _do_teleport(target) -> void:
	var destination = _find_teleport_spot()

	if destination == null:
		# Nowhere safe to go right now: try again in a moment.
		teleport_cd_left = _cd(teleport_retry_time)
		return

	var id: int = _begin_action(target)

	teleport_cd_left = _cd(teleport_cooldown)

	_log("TELEPORT")

	# A smoky copy is left behind where he stood.
	_play_if_not(idle_animation)
	_spawn_ghost(teleport_tint, teleport_fade_time * 3.0)

	_set_vanished(true)

	_teleport_tween = create_tween()
	_teleport_tween.tween_property(animated_sprite, "modulate:a", 0.0, teleport_fade_time)
	await _teleport_tween.finished

	if _aborted(id):
		_restore_after_teleport()
		return

	Sfx.play(Sfx.BLINK)
	global_position = destination

	if _is_valid_target(target):
		_face(target.global_position.x)

	# A flash where he arrives.
	_spawn_ghost(teleport_tint, teleport_fade_time * 3.0)

	_teleport_tween = create_tween()
	_teleport_tween.tween_property(animated_sprite, "modulate:a", 1.0, teleport_fade_time)
	await _teleport_tween.finished

	_restore_after_teleport()

	if _aborted(id):
		return

	_end_action(id, _cd(teleport_after_delay))


# While vanished he cannot be hit, targeted or bumped.
func _set_vanished(vanished: bool) -> void:
	teleporting = vanished
	collision_shape.set_deferred("disabled", vanished)

	if vanished:
		remove_from_group("enemies")
	elif not dead:
		add_to_group("enemies")


func _restore_after_teleport() -> void:
	if is_instance_valid(_teleport_tween):
		_teleport_tween.kill()

	_teleport_tween = null

	if not teleporting or dead:
		teleporting = false
		return

	_set_vanished(false)
	animated_sprite.modulate.a = 1.0


# Picks a landing spot around him: not inside a wall, inside the optional
# bounds, and as close as possible to teleport_ideal_distance from the nearest
# player, but never nearer than teleport_safe_distance. Returns null if none fits.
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

		if bounds.size != Vector2.ZERO and not bounds.has_point(spot):
			continue

		# Skip spots that overlap a wall or another body.
		if test_move(Transform2D(0.0, spot), Vector2.ZERO):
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
# ATTACK 2: GREEN FIRE
# =========================================================

func _do_fire(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(attack2_animation)

	fire_cd_left = _cd(fire_cooldown)

	_log("GREEN FIRE")

	await _wait_hit_frame(attack2_hit_frame, id, has_anim)

	if _aborted(id):
		return

	# The fire lands where the player stands right now. It explodes a moment
	# later, so a moving player can dodge it.
	if _is_valid_target(target):
		_launch_fire(target.global_position + fire_effect_offset)

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _launch_fire(world_pos: Vector2) -> void:
	Sfx.play(Sfx.FIRE)
	var fx: AnimatedSprite2D = _spawn_effect(fire_effect_animation, world_pos)

	if fx == null:
		# No effect animation: explode right away.
		_explode_fire(world_pos - fire_effect_offset)
		return

	_watch_fire(fx, world_pos - fire_effect_offset)


# Waits for the explosion frame of the effect, then damages whoever is inside.
func _watch_fire(fx: AnimatedSprite2D, blast_center: Vector2) -> void:
	var last_frame: int = animated_sprite.sprite_frames.get_frame_count(fire_effect_animation) - 1
	var hit_frame: int = clampi(fire_effect_hit_frame, 0, maxi(last_frame, 0))

	while is_instance_valid(fx) and fx.frame < hit_frame:
		await fx.frame_changed

	if dead:
		return

	_explode_fire(blast_center)


func _explode_fire(center: Vector2) -> void:
	Sfx.play(Sfx.FIRE_BURST)
	for victim in _hit_circle(center, fire_radius, attack2_damage):
		StatusEffects.apply_poison(victim, _scaled(fire_poison_damage), fire_poison_interval, fire_poison_duration)


# =========================================================
# SKILL: SKELETON CHANT
# =========================================================

func _do_chant(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(summon_animation)

	chant_cd_left = _cd(chant_cooldown)

	_log("SKELETON CHANT")

	# Alternates between a + shape and an x shape each time.
	chant_start_angle = 0.0 if use_plus_pattern else PI * 0.25
	use_plus_pattern = not use_plus_pattern

	Sfx.play(Sfx.CHANT)
	_spawn_chant_effects()

	await get_tree().create_timer(chant_time).timeout

	_free_chant_fx()

	if _aborted(id):
		return

	_spawn_skeletons()

	# The summon animation loops while chanting; settle back to idle now.
	if has_anim:
		_play_if_not(idle_animation)

	_end_action(id, _cd(action_cooldown))


# Where summons and teleports may land: teleport_bounds if you set it, otherwise
# the BattleRoom he is standing in. Size 0 = no limit.
func _allowed_bounds() -> Rect2:
	if teleport_bounds.size != Vector2.ZERO:
		return teleport_bounds

	for room in get_tree().get_nodes_in_group("battle_rooms"):
		if room.has_method("get_global_rect"):
			var rect: Rect2 = room.get_global_rect()

			if rect.has_point(global_position):
				return rect

	return Rect2()


# A summon spot at the given angle that is always inside the map: it stops
# short of any wall in the way and is kept inside the room bounds.
func _summon_spot(angle: float) -> Vector2:
	var direction: Vector2 = Vector2.from_angle(angle)
	var distance: float = skeleton_spawn_radius

	# Walls (map boundary on layer 1, room walls on layer 5). Bodies of the
	# players are ignored so a player standing there does not block the spot.
	var exclude: Array[RID] = [get_rid()]

	for player in get_tree().get_nodes_in_group("players"):
		if player is CollisionObject2D:
			exclude.append(player.get_rid())

	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + direction * distance, 17)
	query.exclude = exclude

	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)

	if not hit.is_empty():
		distance = maxf(global_position.distance_to(hit["position"]) - 14.0, 0.0)

	var spot: Vector2 = global_position + direction * distance
	var bounds: Rect2 = _allowed_bounds()

	if bounds.size != Vector2.ZERO:
		var inner: Rect2 = bounds.grow(-24.0)
		spot.x = clampf(spot.x, inner.position.x, inner.end.x)
		spot.y = clampf(spot.y, inner.position.y, inner.end.y)

	return spot


func _spawn_skeletons() -> void:
	if skeleton_scene == null:
		return

	_prune_skeletons()

	var start_angle: float = chant_start_angle
	var spawned: int = 0

	for i in skeletons_per_cast:
		if chant_skeletons.size() >= max_skeletons:
			break

		var skeleton = skeleton_scene.instantiate()
		var angle: float = start_angle + TAU * float(i) / float(maxi(skeletons_per_cast, 1))

		# Weaker normally, stronger and bigger while he is enraged. Set before
		# add_child so the skeleton starts with the right health.
		if is_enraged:
			_scale_skeleton(skeleton, enraged_skeleton_health_multiplier, enraged_skeleton_damage_multiplier, enraged_skeleton_scale, false, false)
		else:
			_scale_skeleton(skeleton, skeleton_health_multiplier, skeleton_damage_multiplier, 1.0, false, false)

		get_parent().add_child(skeleton)
		skeleton.global_position = _summon_spot(angle)

		chant_skeletons.append(skeleton)
		spawned += 1

	_log("SKELETONS SUMMONED: %d" % spawned)
	skeletons_summoned.emit(spawned)


func _spawn_chant_effects() -> void:
	_free_chant_fx()

	if summon_effect_at_caster:
		_add_chant_fx(global_position + summon_effect_offset)

	if summon_effect_at_spawn_points:
		for i in skeletons_per_cast:
			var angle: float = chant_start_angle + TAU * float(i) / float(maxi(skeletons_per_cast, 1))
			var spot: Vector2 = _summon_spot(angle)

			_add_chant_fx(spot + summon_effect_spawn_offset)


func _add_chant_fx(world_pos: Vector2) -> void:
	var fx = _spawn_effect(summon_effect_animation, world_pos, true)

	if fx != null:
		chant_fxs.append(fx)


func _free_chant_fx() -> void:
	for fx in chant_fxs:
		if is_instance_valid(fx):
			fx.queue_free()

	chant_fxs.clear()


func _prune_skeletons() -> void:
	var alive: Array = []

	for skeleton in chant_skeletons:
		if is_instance_valid(skeleton) and not skeleton.is_queued_for_deletion() and skeleton.get("dead") != true:
			alive.append(skeleton)

	chant_skeletons = alive


func _alive_skeleton_count() -> int:
	_prune_skeletons()
	return chant_skeletons.size()


# Stronger and bigger skeletons once the Bishop is enraged. New skeletons are
# made that way from the start; the ones already out grow now.
func _buff_existing_skeletons() -> void:
	_prune_skeletons()

	var health_ratio: float = enraged_skeleton_health_multiplier / maxf(skeleton_health_multiplier, 0.01)
	var damage_ratio: float = enraged_skeleton_damage_multiplier / maxf(skeleton_damage_multiplier, 0.01)

	for skeleton in chant_skeletons:
		_scale_skeleton(skeleton, health_ratio, damage_ratio, enraged_skeleton_scale, true, true)


# Multiplies a skeleton's stats. include_health also scales its current health
# (for skeletons that already exist); animate_size grows it smoothly.
func _scale_skeleton(
	skeleton,
	health_factor: float,
	damage_factor: float,
	size_factor: float,
	include_health: bool,
	animate_size: bool
) -> void:
	if not is_instance_valid(skeleton):
		return

	var max_hp = skeleton.get("max_health")

	if max_hp != null:
		skeleton.set("max_health", maxi(1, roundi(float(max_hp) * health_factor)))

	if include_health:
		var current_hp = skeleton.get("health")

		if current_hp != null and int(current_hp) > 0:
			skeleton.set("health", maxi(1, roundi(float(current_hp) * health_factor)))

	for property_name in ["attack_damage", "attack2_damage"]:
		var damage_value = skeleton.get(property_name)

		if damage_value != null:
			skeleton.set(property_name, maxi(1, roundi(float(damage_value) * damage_factor)))

	if size_factor != 1.0:
		# Its reach grows with its body.
		var reach = skeleton.get("attack_range")

		if reach != null:
			skeleton.set("attack_range", float(reach) * size_factor)

		var new_scale: Vector2 = skeleton.scale * size_factor

		if animate_size and skeleton.is_inside_tree():
			skeleton.create_tween().tween_property(skeleton, "scale", new_scale, 0.4)
		else:
			skeleton.scale = new_scale


# =========================================================
# ULTIMATE: DANCE OF THE SHADOW
# =========================================================

func _do_ultimate(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(summon_animation)

	ultimate_cd_left = _cd(ultimate_cooldown)

	_log("DANCE OF THE SHADOW")
	Sfx.play(Sfx.SHADOW_ORBS)
	ultimate_cast.emit()

	_free_chant_fx()
	_add_chant_fx(global_position + summon_effect_offset)

	var orbs := ShadowOrbs.new()
	orbs.boss = self
	orbs.arms = swirl_arms
	orbs.orb_radius = orb_size
	orbs.start_radius = swirl_start_radius
	orbs.max_radius = swirl_max_radius
	orbs.radial_speed = swirl_orb_speed
	orbs.emitter_spin = orb_spin_speed
	orbs.emit_interval = swirl_density
	orbs.emit_duration = swirl_duration
	orbs.windup = swirl_windup
	orbs.hit_interval = orb_hit_interval
	orbs.position = orb_center_offset

	add_child(orbs)
	vortex = orbs

	await orbs.finished

	_free_chant_fx()

	if _aborted(id):
		return

	vortex = null

	if has_anim:
		_play_if_not(idle_animation)

	# He stands still for a moment: the players' window to hit back.
	await get_tree().create_timer(ultimate_recovery_time).timeout

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))
