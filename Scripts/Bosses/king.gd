class_name King
extends Boss

const PhaseFrame = preload("res://Scripts/Systems/boss_phase_frame.gd")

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
# PHASE TWO: THE KING UNBOUND
#   His first death is fake. In a cinematic he sheds his armor and comes back
#   light and fast, with far less health. Ground Slam and God Descent are gone;
#   he now fights like a bolt of lightning:
#
#   Flash Slash   (basic)    A quick two-hit combo, lunging between the hits.
#   Dash Strike              A line on the floor shows his path, then he streaks
#                            along it. Leaves the line as soon as you step off it.
#   Blink Flurry  (skill)    He blinks out and strikes the spots where players
#                            stood, one after another, each faster than the last.
#                            Afterwards he is WINDED: open to extra damage.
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
signal false_death
signal phase_two_started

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
## Wide slash release frame (zero-based animation index).
@export var wide_slash_release_frame: int = 6
## Wide slash damage in hit points.
@export var wide_slash_damage: int = 22
# How far the cone reaches.
@export var wide_slash_range: float = 150.0
# Full width of the cone in degrees.
@export_range(30.0, 360.0) var wide_slash_angle: float = 130.0
## Wide slash cooldown in seconds.
@export var wide_slash_cooldown: float = 2.5
# Where the slash effect appears (facing right, before scaling).
@export var wide_slash_effect_offset: Vector2 = Vector2(46.0, -14.0)
@export var wide_slash_stagger: bool = false

# =========================================================
# GROUND SLAM (skill)
# =========================================================

@export_group("Ground Slam")
## Ground slam contact frame (zero-based animation index).
@export var ground_slam_contact_frame: int = 7
## Ground slam damage in hit points.
@export var ground_slam_damage: int = 16
## Ground slam radius in pixels.
@export var ground_slam_radius: float = 150.0
# He slams when a player is closer than this.
@export var ground_slam_trigger_range: float = 230.0
@export var ground_slam_stagger: bool = true
# Size of the shockwave, cracks and dust (1.0 = their normal size).
@export var ground_slam_effect_scale: float = 1.5
# Shared by Ground Slam and God Descent.
@export var skill_cooldown: float = 20.0
@export_subgroup("Debris")
## Debris count per activation.
@export var debris_count: int = 14
# Seconds over which the debris keeps falling.
@export var debris_duration: float = 2.4
## Debris warning time in seconds.
@export var debris_warning_time: float = 0.8
## Debris fall time in seconds.
@export var debris_fall_time: float = 0.3
## Debris fall height in pixels.
@export var debris_fall_height: float = 260.0
## Debris radius in pixels.
@export var debris_radius: float = 42.0
## Debris damage in hit points.
@export var debris_damage: int = 9
# Share of debris that lands on or beside a player (the rest lands anywhere).
@export_range(0.0, 1.0) var debris_aimed_share: float = 0.55
## Debris aim spread in pixels.
@export var debris_aim_spread: float = 110.0
@export_group("")

# =========================================================
# GOD DESCENT (ultimate)
# =========================================================

@export_group("God Descent")
# He unlocks it below this share of his health.
@export_range(0.05, 1.0) var ultimate_health_ratio: float = 0.5
## God descent launch frame (zero-based animation index).
@export var god_descent_launch_frame: int = 3
## God descent land frame (zero-based animation index).
@export var god_descent_land_frame: int = 8
# Frame of the animation where he is gone (the empty frames 5 and 6).
@export var god_descent_airborne_frame: int = 5
# Seconds he stays in the sky. The ring follows a player until the last part.
@export var god_descent_airborne_time: float = 2.2
# The ring stops following this many seconds before he lands.
@export var god_descent_lock_time: float = 0.6
## God descent fall height in pixels.
@export var god_descent_fall_height: float = 320.0
## God descent damage in hit points.
@export var god_descent_damage: int = 36
## God descent radius in pixels.
@export var god_descent_radius: float = 200.0
@export var god_descent_stagger: bool = true
## God descent effect scale relative to the base size or rate.
@export var god_descent_effect_scale: float = 1.3
@export_group("Phase Two")
@export var phase_two_enabled: bool = true
# His health in phase two. It REPLACES his maximum health (the bar refills,
# but it is a much shorter bar).
@export var phase_two_health: int = 900
## Delay in seconds before the first phase-two wide slash.
@export var phase_two_initial_wide_slash_delay: float = 0.6
## Delay in seconds before the first phase-two dash.
@export var phase_two_initial_dash_delay: float = 1.5
## Delay in seconds before the first phase-two flurry.
@export var phase_two_initial_flurry_delay: float = 4.0
## Phase two move speed in pixels per second.
@export var phase_two_move_speed: float = 175.0
# Speed of every one of his animations (1.0 = normal).
@export_range(1.0, 3.0) var phase_two_animation_speed: float = 1.7
# 1.0 = his normal damage.
@export_range(0.1, 3.0) var phase_two_damage_multiplier: float = 0.8
# Pause between his actions.
@export var flash_action_cooldown: float = 0.8
# Trail he leaves behind while he runs and dashes.
@export var afterimage_color: Color = Color(0.4, 0.9, 1.0, 0.55)
## Afterimage interval in seconds.
@export var afterimage_interval: float = 0.045
@export_subgroup("Armor Shed Look")
# His steel turns to light: these replace the greys of his sprite.
@export var shed_dark: Color = Color(0.05, 0.10, 0.30)
@export var shed_mid: Color = Color(0.10, 0.45, 0.90)
@export var shed_light: Color = Color(0.45, 0.95, 1.0)
@export var shed_bright: Color = Color(0.92, 1.0, 1.0)
## Armor plate count per activation.
@export var armor_plate_count: int = 18

