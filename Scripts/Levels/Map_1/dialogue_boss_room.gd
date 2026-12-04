@tool
extends BattleRoom
## Map 1 only: the original BattleRoom still owns all spawning and walls.
var _waiting_for_dialogue: bool = false

func _begin() -> void:
	if Engine.is_editor_hint() or has_started or is_cleared or _waiting_for_dialogue:
		return
	_waiting_for_dialogue = true
	# The inherited physics test already checked the existing living-player
	# arena entry condition. Do not start the encounter until this returns.
	var stage = get_parent()
	await stage.play_cutscene("stage_3_before_battle")
	if not is_inside_tree():
		return
	_waiting_for_dialogue = false
	if not has_started and not is_cleared:
		super._begin()
