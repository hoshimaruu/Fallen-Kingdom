extends Control
## Observes existing combat state. Never writes health, cooldowns or ownership.
const SkillSlot = preload("res://Scripts/UI/HUD/skill_slot.gd")
const KeyLabel = preload("res://Scripts/UI/input_key_label.gd")
const PANEL3 = preload("res://Assets/UI/GameplayHUD/Frames/player_panel_3_slots.png")
const PANEL4 = preload("res://Assets/UI/GameplayHUD/Frames/player_panel_4_slots.png")
const BLUE = preload("res://Assets/UI/GameplayHUD/Frames/p1_badge_blank.png")
const RED = preload("res://Assets/UI/GameplayHUD/Frames/p2_badge_blank.png")
const PROFILES = {
	"knight": ["Aurelian", preload("res://Assets/UI/GameplayHUD/Profiles/aurelian.png"), [preload("res://Assets/UI/GameplayHUD/Skills/Uniform/knight_normal.png"), preload("res://Assets/UI/GameplayHUD/Skills/Uniform/knight_slash.png"), preload("res://Assets/UI/GameplayHUD/Skills/Uniform/knight_block.png")], ["Sword", "Slash", "War Cry"]],
	"archer": ["Vaelis", preload("res://Assets/UI/GameplayHUD/Profiles/vaelis.png"), [preload("res://Assets/UI/GameplayHUD/Skills/Uniform/archer_normal.png"), preload("res://Assets/UI/GameplayHUD/Skills/Uniform/archer_heavy.png"), preload("res://Assets/UI/GameplayHUD/Skills/Uniform/archer_dash.png")], ["Arrow", "Heavy Shot", "Dash"]],
	"mage": ["Elarith", preload("res://Assets/UI/GameplayHUD/Profiles/elarith.png"), [preload("res://Assets/UI/GameplayHUD/Skills/Uniform/mage_fireball.png"), preload("res://Assets/UI/GameplayHUD/Skills/Uniform/mage_ice_crystal.png"), null], ["Fireball", "Ice", "Familiar Summon"]],
	"healer": ["Sera", preload("res://Assets/UI/GameplayHUD/Profiles/sera.png"), [preload("res://Assets/UI/GameplayHUD/Skills/Uniform/healer_staff_bonk.png"), preload("res://Assets/UI/GameplayHUD/Skills/Uniform/healer_heal.png"), preload("res://Assets/UI/GameplayHUD/Skills/Uniform/healer_paladin_summon.png")], ["Area Attack", "Heal", "Paladin Summon"]]
}
@export_range(1, 2) var player_id: int = 1
@export_range(3, 4) var slot_capacity: int = 3
@onready var panel: NinePatchRect = $Panel
@onready var portrait: TextureRect = $Portrait
@onready var badge: TextureRect = $Badge
@onready var badge_text: Label = $Badge/PlayerID
@onready var character_name: Label = $CharacterName
@onready var hp: TextureProgressBar = $HPFill
@onready var switch_hint: Label = $SwitchHint
@onready var slots: Array[SkillSlot] = [$Slots/Slot1 as SkillSlot, $Slots/Slot2 as SkillSlot, $Slots/Slot3 as SkillSlot, $Slots/Slot4 as SkillSlot]
var _class_id: String = ""

func _ready() -> void:
	badge.texture = BLUE if player_id == 1 else RED
	badge_text.text = "P%d" % player_id
	panel.texture = PANEL4 if slot_capacity == 4 else PANEL3
	panel.size = Vector2(panel_width(), 130.0)
	size = panel.size
	# Current gameplay scripts expose exactly three manual skills for every class.
	slots[3].hide()
	switch_hint.hide()

func panel_width() -> float:
	return 666.0 if slot_capacity == 4 else 580.0

func apply_sizes(profile_size: float, skill_size: float) -> void:
	# Size the profile inside its own reserved region, without moving the badge.
	var side: float = clampf(roundf(profile_size), 70.0, 98.0)
	var origin: Vector2 = (Vector2(61.0, 65.0) - Vector2.ONE * side * 0.5).round()
	for node in [$ProfileBackground, $ProfileFrame]:
		var item: TextureRect = node as TextureRect
		item.position = origin
		item.size = Vector2.ONE * side
	var inset: float = roundf(side * 9.0 / 98.0)
	portrait.position = origin + Vector2.ONE * inset
	portrait.size = Vector2.ONE * (side - inset * 2.0)
	for slot in slots:
		slot.apply_icon_size(skill_size)

func refresh(player: Node, can_switch: bool) -> void:
	if not is_instance_valid(player):
		hide()
		return
	var class_id: String = player.scene_file_path.get_file().get_basename().to_lower()
	if not PROFILES.has(class_id):
		hide()
		return
	show()
	var profile: Array = PROFILES[class_id]
	if _class_id != class_id:
		_class_id = class_id
		character_name.text = profile[0]
		portrait.texture = profile[1]
	var max_hp: float = float(player.get("max_health"))
	var current_hp: float = float(player.get("health"))
	hp.value = clampf(current_hp / max_hp * 100.0, 0.0, 100.0) if max_hp > 0.0 else 0.0
	var dead: bool = player.get("dead") == true or player.get("controlled") != true
	for index in range(3):
		var key: String = KeyLabel.for_action(StringName("p%d_attack%d" % [player_id, index + 1]))
		var slot: SkillSlot = slots[index]
		var art: Texture2D = profile[2][index] as Texture2D
		slot.configure(art, key, index + 1, profile[3][index])
		var cd: Vector2 = _cooldown(player, class_id, index + 1)
		slot.update_cooldown(cd.x, cd.y, dead)
	switch_hint.visible = can_switch
	switch_hint.text = "%s SWITCH" % KeyLabel.for_action(StringName("p%d_switch" % player_id))

func _cooldown(player: Node, class_id: String, slot: int) -> Vector2:
	var ability: String = "attack%d" % slot
	match class_id:
		"knight":
			if slot == 2:
				return Vector2(player.slash_cd_left, player.slash_cooldown)
			if slot == 3:
				return Vector2(player.buff_cd_left, player.buff_cooldown)
		"archer":
			if slot == 3:
				ability = "dash"
			var values: Dictionary = player.get("cooldowns")
			return Vector2(float(values.get(ability, 0.0)), float(player.get(ability + "_cooldown")))
		"mage":
			var mage_values: Dictionary = player.get("attack_cooldowns")
			return Vector2(float(mage_values.get(ability, 0.0)), float(player.get(ability + "_cooldown")))
		"healer":
			if slot == 2:
				return Vector2(player.heal_cd_left, player.heal_cooldown)
			if slot == 3:
				return Vector2(float(player.get("paladin_cooldown_remaining")), float(player.get("paladin_cooldown")))
	return Vector2.ZERO
