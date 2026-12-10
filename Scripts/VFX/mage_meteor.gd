class_name MageMeteor
extends Node2D

# The mage's attack3: a giant meteor. A warning circle shows on the ground, the
# meteor falls, crushes every enemy in a big circle, burns them, and leaves
# burning ground that keeps burning enemies for a few seconds.
#
# Uses the Queen's meteor art (Assets/Bosses/Queen/), scaled up. Every number
# below can be changed on the scene in the Inspector.

# =========================================================
# SETTINGS
# =========================================================

## Damage in hit points.
@export var damage: int = 60
# How big the meteor, the explosion and the fire look. The Queen's is 2.
@export var visual_scale: float = 4.0
# Seconds of warning circle before the meteor falls.
@export var warning_time: float = 0.8
## Fall time in seconds.
@export var fall_time: float = 0.5
# Where the meteor comes from, relative to where it lands.
@export var fall_offset: Vector2 = Vector2(-320.0, -320.0)

@export_group("Impact")
# Everything this close to the landing spot is hit.
@export var impact_radius: float = 150.0
# Extra pixels around each enemy so big sprites are not missed.
@export var enemy_slack: float = 16.0
## Burn damage in hit points.
@export var burn_damage: int = 6
## Burn interval in seconds.
@export var burn_interval: float = 0.5
## Burn duration in seconds.
@export var burn_duration: float = 3.0

@export_group("Burning Ground")
@export var leave_burning_ground: bool = true
## Burning ground radius in pixels.
@export var burning_ground_radius: float = 110.0
## Burning ground duration in seconds.
@export var burning_ground_duration: float = 4.0
## Burning ground tick in seconds.
@export var burning_ground_tick: float = 0.5

@export_group("Look")
@export var warning_color: Color = Color(1.0, 0.3, 0.1, 1.0)
@export var rock_animation: StringName = &"meteor"
@export var impact_animation: StringName = &"impact"
@export var ground_animation: StringName = &"ground"
@export_group("")

enum Phase { WARNING, FALLING, BURNING, DONE }

var direction: Vector2 = Vector2.RIGHT
var target: Node2D = null

var _phase: Phase = Phase.WARNING
var _time: float = 0.0
var _burn_time: float = 0.0
var _tick_left: float = 0.0
var _ground: AnimatedSprite2D = null

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


# Same calls the other mage projectiles use.
func setup(new_direction: Vector2, new_damage: int) -> void:
	direction = new_direction
	damage = new_damage


func set_target(new_target: Node2D) -> void:
	target = new_target


func _ready() -> void:
	z_index = -1

	var frames: SpriteFrames = animated_sprite.sprite_frames
	frames.set_animation_loop(rock_animation, true)
	frames.set_animation_loop(impact_animation, false)
	frames.set_animation_loop(ground_animation, true)

	# This sprite is the falling rock.
	animated_sprite.animation = rock_animation
	animated_sprite.scale = Vector2.ONE * visual_scale
	animated_sprite.position = fall_offset
	animated_sprite.z_index = 61
	animated_sprite.visible = false
	animated_sprite.play(rock_animation)


func _process(delta: float) -> void:
	match _phase:
		Phase.WARNING:
			_time += delta
			queue_redraw()

			if _time >= warning_time:
				_phase = Phase.FALLING
				_time = 0.0
				animated_sprite.visible = true

		Phase.FALLING:
			_time += delta
			var k: float = clampf(_time / maxf(fall_time, 0.05), 0.0, 1.0)
			animated_sprite.position = fall_offset * (1.0 - k * k)

			if k >= 1.0:
				_land()

		Phase.BURNING:
			_burn_time += delta

			if _burn_time >= burning_ground_duration:
				queue_free()
				return

			# Fade out during the last second.
			if is_instance_valid(_ground):
				_ground.modulate.a = clampf((burning_ground_duration - _burn_time) / 1.0, 0.0, 1.0)

			_tick_left -= delta

			if _tick_left <= 0.0:
				_tick_left = burning_ground_tick
				_burn_enemies_in(burning_ground_radius)

		Phase.DONE:
			pass


func _draw() -> void:
	if _phase != Phase.WARNING:
		return

	var progress: float = clampf(_time / maxf(warning_time, 0.05), 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)

	# A circle on the ground that fills in as the meteor gets closer.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, impact_radius * progress, Color(warning_color.r, warning_color.g, warning_color.b, 0.12 + 0.18 * pulse))
	draw_arc(Vector2.ZERO, impact_radius, 0.0, TAU, 48, Color(warning_color.r, warning_color.g, warning_color.b, 0.55 + 0.4 * pulse), 3.0)


func _land() -> void:
	Sfx.play(Sfx.ROCKFALL)
	animated_sprite.visible = false
	animated_sprite.stop()
	queue_redraw()

	# The explosion.
	var blast := AnimatedSprite2D.new()
	blast.sprite_frames = animated_sprite.sprite_frames
	blast.animation = impact_animation
	blast.scale = Vector2.ONE * visual_scale
	blast.z_index = 60
	add_child(blast)
	blast.play(impact_animation)
	blast.animation_finished.connect(blast.queue_free)

	for enemy in _enemies_within(impact_radius):
		GameStats.hit(enemy, damage, GameStats.source_id(self))
		StatusEffects.apply_burn(enemy, burn_damage, burn_interval, burn_duration, GameStats.source_id(self))

	print("[METEOR] landed | DAMAGE: %d | RADIUS: %s" % [damage, impact_radius])

	if not leave_burning_ground:
		_phase = Phase.DONE
		await get_tree().create_timer(1.2).timeout
		queue_free()
		return

	_ground = AnimatedSprite2D.new()
	_ground.sprite_frames = animated_sprite.sprite_frames
	_ground.animation = ground_animation
	_ground.scale = Vector2.ONE * visual_scale
	_ground.z_index = 1
	add_child(_ground)
	_ground.play(ground_animation)

	_phase = Phase.BURNING
	_tick_left = burning_ground_tick


func _enemies_within(radius: float) -> Array:
	var result: Array = []

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue

		if enemy.get("dead") == true or not enemy.has_method("take_damage"):
			continue

		if global_position.distance_to(enemy.global_position) <= radius + enemy_slack:
			result.append(enemy)

	return result


func _burn_enemies_in(radius: float) -> void:
	for enemy in _enemies_within(radius):
		StatusEffects.apply_burn(enemy, burn_damage, burn_interval, burn_duration, GameStats.source_id(self))