@export_subgroup("Flash Slash")
## Flash slash damage in hit points.
@export var flash_slash_damage: int = 17
## Flash slash range in pixels.
@export var flash_slash_range: float = 125.0
## Flash slash angle in degrees.
@export_range(30.0, 360.0) var flash_slash_angle: float = 120.0
# Slashes in a row (he lunges towards you between them).
@export_range(1, 4) var flash_slash_combo: int = 2
## Flash lunge distance in pixels.
@export var flash_lunge_distance: float = 70.0
## Flash slash cooldown in seconds.
@export var flash_slash_cooldown: float = 1.6

@export_subgroup("Dash Strike")
## Dash damage in hit points.
@export var dash_damage: int = 21
## Dash length in pixels.
@export var dash_length: float = 360.0
## Dash width in pixels.
@export var dash_width: float = 46.0
# Seconds the line shows on the floor before he moves. The warning to dodge.
@export var dash_telegraph_time: float = 0.55
## Dash time in seconds.
@export var dash_time: float = 0.14
# How far ahead of a moving player he aims (seconds of their movement).
@export var dash_lead_time: float = 0.18
# He only dashes when a player is at least this far away.
@export var dash_min_distance: float = 150.0
## Dash cooldown in seconds.
@export var dash_cooldown: float = 3.2
@export var dash_color: Color = Color(0.4, 0.9, 1.0, 1.0)

@export_subgroup("Blink Flurry")
## Flurry count per activation.
@export_range(2, 8) var flurry_count: int = 4
# Radius of every strike (the ring on the floor).
@export var flurry_radius: float = 62.0
## Flurry damage in hit points.
@export var flurry_damage: int = 15
# Seconds the first ring shows before it hits; each next one is quicker.
@export var flurry_first_tell: float = 0.6
## Factor applied to the windup between successive flurry hits.
@export var flurry_tell_decay: float = 0.08
## Flurry min tell in seconds.
@export var flurry_min_tell: float = 0.32
## Flurry cooldown in seconds.
@export var flurry_cooldown: float = 9.0
# After the flurry he is out of breath: extra damage taken for this long.
@export var winded_time: float = 2.4
## Winded damage multiplier. A value of 1 uses the base value.
@export var winded_damage_multiplier: float = 1.5
@export var winded_color: Color = Color(1.0, 0.85, 0.3, 1.0)

@export_subgroup("Cinematic")
@export var cinematic_enabled: bool = true
# Freezes the rest of the game while the cinematic plays.
@export var pause_game_during_cinematic: bool = true
# Speed of the slow motion when he falls (0.2 = five times slower).
@export_range(0.05, 1.0) var slow_motion_speed: float = 0.2
# The camera zooms in by this much (1.6 = 60% closer).
@export var cinematic_zoom_factor: float = 1.82
@export var caption_lines: Array[String] = ["Steel was never what made him a king.", "So the King sets down the weight."]
@export var title_text: String = "THE KING UNBOUND"
@export var title_color: Color = Color(0.5, 0.95, 1.0, 1.0)

@export_subgroup("Music")
# Drop ONE mp3/ogg here. Phase one plays from the start up to the time below
# (and loops). Phase two plays from that time to the end (and loops).
@export var boss_music: AudioStream
# Where phase two begins in the song, in seconds (1:45 = 105).
@export var music_phase_two_start: float = 105.0
# Where phase two jumps back to its start, in seconds. 0 = the end of the song.
@export var music_phase_two_loop_end: float = 0.0
## Music volume db in decibels.
@export_range(-40.0, 6.0) var music_volume_db: float = -6.0
@export var music_bus: StringName = &"Master"
## Music fade in in seconds.
@export var music_fade_in: float = 1.5
## Music fade out in seconds.
@export var music_fade_out: float = 2.5
# Every loop point crossfades over this many seconds, so there is no click or gap.
@export var music_loop_crossfade: float = 1.0
# The jump to phase two is a crossfade of this length.
@export var music_switch_fade: float = 1.4
# How much quieter the music gets during the cinematic (in dB, negative).
@export_range(-60.0, 0.0) var music_cinematic_duck_db: float = -22.0
# Off: the music starts when he first sees a player. On: as soon as he exists.
@export var music_start_on_ready: bool = false
@export var music_loop_phase_one: bool = true
@export_group("")

var phase_two: bool = false
var cinematic_active: bool = false
var winded_left: float = 0.0
var blinking: bool = false
var dash_cd_left: float = 0.0
var flurry_cd_left: float = 0.0

var _winded_total: float = 1.0
var _ghost_cd: float = 0.0
var _debris_generation: int = 0
var _music = null
var _music_started: bool = false
var _music_switched: bool = false
var _indicator = null
var _flash_material: ShaderMaterial = null
var _base_damage_multiplier: float = 1.0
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

