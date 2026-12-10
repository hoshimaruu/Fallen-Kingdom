class_name QueenBat
extends Enemy

# The Queen's bat. A fast little flyer whose bite slows whoever it hits.
# Scene needs: AnimatedSprite2D (idle, fly, attack, death) + CollisionShape2D.

## Slow multiplier. A value of 1 uses the base value.
@export_range(0.1, 1.0) var slow_multiplier: float = 0.5
## Slow duration in seconds.
@export var slow_duration: float = 3.0


func _scales_with_level() -> bool:
	return false


func _on_attack_hit(damage: int) -> void:
	var victim = attack_target

	_deal_attack_damage(damage)

	if _is_valid_target(victim) and global_position.distance_to(victim.global_position) <= attack_range:
		StatusEffects.apply_slow(victim, slow_multiplier, slow_duration)
