class_name EncounterWave
extends Resource

# One wave of enemies for a RoomEncounter. Create it in the Inspector:
# RoomEncounter > Waves > Add Element > New EncounterWave.
#
# Examples
#   3 orcs:              enemy_scenes [orc]        repeat 3
#   2 orcs + 2 skeletons enemy_scenes [orc, skeleton] repeat 2
#   The two final bosses enemy_scenes [king, queen]  repeat 1

# Every scene in this list is spawned once per repeat.
@export var enemy_scenes: Array[PackedScene] = []
## Number of times to spawn the enemy list in this wave.
@export_range(1, 20) var repeat: int = 1
# Seconds between each enemy appearing (0 = all at once).
@export var stagger_time: float = 0.3
# 0 = the next wave starts only when this one is completely dead.
# 2 = the next wave starts when 2 or fewer of this one are left.
@export var next_wave_when_alive_at_most: int = 0
# Optional text for a HUD or banner, for example "BOSS".
@export var title: String = ""


# The full list of scenes to spawn, with the repeat applied.
# =========================================================
# BUILD WAVE
# =========================================================

func build_list() -> Array:
	var result: Array = []

	for i in repeat:
		for scene in enemy_scenes:
			if scene != null:
				result.append(scene)

	return result


# =========================================================
# RESOURCE INITIALIZATION
# =========================================================

func _init() -> void:
	# Each copy of a room gets its own wave, so editing one room never changes another.
	resource_local_to_scene = true