# A piece of his armor flying off. Keeps moving while the game is paused.
class ArmorPlate extends Node2D:
	var velocity: Vector2 = Vector2.ZERO
	var spin: float = 0.0
	var size: Vector2 = Vector2(6.0, 4.0)
	var color: Color = Color(0.27, 0.27, 0.31)
	var edge: Color = Color(0.07, 0.07, 0.1)
	var ground_y: float = 0.0
	var life: float = 2.4
	var _time: float = 0.0
	var _landed: bool = false
	var _bounces: int = 0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		z_index = 4

	func _process(delta: float) -> void:
		_time += delta

		if not _landed:
			velocity.y += 900.0 * delta
			global_position += velocity * delta
			rotation += spin * delta

			if global_position.y >= ground_y and velocity.y > 0.0:
				global_position.y = ground_y

				if _bounces < 2:
					velocity.y *= -0.35
					velocity.x *= 0.55
					spin *= 0.5
					_bounces += 1
				else:
					_landed = true

		if _time > life - 0.7:
			modulate.a = clampf((life - _time) / 0.7, 0.0, 1.0)

		if _time >= life:
			queue_free()

	func _draw() -> void:
		draw_rect(Rect2(-size * 0.5, size), edge)
		draw_rect(Rect2(-size * 0.5 + Vector2.ONE, size - Vector2(2.0, 2.0)), color)


# Lines bursting out from a point (the moment the armor breaks).
class SpeedLines extends Node2D:
	var life: float = 0.7
	var color: Color = Color(0.6, 0.95, 1.0)
	var count: int = 26
	var _time: float = 0.0
	var _angles: Array = []
	var _lengths: Array = []
	var _starts: Array = []

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		z_index = 50

		for i in count:
			_angles.append(randf() * TAU)
			_lengths.append(randf_range(30.0, 110.0))
			_starts.append(randf_range(10.0, 40.0))

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

		if _time >= life:
			queue_free()

	func _draw() -> void:
		var k: float = clampf(_time / life, 0.0, 1.0)

		for i in count:
			var direction: Vector2 = Vector2.from_angle(_angles[i])
			var from_r: float = _starts[i] + k * 220.0
			var to_r: float = from_r + _lengths[i] * (1.0 - k)
			draw_line(direction * from_r, direction * to_r, Color(color.r, color.g, color.b, 1.0 - k), 2.0)


# A lightning bolt from the sky to a point.
class Bolt extends Node2D:
	var life: float = 0.28
	var height: float = 260.0
	var color: Color = Color(0.5, 0.95, 1.0)
	var _time: float = 0.0
	var _points: PackedVector2Array = PackedVector2Array()

	func _ready() -> void:
		z_index = 60
		var steps: int = 9

		for i in steps + 1:
			var y: float = -height * (1.0 - float(i) / float(steps))
			var x: float = 0.0 if i == steps else randf_range(-16.0, 16.0)
			_points.append(Vector2(x, y))

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

		if _time >= life:
			queue_free()

	func _draw() -> void:
		var fade: float = clampf(1.0 - _time / life, 0.0, 1.0)
		draw_polyline(_points, Color(color.r, color.g, color.b, 0.5 * fade), 9.0)
		draw_polyline(_points, Color(1.0, 1.0, 1.0, fade), 3.0)


# The floor line that shows where the Dash Strike will go.
class DashWarning extends Node2D:
	var direction: Vector2 = Vector2.RIGHT
	var length: float = 360.0
	var width: float = 46.0
	var time: float = 0.55
	var color: Color = Color(0.4, 0.9, 1.0)
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

		if _t >= time + 0.05:
			queue_free()

	func _draw() -> void:
		var k: float = clampf(_t / maxf(time, 0.05), 0.0, 1.0)
		var along: Vector2 = direction * length
		var side: Vector2 = Vector2(-direction.y, direction.x) * width * 0.5
		var pulse: float = 0.5 + 0.5 * sin(_t * 30.0)

		draw_colored_polygon(PackedVector2Array([side, along + side, along - side, -side]), Color(color.r, color.g, color.b, 0.08 + 0.10 * k))

		# The fill grows along the line: when it reaches the end, he goes.
		var filled: Vector2 = along * k
		draw_colored_polygon(PackedVector2Array([side, filled + side, filled - side, -side]), Color(color.r, color.g, color.b, 0.35))

		var edge_color := Color(1.0, 1.0, 1.0, 0.45 + 0.4 * pulse) if k > 0.7 else Color(color.r, color.g, color.b, 0.8)
		draw_polyline(PackedVector2Array([side, along + side, along - side, -side, side]), edge_color, 1.5)


# The ring that shows where a Blink Flurry strike will land.
class StrikeRing extends Node2D:
	var radius: float = 62.0
	var time: float = 0.5
	var color: Color = Color(0.4, 0.9, 1.0)
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

		if _t >= time + 0.05:
			queue_free()

	func _draw() -> void:
		var k: float = clampf(_t / maxf(time, 0.05), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_t * 28.0)

		draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.06 + 0.18 * k))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.85), 2.0)

		# The inner ring closes in. When it meets the edge, the strike lands.
		draw_arc(Vector2.ZERO, radius * (1.0 - k), 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.5 + 0.4 * pulse), 2.0)
		draw_line(Vector2(-radius, 0.0), Vector2(radius, 0.0), Color(1.0, 1.0, 1.0, 0.18), 1.0)
		draw_line(Vector2(0.0, -radius), Vector2(0.0, radius), Color(1.0, 1.0, 1.0, 0.18), 1.0)


