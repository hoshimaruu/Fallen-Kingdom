extends ProgressBar
## A display-only adapter for the existing entity health API. The invisible
## ProgressBar root preserves legacy init_health(), health, value and max_value.
## Health lives on the entity; the child ranges only display it.

const TEXTURES := {
	"Bars/boss/hp_ally_fill.png": preload("res://Assets/UI/Healthbar/Bars/boss/hp_ally_fill.png"),
	"Bars/boss/hp_background.png": preload("res://Assets/UI/Healthbar/Bars/boss/hp_background.png"),
	"Bars/boss/hp_damage_fill.png": preload("res://Assets/UI/Healthbar/Bars/boss/hp_damage_fill.png"),
	"Bars/boss/hp_enemy_fill.png": preload("res://Assets/UI/Healthbar/Bars/boss/hp_enemy_fill.png"),
	"Bars/boss/hp_heal_fill.png": preload("res://Assets/UI/Healthbar/Bars/boss/hp_heal_fill.png"),
	"Bars/mob/hp_ally_fill.png": preload("res://Assets/UI/Healthbar/Bars/mob/hp_ally_fill.png"),
	"Bars/mob/hp_background.png": preload("res://Assets/UI/Healthbar/Bars/mob/hp_background.png"),
	"Bars/mob/hp_damage_fill.png": preload("res://Assets/UI/Healthbar/Bars/mob/hp_damage_fill.png"),
	"Bars/mob/hp_enemy_fill.png": preload("res://Assets/UI/Healthbar/Bars/mob/hp_enemy_fill.png"),
	"Bars/mob/hp_heal_fill.png": preload("res://Assets/UI/Healthbar/Bars/mob/hp_heal_fill.png"),
	"Bars/player/hp_ally_fill.png": preload("res://Assets/UI/Healthbar/Bars/player/hp_ally_fill.png"),
	"Bars/player/hp_background.png": preload("res://Assets/UI/Healthbar/Bars/player/hp_background.png"),
	"Bars/player/hp_damage_fill.png": preload("res://Assets/UI/Healthbar/Bars/player/hp_damage_fill.png"),
	"Bars/player/hp_enemy_fill.png": preload("res://Assets/UI/Healthbar/Bars/player/hp_enemy_fill.png"),
	"Bars/player/hp_heal_fill.png": preload("res://Assets/UI/Healthbar/Bars/player/hp_heal_fill.png"),
	"Frames/Overlay/aurelian_frame.png": preload("res://Assets/UI/Healthbar/Frames/Overlay/aurelian_frame.png"),
	"Frames/Overlay/boss_frame.png": preload("res://Assets/UI/Healthbar/Frames/Overlay/boss_frame.png"),
	"Frames/Overlay/elarith_frame.png": preload("res://Assets/UI/Healthbar/Frames/Overlay/elarith_frame.png"),
	"Frames/Overlay/mob_frame.png": preload("res://Assets/UI/Healthbar/Frames/Overlay/mob_frame.png"),
	"Frames/Overlay/sera_frame.png": preload("res://Assets/UI/Healthbar/Frames/Overlay/sera_frame.png"),
	"Frames/Overlay/vaelis_frame.png": preload("res://Assets/UI/Healthbar/Frames/Overlay/vaelis_frame.png"),
	"Portraits/aurelian.png": preload("res://Assets/UI/Healthbar/Portraits/aurelian.png"),
	"Portraits/elarith.png": preload("res://Assets/UI/Healthbar/Portraits/elarith.png"),
	"Portraits/kharon.png": preload("res://Assets/UI/Healthbar/Portraits/kharon.png"),
	"Portraits/sanctis.png": preload("res://Assets/UI/Healthbar/Portraits/sanctis.png"),
	"Portraits/sera.png": preload("res://Assets/UI/Healthbar/Portraits/sera.png"),
	"Portraits/vaelis.png": preload("res://Assets/UI/Healthbar/Portraits/vaelis.png"),
}
const PixelFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
# The production maps are the only scenes that may display combat HUDs.
# Scenes/main.tscn is a separate combat sandbox, not a production level.
const GAMEPLAY_SCENES := [
	"res://Scenes/Map_1/Map_1.tscn",
	"res://Scenes/Map_2/map_2.tscn",
	"res://Scenes/Map_3/Map_3.tscn",
]
static var _shared_font: Font

