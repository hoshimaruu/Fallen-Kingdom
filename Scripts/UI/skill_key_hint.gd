extends CanvasLayer
## Minimal key guide for the supplied project, which has no skill-icon HUD.
## Assign existing icon/keycap PNGs in the Inspector when they are available.
## Purely observational: never consumes input or writes combat state.
const KeyLabel = preload("res://Scripts/UI/input_key_label.gd")
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const SKILLS := {
	"knight": ["Aurelian", "Sword", "Slash", "War Cry"],
	"archer": ["Vaelis", "Arrow", "Heavy Shot", "Dash"],
	"mage": ["Elarith", "Fireball", "Ice", "Summon"],
	"healer": ["Sera", "Area Hit", "Heal", "Paladin"]
}
@export var keycap_texture: Texture2D
## Dictionary keys: knight_1, knight_2, knight_3, archer_1, etc.
@export var skill_icons: Dictionary = {}
@export var hud_font: Font
@export_range(8, 32, 8) var label_size: int = 16
@export_range(8, 32, 8) var key_size: int = 24
@export var show_movement_guide: bool = true
@export var show_cooldowns: bool = true
## Refresh interval in seconds.
@export_range(0.05, 0.5, 0.05) var refresh_interval: float = 0.1
@onready var screen: Control = $Screen
@onready var row: HBoxContainer = $Screen/Row
@onready var groups: Array[VBoxContainer] = [$Screen/Row/Player1, $Screen/Row/Player2]
var _views: Array[Dictionary] = []
var _elapsed: float = 0.0
var _layout_classes: Dictionary = {}

func _ready() -> void:
	if hud_font == null:
		hud_font = PixelFont.create_font()
	for group in groups:
		_views.append(_build_player(group))
	get_viewport().size_changed.connect(_resize)
	_resize()
	_refresh()

func _resize() -> void:
	# Keep both guides inside the viewport even on smaller windows.
	var width: float = get_viewport().get_visible_rect().size.x
	var factor: float = minf(1.0, maxf(0.1, (width - 24.0) / maxf(700.0, row.get_combined_minimum_size().x)))
	row.scale = Vector2.ONE * factor
	row.size.x = maxf(0.0, width - 24.0) / factor

func _label(text_value: String, size_value: int) -> Label:
	var node := Label.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.text = text_value
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_override("font", hud_font)
	node.add_theme_font_size_override("font_size", size_value)
	node.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	node.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.16))
	node.add_theme_constant_override("outline_size", 3)
	return node

func _build_player(group: VBoxContainer) -> Dictionary:
	var heading := _label("", label_size)
	group.add_child(heading)
	var slots := HBoxContainer.new()
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots.add_theme_constant_override("separation", 6)
	group.add_child(slots)
	var slot_views: Array[Dictionary] = []
	for slot in range(3):
		var cell := VBoxContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.custom_minimum_size.x = 104.0
		cell.add_theme_constant_override("separation", 2)
		slots.add_child(cell)
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(40, 40)
		icon.hide()
		cell.add_child(icon)
		var skill := _label("", label_size)
		cell.add_child(skill)
		var cap := Control.new()
		cap.custom_minimum_size = Vector2(42, 30)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cap)
		if keycap_texture != null:
			var tex := TextureRect.new()
			tex.texture = keycap_texture
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cap.add_child(tex)
			tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			# Native fallback, not a regenerated texture or skill icon.
			var panel := Panel.new()
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.15, 0.11, 0.20, 0.92)
			style.border_color = Color(0.71, 0.57, 0.34)
			style.set_border_width_all(2)
			panel.add_theme_stylebox_override("panel", style)
			cap.add_child(panel)
			panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var key := _label("", key_size)
		cap.add_child(key)
		key.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var cooldown := _label("", label_size)
		cell.add_child(cooldown)
		slot_views.append({"skill": skill, "icon": icon, "key": key, "cooldown": cooldown})
	var move := _label("", label_size)
	group.add_child(move)
	return {"heading": heading, "slots": slot_views, "move": move}

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= refresh_interval:
		_elapsed = 0.0
		_refresh()

func _refresh() -> void:
	var map: Node = get_parent()
	var dialogue: Control = map.get_node_or_null("DialogueUI/Screen/Layout/DialogueRoot") as Control
	var fade: ColorRect = get_tree().root.get_node_or_null("Fade/ColorRect") as ColorRect
	var blocked: bool = get_tree().paused or (dialogue != null and dialogue.visible) or (fade != null and fade.modulate.a > 0.01)
	screen.visible = not blocked
	if blocked:
		return
	var players: Dictionary = {}
	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player) or player.is_queued_for_deletion() or not map.is_ancestor_of(player):
			continue
		players[int(player.get("player_id"))] = player
	for index in range(2):
		var player: Node = players.get(index + 1) as Node
		var group: VBoxContainer = groups[index]
		group.visible = player != null and player.get("controlled") == true and player.get("dead") != true and player.is_physics_processing()
		if not group.visible:
			continue
		var class_id: String = player.scene_file_path.get_file().get_basename().to_lower()
		if not SKILLS.has(class_id):
			group.hide()
			continue
		_update_player(index + 1, class_id, player, _views[index])
		if _layout_classes.get(index, "") != class_id:
			_layout_classes[index] = class_id
			call_deferred("_resize")

func _update_player(id: int, class_id: String, player: Node, view: Dictionary) -> void:
	var skills: Array = SKILLS[class_id]
	var heading: Label = view["heading"]
	heading.text = "P%d - %s" % [id, skills[0]]
	var slots: Array = view["slots"]
	for i in range(3):
		var slot: Dictionary = slots[i]
		var skill: Label = slot["skill"]
		var icon: TextureRect = slot["icon"]
		var key: Label = slot["key"]
		var cd: Label = slot["cooldown"]
		skill.text = skills[i + 1]
		var texture: Texture2D = skill_icons.get("%s_%d" % [class_id, i + 1]) as Texture2D
		icon.texture = texture
		icon.visible = texture != null
		key.text = KeyLabel.for_action(StringName("p%d_attack%d" % [id, i + 1]))
		var remaining: float = _cooldown(player, class_id, i + 1)
		cd.text = "%.1fs" % remaining if remaining > 0.0 else ""
		cd.visible = show_cooldowns
		key.modulate = Color(0.65, 0.65, 0.65) if remaining > 0.0 else Color.WHITE
	var move: Label = view["move"]
	move.visible = show_movement_guide
	var movement: PackedStringArray = []
	for direction in ["up", "down", "left", "right"]:
		movement.append(KeyLabel.for_action(StringName("p%d_%s" % [id, direction])))
	move.text = "Move: " + " ".join(movement)

func _cooldown(player: Node, class_id: String, slot: int) -> float:
	match class_id:
		"knight":
			if slot == 2:
				return float(player.slash_cd_left)
			if slot == 3:
				return float(player.buff_cd_left)
		"archer":
			var archer_cd: Dictionary = player.get("cooldowns")
			var ability: String = "dash" if slot == 3 else "attack%d" % slot
			return float(archer_cd.get(ability, 0.0))
		"mage":
			var mage_cd: Dictionary = player.get("attack_cooldowns")
			return float(mage_cd.get("attack%d" % slot, 0.0))
		"healer":
			if slot == 2:
				return float(player.heal_cd_left)
			if slot == 3:
				return float(player.get("paladin_cooldown_remaining"))
	return 0.0
