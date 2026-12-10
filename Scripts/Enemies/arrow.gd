class_name EnemyArrow
extends Area2D

# An arrow fired by an enemy archer. Flies straight, hurts the first player
# (or summon) it touches, and sticks into walls.
#
# Scene: Area2D with a Sprite2D and a CollisionShape2D. Collision Layer 0,
# Collision Mask 17 (layer 1 = players and the map boundary, layer 5 = walls).

# Where the sprite pivots from (the arrow shows a short fade when it hits).
@export var stick_fade_time: float = 0.3

var direction: Vector2 = Vector2.RIGHT
var speed: float = 300.0
var damage: int = 10
var lifetime: float = 2.5
var target_groups: Array[StringName] = [&"players", &"summons"]

# Untyped on purpose: the archer may be freed while the arrow is flying.
var shooter = null
var _done: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()


func launch(
	new_direction: Vector2,
	new_speed: float,
	new_damage: int,
	from_node,
	groups: Array[StringName],
	new_lifetime: float = 2.5
) -> void:
	direction = new_direction.normalized()
	speed = new_speed
	damage = new_damage
	shooter = from_node
	target_groups = groups
	lifetime = new_lifetime
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	if _done:
		return

	global_position += direction * speed * delta
	lifetime -= delta

	if lifetime <= 0.0:
		_fade_out(0.15)


func _on_body_entered(body: Node) -> void:
	if _done or body == shooter:
		return

	# Other enemies are not in the way.
	if body.is_in_group("enemies"):
		return

	for group_name in target_groups:
		if body.is_in_group(group_name):
			# Dead players and dismissed summons let arrows through.
			if body.get("dead") == true or body.get("disappearing") == true:
				return

			if body.has_method("take_damage"):
				body.call("take_damage", damage)

			_hit_spark()
			_finish()
			return

	# Any other character (an NPC, a boss): ignore. Anything else is a wall.
	if body is CharacterBody2D:
		return

	_done = true
	_hit_spark()
	_fade_out(stick_fade_time)


func _hit_spark() -> void:
	Sfx.play(Sfx.ARROW_STRIKE, 0.92, -16.0)
	var spark := _Spark.new()
	spark.global_position = global_position
	get_parent().add_child(spark)


func _finish() -> void:
	_done = true
	set_deferred("monitoring", false)
	queue_free()


func _fade_out(seconds: float) -> void:
	_done = true
	set_deferred("monitoring", false)

	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, maxf(seconds, 0.02))
	tween.tween_callback(queue_free)


# A tiny burst where the arrow hit.
class _Spark extends Node2D:
	var _time: float = 0.0
	var _angles: Array = []

	func _ready() -> void:
		z_index = 20

		for i in 6:
			_angles.append(randf() * TAU)

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

		if _time >= 0.25:
			queue_free()

	func _draw() -> void:
		var k: float = _time / 0.25

		for angle in _angles:
			var direction: Vector2 = Vector2.from_angle(angle)
			draw_line(direction * (3.0 + 10.0 * k), direction * (6.0 + 14.0 * k), Color(1.0, 1.0, 1.0, 1.0 - k), 2.0)