enum VariantType { PLAYER, MOB, BOSS }
enum Team { AUTO, ALLY, HOSTILE }
enum MobVisibility { ALWAYS, AFTER_DAMAGE }

@export_group("Identity")
@export var variant: VariantType = VariantType.PLAYER
@export var team_affiliation: Team = Team.AUTO
@export var character_name: String = ""
@export var portrait_texture: Texture2D
@export var frame_texture: Texture2D
@export var ally_hp_texture: Texture2D
@export var enemy_hp_texture: Texture2D
@export var name_font: Font
@export_range(8, 24, 8) var font_size: int = 8

@export_group("World placement")
@export var anchor_path: NodePath = NodePath("../HealthBarAnchor")
@export var anchor_offset: Vector2 = Vector2.ZERO
@export_range(0.25, 2.0, 0.05) var world_scale: float = 0.75
@export var mob_visibility: MobVisibility = MobVisibility.ALWAYS
## A brief extra vertical separation prevents the two player labels colliding.
@export var separate_close_players: bool = true

@export_group("Feedback")
@export var enable_feedback: bool = true
## Damage delay in hit points.
@export_range(0.0, 2.0, 0.05) var damage_delay: float = 0.20
## Damage duration in seconds.
@export_range(0.01, 2.0, 0.05) var damage_duration: float = 0.35
## Healing duration in seconds.
@export_range(0.01, 2.0, 0.05) var healing_duration: float = 0.25
## Hit flash duration in seconds.
@export_range(0.01, 1.0, 0.01) var hit_flash_duration: float = 0.10
@export var critical_warning: bool = true
@export_range(0.0, 1.0, 0.01) var critical_threshold: float = 0.25
## Signals provide immediate player HP updates; a cheap fallback catches direct
## writes (including the Bishop's buffs) and entities without health signals.
@export_range(0.03, 0.5, 0.01) var health_poll_interval: float = 0.10

@onready var hp_background: TextureRect = $HPBackground
@onready var damagebar: TextureProgressBar = $DamageBar
@onready var hp_fill: TextureProgressBar = $HPFill
@onready var healing_flash: TextureProgressBar = $HealingFlash
@onready var frame: TextureRect = $Frame
@onready var portrait: TextureRect = $Portrait
@onready var name_label: Label = $CharacterName
@onready var animations: AnimationPlayer = $AnimationPlayer

var _entity: Node2D
var _anchor: Marker2D
var _dialogue_root: Control
var _scene: Node
var _fade_rect: ColorRect
var _base_scale: Vector2 = Vector2.ONE
var _canvas_size: Vector2 = Vector2(112, 28)
var _last_hp: float = -1.0
var _last_max: float = -1.0
var _poll_left: float = 0.0
var _was_damaged: bool = false
var _configured: bool = false
var _damage_tween: Tween
var _heal_tween: Tween
var _flash_tween: Tween
var _separation: float = 0.0
var _team: Team = Team.HOSTILE
var health: float:
	get:
		return maxf(_last_hp, 0.0)
	set(new_health):
		if _configured:
			var maximum: float = float(_entity.get("max_health")) if is_instance_valid(_entity) else max_value
			_apply_health(new_health, maximum)

func _ready() -> void:
	# Never display the shared template before a gameplay entity is validated.
	hide()
	_entity = get_parent() as Node2D
	_anchor = get_node_or_null(anchor_path) as Marker2D
	_fade_rect = get_node_or_null("/root/Fade/ColorRect") as ColorRect
	if not _valid_binding():
		name_label.text = ""
		portrait.texture = null
		set_process(false)
		return
	_base_scale = _entity.global_scale.abs()
	# Independent canvas transform: no root mirroring, attack rotation or scale.
	top_level = true
	z_as_relative = false
	rotation = 0.0
	scale = Vector2.ONE * world_scale
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _entity.has_signal("health_changed"):
		_entity.connect("health_changed", _on_health_changed)
	_configure_visuals(_resolve_team())
	_configured = true
	call_deferred("sync_immediate")