# Shows the WINDED state above his head: a ring, an arrow and a timer bar.
class WindedIndicator extends Node2D:
	var king = null

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(king) or king.dead or king.cinematic_active or king.winded_left <= 0.0:
			return

		var t: float = Time.get_ticks_msec() / 1000.0
		var gold: Color = king.winded_color
		var center := Vector2(0.0, -14.0)
		var pulse: float = 0.5 + 0.5 * sin(t * 10.0)

		draw_arc(center, 19.0 + pulse * 2.0, 0.0, TAU, 32, Color(gold.r, gold.g, gold.b, 0.5 + 0.4 * pulse), 1.5)

		var tip := Vector2(0.0, -37.0 + sin(t * 8.0) * 2.0)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-6.0, -9.0), tip + Vector2(6.0, -9.0), tip]), gold)
		draw_rect(Rect2(tip + Vector2(-2.0, -17.0), Vector2(4.0, 8.0)), gold)

		var ratio: float = clampf(king.winded_left / maxf(king._winded_total, 0.1), 0.0, 1.0)
		draw_rect(Rect2(Vector2(-14.0, -58.0), Vector2(28.0, 3.0)), Color(0.0, 0.0, 0.0, 0.6))
		draw_rect(Rect2(Vector2(-14.0, -58.0), Vector2(28.0 * ratio, 3.0)), gold)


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

# Balance: multiplies the Inspector values when the boss spawns.
@export_range(0.1, 2.0) var boss_hp_scale: float = 0.8


func _on_ready() -> void:
	super._on_ready()
	max_health = maxi(1, roundi(float(max_health) * boss_hp_scale))
	health = max_health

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
	_base_damage_multiplier = damage_multiplier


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
	_music_stop()
	blinking = false
	animated_sprite.visible = true
	animated_sprite.speed_scale = 1.0
	winded_left = 0.0

	if is_instance_valid(_indicator):
		_indicator.queue_free()

	if is_instance_valid(_enrage_sprite):
		_enrage_sprite.queue_free()


# Every cooldown goes through here, so the enrage shortens all of them.
func _cd(seconds: float) -> float:
	return seconds * cooldown_multiplier * _enrage_cd_scale()


func _on_enrage() -> void:
	if cinematic_enabled and not cinematic_active:
		PhaseFrame.accent_move(self, global_position, enrage_aura_color)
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


# Damage rules: none while he is in the air, blinking or in the cinematic;
# extra while he is winded; and his first death is not a real one.
func take_damage(damage: int, do_stagger: bool = false) -> void:
	if invulnerable or dead or cinematic_active or damage <= 0:
		return

	if winded_left > 0.0:
		damage = roundi(float(damage) * winded_damage_multiplier)

	# The killing blow of phase one: he falls, sheds his armor, and rises.
	if phase_two_enabled and not phase_two and damage >= health:
		damage = health - 1

		if damage > 0:
			# The fall must not set off the enrage: it would flash red mid-cinematic.
			var rage: bool = enrage_enabled
			enrage_enabled = false
			super.take_damage(damage, false)
			enrage_enabled = rage

		_begin_false_death()
		return

	super.take_damage(damage, do_stagger)


# =========================================================
# MAIN LOOP
# =========================================================

func _physics_process(delta: float) -> void:
	_update_freeze(delta)

	# The boss theme starts when he first notices a player.
	if not _music_started and not dead and boss_music != null:
		if music_start_on_ready or find_nearest_target() != null:
			_start_music()

	attack_cd_left = maxf(attack_cd_left - delta, 0.0)
	wide_slash_cd_left = maxf(wide_slash_cd_left - delta, 0.0)
	skill_cd_left = maxf(skill_cd_left - delta, 0.0)
	dash_cd_left = maxf(dash_cd_left - delta, 0.0)
	flurry_cd_left = maxf(flurry_cd_left - delta, 0.0)
	_ghost_cd = maxf(_ghost_cd - delta, 0.0)

	if winded_left > 0.0 and not cinematic_active:
		winded_left = maxf(winded_left - delta, 0.0)

		if winded_left <= 0.0:
			animated_sprite.self_modulate = Color.WHITE

	velocity = Vector2.ZERO

	if dead or cinematic_active:
		return

	if frozen or attacking or hurt:
		return

	var target: Node2D = find_nearest_target()

	if target == null:
		_play_if_not(idle_animation)
		return

	_face(target.global_position.x)

	var distance: float = global_position.distance_to(target.global_position)

	if phase_two:
		_flash_ai(target, distance)
		return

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

	Sfx.play(Sfx.BLADE_WAVE)
	_slash_cone()

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _slash_cone(reach: float = -1.0, angle_degrees: float = -1.0, damage: int = -1) -> void:
	if reach < 0.0:
		reach = wide_slash_range

	if angle_degrees < 0.0:
		angle_degrees = wide_slash_angle

	if damage < 0:
		damage = wide_slash_damage

	var facing: float = _facing_x()
	var scale_factor: Vector2 = animated_sprite.global_scale
	var offset := Vector2(wide_slash_effect_offset.x * facing, wide_slash_effect_offset.y) * scale_factor
	var fx: AnimatedSprite2D = _fx(wide_slash_effect_animation, global_position + offset)

	if fx != null and facing < 0.0:
		fx.flip_h = true

	var forward := Vector2(facing, 0.0)
	var origin: Vector2 = global_position + Vector2(0.0, -14.0 * scale_factor.y)
	var half_angle: float = deg_to_rad(angle_degrees * 0.5)

	for victim in _all_targets():
		var offset_to: Vector2 = victim.global_position - origin

		if offset_to.length() > reach + target_hit_slack:
			continue

		# Right on top of him counts as in front.
		if offset_to.length() > 24.0 and absf(forward.angle_to(offset_to)) > half_angle:
			continue

		_hurt(victim, damage, wide_slash_stagger)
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
	Sfx.play(Sfx.IMPACT)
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
	var generation: int = _debris_generation

	for i in debris_count:
		if dead or generation != _debris_generation:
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
	Sfx.play(Sfx.ROCKFALL, 1.2, -17.0)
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
	Sfx.play(Sfx.WAR_CRY, 0.65)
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

	Sfx.play(Sfx.IMPACT, 0.8)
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
# PHASE TWO: FLASH AI
# =========================================================

