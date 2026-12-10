@tool
extends Control
## Four classes, not four human players. No gameplay state is stored here.
const Slot = preload("res://Scripts/UI/HUD/respawn_slot.gd")
const StoryRecruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const IDS := ["knight", "archer", "mage", "healer"]
const MAP1 := "res://Scenes/Map_1/Map_1.tscn"
const MAP2 := "res://Scenes/Map_2/map_2.tscn"
const MAP3 := "res://Scenes/Map_3/Map_3.tscn"
const HEADS := [
	preload("res://Assets/UI/RespawnHUD/Portraits/aurelian_head.png"),
	preload("res://Assets/UI/RespawnHUD/Portraits/vaelis_head.png"),
	preload("res://Assets/UI/RespawnHUD/Portraits/elarith_head.png"),
	preload("res://Assets/UI/RespawnHUD/Portraits/sera_head.png")
]
@export_range(32.0, 80.0, 1.0) var portrait_size: float = 56.0
@export_range(16.0, 40.0, 1.0) var head_size: float = 32.0
@export_range(0, 20, 1) var portrait_spacing: int = 4
@export var roster_offset: Vector2 = Vector2(0, 4)
@export_range(8, 32, 8) var countdown_font_size: int = 16
@export var cooldown_ring_color: Color = Color.WHITE
@export_range(0.0, 1.0, 0.05) var portrait_dim_intensity: float = 0.85
## Ready animation duration in seconds.
@export_range(0.0, 1.0, 0.05) var ready_animation_duration: float = 0.2
@onready var row: HBoxContainer = $Center/PortraitContainer
var _slots: Array[Slot] = []
var _font: Font
var _previous_count: int = -1
var _mage_hidden: bool = false

func _ready() -> void:
	for holder in row.get_children():
		_slots.append(holder.get_node("Slot") as Slot)
	if not Engine.is_editor_hint():
		_font = PixelFont.create_font()
	_apply_layout()
	_set_count(4 if Engine.is_editor_hint() else 2, false)

func _apply_layout() -> void:
	row.add_theme_constant_override("separation", portrait_spacing)
	var factor: float = portrait_size / 56.0
	for i in range(_slots.size()):
		var slot: Slot = _slots[i]
		var holder: Control = slot.get_parent() as Control
		holder.custom_minimum_size = Vector2(portrait_size, 60.0 * factor)
		slot.scale = Vector2.ONE * factor
		var connector: TextureRect = slot.get_node("Connector") as TextureRect
		connector.position.x = 56.0 - 9.0 + portrait_spacing / factor * 0.5
		slot.configure(HEADS[3 if _mage_hidden and i == 2 else i], head_size / factor, countdown_font_size, _font, cooldown_ring_color, portrait_dim_intensity)

func _set_count(count: int, animate: bool) -> void:
	if count == _previous_count:
		return
	for i in range(_slots.size()):
		var slot: Slot = _slots[i]
		var holder: Control = slot.get_parent() as Control
		holder.visible = i < count
		(slot.get_node("Connector") as CanvasItem).visible = i < count - 1
		(slot.get_node("LeftEndcap") as CanvasItem).visible = i == 0
		(slot.get_node("RightEndcap") as CanvasItem).visible = i == count - 1
		if animate and i >= _previous_count and i < count:
			holder.modulate.a = 0.0
			var reveal: Tween = create_tween()
			reveal.tween_property(holder, "modulate:a", 1.0, 0.25)
		else:
			holder.modulate.a = 1.0
	_previous_count = count

func refresh(map: Node, active_players: Dictionary) -> void:
	if not is_node_ready() or map == null:
		return
	var path: String = map.scene_file_path
	var recruited: bool = StoryRecruitment.is_character_unlocked(get_tree().root, "mage") and StoryRecruitment.is_character_unlocked(get_tree().root, "healer")
	var count: int = 0
	if path == MAP1:
		count = 2
	elif path == MAP2 or path == MAP3:
		count = 3 if path == MAP3 and StoryRecruitment.mage_revealed(get_tree().root) else (4 if recruited else 2)
	var betrayed: bool = count == 3
	if betrayed != _mage_hidden:
		_mage_hidden = betrayed
		_apply_layout()
	visible = count > 0
	_set_count(count, _previous_count == 2 and count == 4)
	var by_class: Dictionary = {}
	for player in active_players.values():
		if is_instance_valid(player) and not player.is_queued_for_deletion():
			var id: String = player.scene_file_path.get_file().get_basename().to_lower()
			by_class[id] = player
	for i in range(count):
		var player: Node = by_class.get(IDS[3 if _mage_hidden and i == 2 else i]) as Node
		# Switcher refuses switching away from dead characters; absent classes
		# are living reserves in the supplied implementation.
		var status: Dictionary = {}
		if is_instance_valid(player) and player.has_method("get_respawn_hud_status"):
			status = player.call("get_respawn_hud_status")
		elif is_instance_valid(player):
			status = {"dead": player.get("dead") == true}
		_slots[i].set_status(bool(status.get("dead", false)), bool(status.get("counting", false)), float(status.get("remaining", 0.0)), float(status.get("duration", 0.0)), ready_animation_duration)