# Binding is structural, not inferred merely from a Node2D parent.
# Groups are checked later: entity _ready() executes after its health bar.
func _valid_binding() -> bool:
	if not is_instance_valid(_entity) or not is_instance_valid(_anchor):
		return false
	if get_parent() != _entity or _anchor.get_parent() != _entity:
		return false
	if not _entity.is_inside_tree() or _entity.is_queued_for_deletion():
		return false
	var current: Variant = _entity.get("health")
	var maximum: Variant = _entity.get("max_health")
	return (current is int or current is float) and (maximum is int or maximum is float)

func _in_gameplay() -> bool:
	var current_scene: Node = get_tree().current_scene
	if not is_instance_valid(current_scene):
		return false
	if current_scene.scene_file_path not in GAMEPLAY_SCENES:
		return false
	# Prevent detached, persistent or outgoing entities from drawing over a new scene.
	if not current_scene.is_ancestor_of(_entity):
		return false
	# Existing Fade autoload uses ColorRect.modulate.a during scene transitions.
	if is_instance_valid(_fade_rect) and _fade_rect.is_visible_in_tree():
		if _fade_rect.modulate.a > 0.001:
			return false
	return true

func _active_entity() -> bool:
	if not _entity.is_visible_in_tree():
		return false
	if variant == VariantType.PLAYER:
		return _entity.is_in_group("players") and _entity.get("controlled") == true
	return _entity.is_in_group("enemies") or _entity.is_in_group("summons")

func _resolve_team() -> Team:
	if team_affiliation != Team.AUTO:
		return team_affiliation
	if not is_instance_valid(_entity):
		return Team.ALLY if variant == VariantType.PLAYER else Team.HOSTILE
	if _entity.is_in_group("enemies"):
		return Team.HOSTILE
	if _entity.is_in_group("players") or _entity.is_in_group("summons") or variant == VariantType.PLAYER:
		return Team.ALLY
	return Team.HOSTILE

func _texture(relative: String) -> Texture2D:
	return TEXTURES.get(relative) as Texture2D

func _place(control: Control, rect: Rect2) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size

func _configure_visuals(side: Team) -> void:
	_team = side
	var kind: String = ["player", "mob", "boss"][int(variant)]
	var fill_rect := Rect2(29, 15, 79, 8)
	var portrait_rect := Rect2(5, 4, 20, 20)
	var name_rect := Rect2(30, 2, 79, 11)
	_canvas_size = Vector2(112, 28)
	if variant == VariantType.MOB:
		_canvas_size = Vector2(64, 10)
		fill_rect = Rect2(3, 3, 58, 4)
	elif variant == VariantType.BOSS:
		_canvas_size = Vector2(144, 36)
		fill_rect = Rect2(37, 20, 102, 10)
		portrait_rect = Rect2(6, 5, 26, 26)
		name_rect = Rect2(38, 3, 102, 14)
	var folder := "Bars/" + kind + "/"
	hp_background.texture = _texture(folder + "hp_background.png")
	damagebar.texture_progress = _texture(folder + "hp_damage_fill.png")
	var primary: Texture2D = ally_hp_texture if side == Team.ALLY else enemy_hp_texture
	if primary == null:
		primary = _texture(folder + ("hp_ally_fill.png" if side == Team.ALLY else "hp_enemy_fill.png"))
	hp_fill.texture_progress = primary
	healing_flash.texture_progress = _texture(folder + "hp_heal_fill.png")
	var identity := character_name.to_lower().strip_edges()
	var frame_id := identity if variant == VariantType.PLAYER else kind
	frame.texture = frame_texture if frame_texture != null else _texture("Frames/Overlay/" + frame_id + "_frame.png")
	if frame.texture == null and variant == VariantType.PLAYER:
		frame.texture = _texture("Frames/Overlay/aurelian_frame.png")
	portrait.texture = portrait_texture if portrait_texture != null else _texture("Portraits/" + identity + ".png")
	name_label.text = character_name
	if _shared_font == null:
		_shared_font = PixelFont.create_font()
	name_label.add_theme_font_override("font", name_font if name_font != null else _shared_font)
	name_label.add_theme_font_size_override("font_size", font_size)
	name_label.visible = variant != VariantType.MOB
	portrait.visible = variant != VariantType.MOB and portrait.texture != null
	for item in [damagebar, hp_fill, healing_flash]:
		item.min_value = 0.0
		item.max_value = 100.0
		item.step = 0.0
		# Native textures and fill coordinates share the same dimensions.
		item.nine_patch_stretch = true
		_place(item, fill_rect)
	_place(hp_background, fill_rect)
	_place(frame, Rect2(Vector2.ZERO, _canvas_size))
	_place(portrait, portrait_rect)
	_place(name_label, name_rect)
	size = _canvas_size