func _flash_ai(target: Node2D, distance: float) -> void:
	# Winded: he stands there, out of breath. This is the moment to hit him.
	if winded_left > 0.0:
		_play_if_not(idle_animation)
		return

	if attack_cd_left <= 0.0:
		# 1) Blink Flurry (the skill).
		if flurry_cd_left <= 0.0 and distance <= flurry_trigger_distance():
			_do_blink_flurry(target)
			return

		# 2) Dash Strike, when a player is far enough to make it worth a run.
		if dash_cd_left <= 0.0 and distance >= dash_min_distance and distance <= dash_length + 60.0:
			_do_dash_strike(target)
			return

		# 3) Flash Slash, when close.
		if wide_slash_cd_left <= 0.0 and distance <= flash_slash_range * 0.9:
			_do_flash_slash(target)
			return

	# 4) Run at the nearest player, leaving a trail.
	if distance > flash_slash_range * 0.7:
		move_toward_position(target.global_position, move_speed)
		_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)
		_trail()
	else:
		_play_if_not(idle_animation)


# The Blink Flurry can start from anywhere on the field.
func flurry_trigger_distance() -> float:
	return 900.0


# A fading copy of his current frame, in the glowing phase-two colours.
func _ghost(tint: Color, fade_time: float) -> void:
	var parent_node: Node = get_parent()

	if parent_node == null or not _has_animation(animated_sprite.animation):
		return

	var texture: Texture2D = animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame)

	if texture == null:
		return

	var ghost := Sprite2D.new()
	ghost.texture = texture
	ghost.centered = animated_sprite.centered
	ghost.offset = animated_sprite.offset
	ghost.flip_h = animated_sprite.flip_h
	ghost.modulate = tint
	ghost.z_index = -1

	if phase_two and _flash_material != null:
		ghost.material = _flash_material

	parent_node.add_child(ghost)
	ghost.global_position = animated_sprite.global_position
	ghost.global_scale = animated_sprite.global_scale

	var fade: Tween = ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, maxf(fade_time, 0.05))
	fade.tween_callback(ghost.queue_free)


func _trail() -> void:
	if _ghost_cd > 0.0:
		return

	_ghost_cd = afterimage_interval
	_ghost(afterimage_color, 0.32)


# =========================================================
# FLASH SLASH
# =========================================================

func _do_flash_slash(target) -> void:
	var id: int = _begin_action(target)

	wide_slash_cd_left = _cd(flash_slash_cooldown)

	_log("FLASH SLASH")

	for i in flash_slash_combo:
		if _aborted(id):
			return

		if _is_valid_target(target):
			_face(target.global_position.x)

		var has_anim: bool = _start_anim(wide_slash_animation)

		await _wait_hit_frame(wide_slash_release_frame, id, has_anim)

		if _aborted(id):
			return

		Sfx.play(Sfx.SLASH, 1.3)
		_slash_cone(flash_slash_range, flash_slash_angle, flash_slash_damage)

		await _wait_anim_end(has_anim)

		if _aborted(id):
			return

		if i < flash_slash_combo - 1:
			await _lunge(target, id)

	_end_action(id, _cd(flash_action_cooldown))


# A very quick step towards a player, between the hits of a combo.
func _lunge(target, id: int) -> void:
	if not _is_valid_target(target):
		return

	var from: Vector2 = global_position
	var gap: float = from.distance_to(target.global_position) - 36.0
	var travel: float = minf(flash_lunge_distance, gap)

	if travel <= 4.0:
		return

	var to: Vector2 = _clamp_to_arena(_clip_to_walls(from, from + from.direction_to(target.global_position) * travel))
	var elapsed: float = 0.0
	Sfx.play(Sfx.DASH)
	var duration: float = 0.08

	_ghost(afterimage_color, 0.3)

	while elapsed < duration:
		await get_tree().physics_frame

		if _aborted(id):
			return

		elapsed += get_physics_process_delta_time()
		global_position = from.lerp(to, minf(elapsed / duration, 1.0))

	_ghost(afterimage_color, 0.3)


# =========================================================
# DASH STRIKE
# =========================================================

