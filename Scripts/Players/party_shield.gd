extends AnimatedSprite2D

const SHIELD_PATH := ^"PartyShield"

var remaining: float
var reduction: float


static func grant(hero: Node2D, template: AnimatedSprite2D, duration: float, strength: float, stats_owner: int = 0) -> void:
	var shield = hero.get_node_or_null(SHIELD_PATH)
	if shield == null:
		shield = new()
		shield.name = "PartyShield"
		shield.sprite_frames = template.sprite_frames
		shield.animation = template.animation
		shield.transform = template.transform
		shield.z_index = 2
		hero.add_child(shield)
		Sfx.play(Sfx.SHIELD)
		shield.play()
	shield.remaining = duration
	shield.reduction = clampf(strength, 0.0, 1.0)
	GameStats.tag_source(shield, stats_owner)


static func active(hero: Node) -> bool:
	return hero.has_node(SHIELD_PATH)


static func absorb(hero: Node, damage: int) -> int:
	var shield = hero.get_node_or_null(SHIELD_PATH)
	if shield == null:
		return damage
	var reduced: int = roundi(damage * (1.0 - shield.reduction))
	GameStats.record_block(GameStats.source_id(shield), mini(damage, int(hero.get("health"))) - mini(reduced, int(hero.get("health"))))
	return reduced


func _physics_process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0 or get_parent().get("dead") == true:
		get_parent().remove_child(self)
		queue_free()
