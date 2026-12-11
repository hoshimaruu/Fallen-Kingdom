@tool
extends StaticBody2D

# A standing "thank you" NPC. Drag supporter_npc.tscn into any map, then fill in
# these fields in the Inspector. Every copy keeps its own name and message.

@export var supporter_name: String = "Supporter Name":
	set(value):
		supporter_name = value
		_refresh()

## Small line above the name, such as "Early Supporter". Leave empty to hide it.
@export var supporter_title: String = "":
	set(value):
		supporter_title = value
		_refresh()

## Shown when a player walks up. Leave empty for no speech box.
@export_multiline var thank_you_message: String = "Thank you for supporting our game!":
	set(value):
		thank_you_message = value
		_refresh()

@export var name_color: Color = Color(1.0, 0.85, 0.35):
	set(value):
		name_color = value
		_refresh()

@export var face_left: bool = false:
	set(value):
		face_left = value
		_refresh()

## How close a player must be to see the message (grows with the NPC's scale).
@export_range(10.0, 300.0) var talk_radius: float = 50.0

## Keeps the message on screen even when nobody is near.
@export var always_show_message: bool = false:
	set(value):
		always_show_message = value
		_refresh()

## Turn off to let characters walk through this NPC.
@export var solid: bool = true:
	set(value):
		solid = value
		_refresh()

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _collision: CollisionShape2D = $CollisionShape2D
@onready var _bubble: Control = $Info/Bubble
@onready var _message: Label = $Info/Bubble/Message
@onready var _title: Label = $Info/Title
@onready var _name: Label = $Info/Name


func _ready() -> void:
	_refresh()

	if Engine.is_editor_hint():
		return

	_sprite.play(&"idle")
	# So a group of NPCs does not breathe in perfect sync.
	_sprite.frame = randi() % _sprite.sprite_frames.get_frame_count(&"idle")


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	_bubble.visible = not thank_you_message.is_empty() and (always_show_message or _player_is_near())


func _player_is_near() -> bool:
	var reach: float = talk_radius * absf(global_scale.x)

	for player in get_tree().get_nodes_in_group("players"):
		if player is Node2D and player.get("dead") != true:
			if global_position.distance_to(player.global_position) <= reach:
				return true

	return false


func _refresh() -> void:
	if not is_node_ready():
		return

	_name.text = supporter_name
	_name.add_theme_color_override(&"font_color", name_color)
	_title.text = supporter_title
	_title.visible = not supporter_title.is_empty()
	_message.text = thank_you_message
	_bubble.visible = always_show_message and not thank_you_message.is_empty()
	_sprite.flip_h = face_left
	_collision.set_deferred(&"disabled", not solid)