func _do_dash_strike(target) -> void:
	var id: int = _begin_action(target)

	dash_cd_left = _cd(dash_cooldown)

	_log("DASH STRIKE")

	var start: Vector2 = global_position
	var aim: Vector2 = target.global_position

	# Aims a little ahead of a player who is running.
	if target is CharacterBody2D:
		aim += (target as CharacterBody2D).velocity * dash_lead_time

	var direction: Vector2 = start.direction_to(aim)

	if direction == Vector2.ZERO:
		direction = Vector2(_facing_x(), 0.0)

	var end: Vector2 = _clamp_to_arena(_clip_to_walls(start, start + direction * dash_length))
	var length: float = start.distance_to(end)

	_face(start.x + direction.x * 100.0)
	_play_if_not(idle_animation)

	var warning := DashWarning.new()
	warning.direction = direction
	warning.length = length
	warning.width = dash_width
	warning.time = dash_telegraph_time
	warning.color = dash_color
	get_parent().add_child(warning)
	warning.global_position = start

	# He crouches with sparks while the line fills.
	animated_sprite.self_modulate = Color(1.6, 1.8, 2.0)

	await get_tree().create_timer(dash_telegraph_time).timeout

	animated_sprite.self_modulate = Color.WHITE

	if _aborted(id):
		if is_instance_valid(warning):
			warning.queue_free()

		return

	# The dash: a streak along the line, hitting everyone in the corridor.
	var elapsed: float = 0.0
	var previous: Vector2 = start
	var already_hit: Array = []

	_play_if_not(walk_animation if _has_animation(walk_animation) else idle_animation)
	_spawn_bolt(start)

	while elapsed < dash_time:
		await get_tree().physics_frame

		if _aborted(id):
			return

		elapsed += get_physics_process_delta_time()

		var k: float = minf(elapsed / dash_time, 1.0)
		var eased: float = 1.0 - (1.0 - k) * (1.0 - k)

		global_position = start.lerp(end, eased)
		_ghost(afterimage_color, 0.35)

		for victim in _all_targets():
			if already_hit.has(victim):
				continue

			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(victim.global_position, previous, global_position)

			if closest.distance_to(victim.global_position) <= dash_width * 0.5 + target_hit_slack:
				already_hit.append(victim)
				_hurt(victim, dash_damage, true)
				_fx(slash_impact_animation, victim.global_position + Vector2(0.0, -12.0))

		previous = global_position

	_fx(wide_slash_effect_animation, global_position + Vector2(_facing_x() * 20.0, -14.0))
	_spawn_bolt(end)

	_end_action(id, _cd(flash_action_cooldown))


# =========================================================
# BLINK FLURRY
# =========================================================

func _do_blink_flurry(target) -> void:
	var id: int = _begin_action(target)

	flurry_cd_left = _cd(flurry_cooldown)

	_log("BLINK FLURRY")

	var players: Array = _player_targets()
	var first: int = maxi(players.find(target), 0)

	_spawn_bolt(global_position)
	_ghost(afterimage_color, 0.5)
	_set_blink(true)

	var last_position: Vector2 = global_position

	for step in flurry_count:
		var living: Array = _player_targets()

		if living.is_empty():
			break

		var victim: Node2D = living[(first + step) % living.size()]
		var spot: Vector2 = _clamp_to_arena(victim.global_position, 20.0)
		var tell: float = maxf(flurry_first_tell - flurry_tell_decay * float(step), flurry_min_tell)

		var ring := StrikeRing.new()
		ring.radius = flurry_radius
		ring.time = tell
		ring.color = dash_color
		get_parent().add_child(ring)
		ring.global_position = spot

		await get_tree().create_timer(tell).timeout

		if _aborted(id):
			_set_blink(false)

			if is_instance_valid(ring):
				ring.queue_free()

			return

		# He appears at the edge of the ring, coming from where he was.
		var from_direction: Vector2 = spot.direction_to(last_position)

		if from_direction == Vector2.ZERO:
			from_direction = Vector2.LEFT

		Sfx.play(Sfx.BLINK)
		global_position = _clamp_to_arena(spot + from_direction * flurry_radius * 0.55, 20.0)
		last_position = global_position
		_face(spot.x)

		_set_blink(false)
		_spawn_bolt(spot)
		_fx(wide_slash_effect_animation, global_position + Vector2(_facing_x() * 30.0, -14.0))
		_fx(slash_impact_animation, spot + Vector2(0.0, -10.0), 1.4)
		_hit_circle(spot, flurry_radius, flurry_damage, true)
		_ghost(afterimage_color, 0.4)

		# One beat, then gone again (not after the last strike).
		if step < flurry_count - 1:
			await get_tree().create_timer(0.1).timeout

			if _aborted(id):
				return

			_ghost(afterimage_color, 0.4)
			_set_blink(true)

	_set_blink(false)
	_play_if_not(idle_animation)

	# Out of breath: the reward for dodging the whole flurry.
	_become_winded(winded_time)

	_end_action(id, _cd(flash_action_cooldown))


func _set_blink(on: bool) -> void:
	blinking = on
	invulnerable = on
	animated_sprite.visible = not on
	collision_shape.set_deferred("disabled", on)


func _become_winded(seconds: float) -> void:
	winded_left = seconds
	_winded_total = maxf(seconds, 0.1)
	animated_sprite.self_modulate = Color(1.0, 0.95, 0.8)
	_float_text("WINDED!", winded_color)


func _spawn_bolt(world_pos: Vector2) -> void:
	Sfx.play(Sfx.BOLT)
	var bolt := Bolt.new()
	bolt.color = afterimage_color
	get_parent().add_child(bolt)
	bolt.global_position = world_pos


# Where a straight line from 'from' to 'to' first meets a wall (stops a little short).
func _clip_to_walls(from: Vector2, to: Vector2) -> Vector2:
	var exclude: Array[RID] = [get_rid()]

	for player in get_tree().get_nodes_in_group("players"):
		if player is CollisionObject2D:
			exclude.append(player.get_rid())

	var query := PhysicsRayQueryParameters2D.create(from, to, 17)
	query.exclude = exclude

	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		return to

	return hit["position"] - from.direction_to(to) * 14.0


func _float_text(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 16)
	label.position = Vector2(-34.0, -92.0)
	label.z_index = 100
	add_child(label)

	var rise: Tween = label.create_tween()
	rise.set_parallel(true)
	rise.tween_property(label, "position:y", label.position.y - 26.0, 1.4)
	rise.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.7)
	rise.chain().tween_callback(label.queue_free)


# =========================================================
# FALSE DEATH + CINEMATIC
# =========================================================

