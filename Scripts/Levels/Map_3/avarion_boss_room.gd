@tool
extends BattleRoom
## Stage 3 only. Room geometry and walls stay inherited; the encounter owns
## spawn, dialogue, combat, and retry instead of the generic wave runner.
const AvarionEncounter = preload("res://Scripts/Levels/Map_3/avarion_encounter.gd")

@export_group("Avarion encounter")
@export var avarion_dialogue_offset := Vector2(214, -65)
@export var avarion_spawn_offset := Vector2(0, -64)
@export var avarion_p1_dialogue_offset := Vector2(-104, -110)
@export var avarion_p2_dialogue_offset := Vector2(-104, -35)
@export var avarion_camera_offset := Vector2.ZERO
## Avarion text speed for the dialogue typewriter.
@export_range(1.0, 120.0, 1.0) var avarion_text_speed: float = 35.0
## Avarion transition duration in seconds.
@export_range(0.05, 2.0, 0.05) var avarion_transition_duration: float = 0.35

var _avarion_encounter: Node

func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	set_physics_process(false)
	call_deferred("_install_avarion")

func _install_avarion() -> void:
	if not is_inside_tree() or is_instance_valid(_avarion_encounter):
		return
	_avarion_encounter = AvarionEncounter.new()
	_avarion_encounter.name = "AvarionEncounter"
	add_child(_avarion_encounter)
	_avarion_encounter.setup(get_parent())

# The opening cutscene can restore the room's physics flag. Do not let the
# inherited trigger start a second King in parallel with the encounter.
func _physics_process(_delta: float) -> void:
	pass

func _begin() -> void:
	pass