func init_health(initial_health: float) -> void:
	# Called by the existing player scripts after their actual HP is initialized.
	if _configured:
		_apply_health(initial_health, float(_entity.get("max_health")), true)

func _on_health_changed(current: int, maximum: int) -> void:
	_apply_health(float(current), float(maximum))

func sync_immediate() -> void:
	if not _configured or not _valid_binding():
		_hide_bar()
		return
	var side := _resolve_team()
	if side != _team:
		_configure_visuals(side)
	_sample(true)
	_update_visibility()
	_update_position(0.0)

func _sample(immediate: bool = false) -> void:
	var current: Variant = _entity.get("health")
	var maximum: Variant = _entity.get("max_health")
	if not (current is int or current is float) or not (maximum is int or maximum is float):
		_last_hp = 0.0
		_last_max = 0.0
		_hide_bar()
		return
	_apply_health(float(current), float(maximum), immediate)

func _apply_health(current: float, maximum: float, immediate: bool = false) -> void:
	if not _configured:
		return
	if maximum <= 0.0:
		_last_hp = 0.0
		_last_max = 0.0
		_hide_bar()
		return
	var clamped := clampf(current, 0.0, maximum)
	if not immediate and is_equal_approx(clamped, _last_hp) and is_equal_approx(maximum, _last_max):
		return
	var old_hp := _last_hp
	var old_max := _last_max
	var ratio := 100.0 * clamped / maximum
	_last_hp = clamped
	_last_max = maximum
	max_value = maximum
	value = clamped
	if clamped <= 0.0:
		_was_damaged = true
		_snap(ratio)
		_hide_bar()
		return
	if clamped < old_hp:
		_was_damaged = true
	if immediate or old_hp <= 0.0 or not is_equal_approx(old_max, maximum) or not visible or not enable_feedback:
		_snap(ratio)
	elif clamped < old_hp:
		_animate_damage(ratio)
	elif clamped > old_hp:
		_animate_heal(ratio)
	_update_visibility()
	_update_critical()