func _begin_false_death() -> void:
	if cinematic_active:
		return

	PhaseFrame.finish_accent(self)
	cinematic_active = true

	# Cancels everything he was doing.
	var id: int = _begin_action(null)
	_end_descent_state()
	_set_blink(false)
	_debris_generation += 1
	animated_sprite.speed_scale = 1.0
	animated_sprite.self_modulate = Color.WHITE
	winded_left = 0.0
	_clear_hazards()

	_log("FALSE DEATH")
	false_death.emit()
	_music_duck()

	if cinematic_enabled:
		await _play_cinematic()
	else:
		if _has_animation(death_animation):
			animated_sprite.play(death_animation)
			await animated_sprite.animation_finished

		_shed_armor(false)
		await get_tree().create_timer(0.6).timeout

	if dead or not is_inside_tree():
		return

	_enter_phase_two(id)


# Removes everything left on the field by his phase-one attacks.
func _clear_hazards() -> void:
	for node in get_parent().get_children():
		if node is Debris or node is DashWarning or node is StrikeRing or node is Bolt:
			node.queue_free()


func _play_cinematic() -> void:
	var cine := BossCinematic.new()
	cine.title_color = title_color
	add_child(cine)

	var focus: Vector2 = global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale
	var old_process_mode: Node.ProcessMode = process_mode

	# 1) The killing blow, in slow motion.
	if _has_animation(death_animation):
		animated_sprite.play(death_animation)

	Engine.time_scale = slow_motion_speed
	await cine.wait(0.9)
	Engine.time_scale = 1.0

	if not is_inside_tree():
		cine.queue_free()
		return

	if animated_sprite.is_playing() and animated_sprite.animation == death_animation:
		await animated_sprite.animation_finished

	# 2) The world holds its breath: bars close in and the camera comes to him.
	process_mode = Node.PROCESS_MODE_ALWAYS

	if pause_game_during_cinematic:
		get_tree().paused = true

	cine.creep_camera(focus, cinematic_zoom_factor, 1.3)
	await cine.bars_in(0.7)
	await cine.wait(0.5)

	# 3) The lines.
	for line in caption_lines:
		await cine.caption(line)

	# 4) He gets up (the fall played backwards), armor trembling...
	cine.shake(2.2, 1.3)

	if _has_animation(death_animation):
		animated_sprite.play_backwards(death_animation)

		if animated_sprite.is_playing():
			await animated_sprite.animation_finished

	await cine.wait(0.45)

	# 5) ...and the armor bursts off him.
	cine.flash(0.42, 0.16, 0.65, Color(0.85, 0.97, 1.0))
	cine.shake(4.5, 0.65)
	_music_phase_two()
	_shed_armor(true)

	animated_sprite.speed_scale = phase_two_animation_speed
	_play_if_not(idle_animation)

	await cine.wait(1.0)

	# A flicker of speed before the title: three quick afterimage pulses.
	for i in 3:
		_ghost(afterimage_color, 0.45)
		await cine.wait(0.09)

	await cine.title(title_text, 1.7)

	# 6) Back to the fight.
	await cine.finish()

	get_tree().paused = false
	process_mode = old_process_mode


# The armor breaks off in pieces, and what is left glows.
func _shed_armor(with_effects: bool) -> void:
	var scale_factor: Vector2 = animated_sprite.global_scale
	var center: Vector2 = global_position + Vector2(0.0, -14.0) * scale_factor
	var steel: Array = [Color(0.27, 0.27, 0.31), Color(0.47, 0.47, 0.51), Color(0.14, 0.14, 0.18), Color(0.72, 0.6, 0.33)]

	for i in armor_plate_count:
		var plate := ArmorPlate.new()
		get_parent().add_child(plate)
		plate.global_position = center + Vector2(randf_range(-9.0, 9.0), randf_range(-16.0, 10.0)) * scale_factor
		plate.global_scale = scale_factor
		plate.velocity = Vector2.from_angle(randf_range(-PI * 0.95, -PI * 0.05)) * randf_range(170.0, 430.0)
		plate.spin = randf_range(-14.0, 14.0)
		plate.size = Vector2(randf_range(3.0, 8.0), randf_range(2.0, 5.0))
		plate.color = steel[randi() % steel.size()]
		plate.ground_y = global_position.y + randf_range(-6.0, 12.0)

	if with_effects:
		var lines := SpeedLines.new()
		lines.color = afterimage_color
		get_parent().add_child(lines)
		lines.global_position = center

		_fx_always(descent_shockwave_animation, global_position + Vector2(0.0, 2.0), 1.3)
		_fx_always(descent_dust_animation, global_position + Vector2(0.0, 2.0), 1.2)
		_fx_always(descent_landing_animation, center, 1.0)

	_apply_flash_look(0.5 if with_effects else 0.01)


# An effect that keeps playing while the game is paused.
func _fx_always(anim_name: StringName, world_pos: Vector2, size_factor: float = 1.0) -> void:
	var fx: AnimatedSprite2D = _fx(anim_name, world_pos, size_factor)

	if fx != null:
		fx.process_mode = Node.PROCESS_MODE_ALWAYS
		fx.modulate = Color(0.55, 0.95, 1.3)


