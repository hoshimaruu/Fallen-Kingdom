@tool
extends BattleRoom
## Map 1 only: BattleRoom still owns the walls and spawning.
const INTRO_THEME = preload("res://Assets/Audio/General_Theme.mp3")

var _intro_music: BossMusicPlayer
var _waiting_for_dialogue: bool = false
var _retry_blocked: bool = false
var _failed_enemies: Array[Node] = []

func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		enemy_spawned.connect(_on_boss_spawned)

func _on_boss_spawned(enemy: Node) -> void:
	if enemy is General:
		enemy._start_music(_intro_music)
		_intro_music = null

func _begin() -> void:
	if Engine.is_editor_hint() or has_started or is_cleared or _waiting_for_dialogue or _retry_blocked:
		return
	_waiting_for_dialogue = true
	_intro_music = BossMusicPlayer.start_intro(self, INTRO_THEME)
	var stage = get_parent()
	await stage.play_cutscene("stage_3_before_battle")
	if not is_inside_tree():
		return
	_waiting_for_dialogue = false
	if not has_started and not is_cleared:
		super._begin()

# Latch the result before any remaining attack or tree_exited signal can clear it.
func hold_for_retry() -> void:
	_retry_blocked = true
	_failed_enemies.clear()
	for enemy in get_alive_enemies():
		if is_instance_valid(enemy):
			_failed_enemies.append(enemy)

func _on_cleared() -> void:
	if _retry_blocked:
		return
	super._on_cleared()

# Remove the entire old encounter (including its timers and tracking) before
# constructing a fresh one. Do not touch Rooms 1/2 or their cleared gates.
func prepare_retry() -> void:
	if not _retry_blocked:
		return
	if is_instance_valid(_encounter):
		_encounter.queue_free()
	for enemy in _failed_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_failed_enemies.clear()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_encounter = null
	_build_encounter()
	# Keep the arena locked and its stage indicator on Stage 3 until restart.
	is_cleared = false
	queue_redraw()

func start_retry() -> void:
	if not _retry_blocked or not is_instance_valid(_encounter):
		return
	_retry_blocked = false
	_waiting_for_dialogue = false
	has_started = false
	# The initial warning was already shown. Restart the original wave directly.
	super._begin()