func _cancel_feedback() -> void:
	for tween in [_damage_tween, _heal_tween, _flash_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_damage_tween = null
	_heal_tween = null
	_flash_tween = null
	hp_fill.modulate = Color.WHITE
	healing_flash.hide()

func _snap(ratio: float) -> void:
	_cancel_feedback()
	hp_fill.value = ratio
	damagebar.value = ratio

func _animate_damage(ratio: float) -> void:
	var previous := maxf(hp_fill.value, damagebar.value)
	_cancel_feedback()
	hp_fill.value = ratio
	damagebar.value = maxf(previous, ratio)
	_damage_tween = create_tween()
	_damage_tween.tween_interval(damage_delay)
	_damage_tween.tween_property(damagebar, "value", ratio, damage_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hp_fill.modulate = Color(1.3, 1.3, 1.3, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(hp_fill, "modulate", Color.WHITE, hit_flash_duration)

func _animate_heal(ratio: float) -> void:
	_cancel_feedback()
	# The real red/green fill is unchanged; a separate temporary green overlay flashes.
	damagebar.value = hp_fill.value
	healing_flash.value = hp_fill.value
	healing_flash.modulate = Color(1, 1, 1, 0.65)
	healing_flash.show()
	_heal_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_heal_tween.tween_property(hp_fill, "value", ratio, healing_duration)
	_heal_tween.tween_property(damagebar, "value", ratio, healing_duration)
	_heal_tween.tween_property(healing_flash, "value", ratio, healing_duration)
	_heal_tween.tween_property(healing_flash, "modulate:a", 0.0, healing_duration)
	_heal_tween.chain().tween_callback(healing_flash.hide)

func _update_critical() -> void:
	var critical := visible and variant == VariantType.PLAYER and critical_warning and _last_max > 0.0 and _last_hp > 0.0 and _last_hp / _last_max <= critical_threshold
	if critical:
		if not animations.is_playing():
			animations.play("critical")
	elif animations.is_playing():
		animations.stop()
		frame.modulate = Color.WHITE

func _cutscene_active() -> bool:
	var current_scene := get_tree().current_scene
	if current_scene != _scene:
		_scene = current_scene
		_dialogue_root = null
		if is_instance_valid(_scene):
			_dialogue_root = _scene.get_node_or_null("DialogueUI/Screen/Layout/DialogueRoot") as Control
	if is_instance_valid(_dialogue_root) and _dialogue_root.is_visible_in_tree():
		return true
	# The map-local HUD owns presentation timing only; keep the original
	# binding, entity, health, damage, and healing checks unchanged.
	if is_instance_valid(current_scene):
		var hud: Node = current_scene.get_node_or_null("GameplayHUD")
		if is_instance_valid(hud) and hud.has_method("allows_overhead_healthbars"):
			return not bool(hud.call("allows_overhead_healthbars"))
	return false

func _hide_bar() -> void:
	if visible:
		hide()
		_cancel_feedback()
		animations.stop()
		frame.modulate = Color.WHITE

func _update_visibility() -> void:
	if not _configured or not _valid_binding() or not _in_gameplay():
		_hide_bar()
		return
	var alive: bool = _last_hp > 0.0 and _last_max > 0.0 and _entity.get("dead") != true and _entity.get("disappearing") != true
	var active: bool = _active_entity()
	var mob_allowed := variant != VariantType.MOB or mob_visibility == MobVisibility.ALWAYS or _was_damaged
	if not alive or not active or not mob_allowed or _cutscene_active():
		_hide_bar()
	elif not visible:
		# Refresh from the actual entity, not a previous hidden display value.
		var current: float = float(_entity.get("health"))
		var maximum: float = float(_entity.get("max_health"))
		if current <= 0.0 or maximum <= 0.0:
			return
		_last_hp = clampf(current, 0.0, maximum)
		_last_max = maximum
		max_value = maximum
		value = _last_hp
		_snap(100.0 * _last_hp / _last_max)
		# Set world coordinates before making the bar visible, including first spawn.
		_update_position(0.0)
		show()
		_update_critical()

func _update_position(delta: float) -> void:
	if not is_instance_valid(_entity) or not is_instance_valid(_anchor):
		return
	var offset := _anchor.position
	# Real skeleton growth from Bishop buffs must also move the anchor upward.
	# Other entities use their authored resting scale rather than attack scaling.
	var actor_scale := _entity.global_scale.abs() if variant == VariantType.MOB else _base_scale
	var at := _entity.global_position + offset * actor_scale + anchor_offset
	var separation_target := 0.0
	if variant == VariantType.PLAYER and separate_close_players and _entity.get("player_id") == 2:
		for other in get_tree().get_nodes_in_group("players"):
			if other != _entity and other is Node2D and other.get("player_id") == 1:
				var difference: Vector2 = (other as Node2D).global_position - _entity.global_position
				if absf(difference.x) < _canvas_size.x * world_scale and absf(difference.y) < 30.0:
					separation_target = _canvas_size.y * world_scale + 3.0
				break
	_separation = lerpf(_separation, separation_target, minf(delta * 16.0, 1.0))
	# Marker denotes the bottom-center of the bar, not the top-left.
	global_position = at - Vector2(_canvas_size.x * world_scale * 0.5, _canvas_size.y * world_scale + _separation)

func _process(delta: float) -> void:
	if not _configured or not _valid_binding():
		_hide_bar()
		return
	_poll_left -= delta
	if _poll_left <= 0.0:
		_poll_left = health_poll_interval
		var side := _resolve_team()
		if side != _team:
			_configure_visuals(side)
		_sample()
	_update_visibility()
	if visible:
		_update_position(delta)

func _exit_tree() -> void:
	if _configured:
		_cancel_feedback()