# His steel turns to light: a shader swaps the greys of his sprite for glowing blues.
func _apply_flash_look(seconds: float) -> void:
	if _flash_material == null:
		var shader := Shader.new()
		shader.code = FLASH_SHADER_CODE
		_flash_material = ShaderMaterial.new()
		_flash_material.shader = shader

	_flash_material.set_shader_parameter("dark_color", Vector3(shed_dark.r, shed_dark.g, shed_dark.b))
	_flash_material.set_shader_parameter("mid_color", Vector3(shed_mid.r, shed_mid.g, shed_mid.b))
	_flash_material.set_shader_parameter("light_color", Vector3(shed_light.r, shed_light.g, shed_light.b))
	_flash_material.set_shader_parameter("bright_color", Vector3(shed_bright.r, shed_bright.g, shed_bright.b))
	_flash_material.set_shader_parameter("amount", 0.0)
	_flash_material.set_shader_parameter("glow", 0.0)
	animated_sprite.material = _flash_material

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_method(func(v: float) -> void: _flash_material.set_shader_parameter("amount", v), 0.0, 1.0, seconds)
	tween.tween_method(func(v: float) -> void: _flash_material.set_shader_parameter("glow", v), 0.0, 1.0, seconds * 2.0)


const FLASH_SHADER_CODE: String = """
shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dark_color = vec3(0.05, 0.10, 0.30);
uniform vec3 mid_color = vec3(0.10, 0.45, 0.90);
uniform vec3 light_color = vec3(0.45, 0.95, 1.0);
uniform vec3 bright_color = vec3(0.92, 1.0, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float high = max(max(tex.r, tex.g), tex.b);
	float low = min(min(tex.r, tex.g), tex.b);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 shifted = tex.rgb;

	if (high - low < 0.14) {
		// Grey: his steel and his sword.
		if (lum >= 0.36 && lum < 0.55) {
			shifted = light_color;
		} else if (lum >= 0.55) {
			shifted = bright_color;
		} else if (lum >= 0.2) {
			shifted = mid_color;
		} else if (lum >= 0.10) {
			shifted = dark_color;
		}
	} else {
		// Gold and the red cape: a little brighter.
		shifted = min(tex.rgb * 1.2, vec3(1.0));
	}

	float pulse = 0.5 + 0.5 * sin(TIME * 16.0);
	shifted += light_color * glow * pulse * 0.22 * step(0.10, lum);

	vec3 gain = mix(vec3(1.0), shifted / max(tex.rgb, vec3(0.02)), amount);
	COLOR.rgb *= gain;
}
"""


func _enter_phase_two(id: int) -> void:
	phase_two = true
	cinematic_active = false

	# His health is REPLACED by the smaller phase-two amount.
	max_health = roundi(float(phase_two_health) * boss_party_multiplier)
	health = max_health

	move_speed = phase_two_move_speed
	damage_multiplier = _base_damage_multiplier * phase_two_damage_multiplier
	animated_sprite.speed_scale = phase_two_animation_speed
	animated_sprite.self_modulate = Color.WHITE
	animated_sprite.visible = true

	# A fresh start: the phase-one rage is gone (it can trigger again).
	if is_instance_valid(_enrage_aura):
		_enrage_aura.queue_free()

	_enrage_aura = null

	if is_instance_valid(_enrage_sprite):
		_enrage_sprite.queue_free()

	_enrage_sprite = null
	is_enraged = false
	base_modulate = Color.WHITE
	_refresh_color()

	wide_slash_cd_left = phase_two_initial_wide_slash_delay
	dash_cd_left = phase_two_initial_dash_delay
	flurry_cd_left = phase_two_initial_flurry_delay
	skill_cd_left = 0.0

	if not is_instance_valid(_indicator):
		var indicator := WindedIndicator.new()
		indicator.king = self
		indicator.z_index = 5
		add_child(indicator)
		_indicator = indicator

	_end_action(id, 0.9)

	_music_phase_two()

	_log("PHASE TWO | HP: %d/%d | SPEED: %.0f" % [health, max_health, move_speed])
	Sfx.play(Sfx.WARNING, 0.8)
	phase_two_started.emit()


# =========================================================
# MUSIC
# =========================================================

func _start_music(intro: BossMusicPlayer = null) -> void:
	if _music_started:
		return
	_music_started = true
	if is_instance_valid(intro) and intro.stream == boss_music:
		intro.continue_into_combat(music_bus, music_volume_db, music_loop_crossfade, music_phase_two_start, music_loop_phase_one)
		intro.phase_two_end = music_phase_two_loop_end
		_music = intro
		return
	if is_instance_valid(intro):
		intro.stop(0.2)

	if boss_music == null:
		return

	var player := BossMusicPlayer.new()
	player.name = "KingMusic"
	get_tree().root.add_child(player)
	player.setup(boss_music, music_bus, music_volume_db, music_phase_two_start, music_phase_two_loop_end)
	player.loop_phase_one = music_loop_phase_one
	player.loop_crossfade = music_loop_crossfade
	player.start(music_fade_in)
	_music = player

	if phase_two:
		_music_phase_two()


# The music dips while he falls and the camera closes in.
func _music_duck() -> void:
	if is_instance_valid(_music):
		_music.duck(music_cinematic_duck_db, 0.7)


# Crossfades the song into its second part.
func _music_phase_two() -> void:
	if _music_switched:
		return

	_music_switched = true

	if is_instance_valid(_music):
		_music.go_phase_two(music_switch_fade)


func _music_stop() -> void:
	if is_instance_valid(_music):
		_music.stop(music_fade_out)

	_music = null


func _exit_tree() -> void:
	# Removed mid-fight (room reset, scene change): don't leave the song playing,
	# the game paused or time slowed.
	if not dead:
		_music_stop()

	if cinematic_active:
		Engine.time_scale = 1.0

		if is_inside_tree():
			get_tree().paused = false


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
