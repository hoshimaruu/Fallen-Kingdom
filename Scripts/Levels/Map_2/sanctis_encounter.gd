extends Node
## Map 2 only. Reuses BattleRoom walls, Enemy death, DialogueUI, retry modal,
## original Bishop scene, and stage_functions' loading transition.
const BishopScene = preload("res://Scenes/Bosses/bishop.tscn")
const RetryPopup = preload("res://Scenes/UI/StageRetryPopup.tscn")
const DIALOGUE_PATH := "res://Data/map_2_sanctis_dialogue.json"
const PORTRAIT_PATH := "res://Assets/UI/Healthbar/Portraits/sanctis.png"
const WALK_SPEED := 125.0
const ARRIVAL_TOLERANCE := 5.0
const WALK_TIMEOUT := 8.0
const HERO_SPACING := 58.0
const BOSS_SPACING := 76.0
const ARENA_MARGIN := 28.0
const VICTORY_NEAR := 164.0
const VICTORY_RADIUS := 118.0


enum State { WAITING_FOR_PLAYERS, INTRO_SETUP, INTRO_DIALOGUE, COMBAT_ACTIVE,
	VICTORY_DIALOGUE, STAGE_CLEARED, WAITING_AT_GATE, MAP_TRANSITION,
	TEAM_WIPE, DEFEAT_DIALOGUE, RETRY_POPUP, RETRY_INITIALIZATION }
var state: State = State.WAITING_FOR_PLAYERS
var stage
var room: BattleRoom
var previous_room: BattleRoom
var dialogue
var hud
var switcher
var camera: Camera2D
var retry_popup
var _intro_music: BossMusicPlayer
var boss: Bishop
var hostiles: Node2D
var speaker_indicator: Polygon2D
var _locked: bool = false
var _physics_states: Dictionary = {}
var _camera_states: Dictionary = {}
var _camera_position: Vector2
var _camera_zoom: Vector2
var _camera_tween: Tween
var _retry_replacements: Dictionary = {}
var _defeated_visuals: Array[Node2D] = []
var _gate_rearm: bool = false
var _old_dialogue_speed: float
var _old_skip: bool
var _portrait_ready: bool = false
var _ready_for_encounter: bool = false

func setup(owner_stage: Node) -> void:
	stage = owner_stage
	room = stage.get_node_or_null("Room3") as BattleRoom
	previous_room = stage.get_node_or_null("Room2") as BattleRoom
	dialogue = stage.get_parent().get_node_or_null("DialogueUI")
	hud = stage.get_parent().get_node_or_null("GameplayHUD")
	switcher = stage.character_switcher
	camera = stage.get_node_or_null("Camera2D") as Camera2D
	if room == null or previous_room == null or dialogue == null or switcher == null or camera == null:
		push_error("[SANCTIS] Required Map 2 nodes are missing.")
		return
	room.set_physics_process(false)
	hostiles = Node2D.new()
	hostiles.name = "SanctisCombatActors"
	hostiles.y_sort_enabled = true
	stage.add_child(hostiles)
	retry_popup = RetryPopup.instantiate()
	add_child(retry_popup)
	var retry_stage_label := retry_popup.get_node("Screen/Center/Panel/Stage") as Label
	if retry_stage_label != null:
		retry_stage_label.text = "MAP 2 - STAGE 3"
	retry_popup.retry_requested.connect(_retry)
	switcher.character_switched.connect(_character_switched)
	for player in _active_players().values():
		_watch_player(player)
	_prepare_dialogue()
	_ready_for_encounter = true

func _prepare_dialogue() -> void:
	# Add only these entries to the existing instance. Do not overwrite its
	# opening data, shared UI scene, original portraits, or Skip handling.
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIALOGUE_PATH))
	if not data is Dictionary:
		push_error("[SANCTIS] Invalid dialogue data.")
		return
	var panel: Texture2D = dialogue.lowerboxes.get("kharon") as Texture2D
	if panel == null:
		push_error("[SANCTIS] Existing royal lowerbox missing.")
		return
	var image: Image = panel.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if image.get_size() != Vector2i(1820, 560):
		push_error("[SANCTIS] Unexpected lowerbox dimensions.")
		return
	var portrait: Image
	if ResourceLoader.exists(PORTRAIT_PATH):
		var texture := load(PORTRAIT_PATH) as Texture2D
		if texture != null:
			portrait = texture.get_image()
	if portrait == null:
		# Existing Bishop artwork only; no replacement design.
		var model := BishopScene.instantiate()
		var sprite := model.get_node("AnimatedSprite2D") as AnimatedSprite2D
		portrait = sprite.sprite_frames.get_frame_texture(&"idle", 0).get_image()
		model.free()
	if portrait == null:
		return
	if portrait.is_compressed():
		portrait.decompress()
	portrait.convert(Image.FORMAT_RGBA8)
	var used := portrait.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return
	portrait = portrait.get_region(used)
	# The original Kharon lowerbox has its portrait baked in. Replace ONLY
	# the inner portrait area in a map-local runtime copy, retaining its frame.
	var inset := Rect2i(177, 177, 219, 269)
	image.fill_rect(inset, Color("#292337"))
	var factor := maxi(1, floori(minf(211.0 / portrait.get_width(), 253.0 / portrait.get_height())))
	portrait.resize(portrait.get_width() * factor, portrait.get_height() * factor, Image.INTERPOLATE_NEAREST)
	if portrait.get_width() > inset.size.x or portrait.get_height() > inset.size.y:
		var shrink := minf(211.0 / portrait.get_width(), 253.0 / portrait.get_height())
		portrait.resize(maxi(1, floori(portrait.get_width() * shrink)), maxi(1, floori(portrait.get_height() * shrink)), Image.INTERPOLATE_NEAREST)
	var destination := inset.position + Vector2i((inset.size - portrait.get_size()) / 2)
	image.blend_rect(portrait, Rect2i(Vector2i.ZERO, portrait.get_size()), destination)
	dialogue.lowerboxes["sanctis"] = ImageTexture.create_from_image(image)
	for key in data:
		dialogue._cutscenes[key] = data[key]
	_portrait_ready = true

func _active_players() -> Dictionary:
	var result: Dictionary = {}
	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player) or not stage.is_ancestor_of(player):
			continue
		var id: int = int(player.get("player_id"))
		if id in [1, 2] and player.get("controlled") == true:
			result[id] = player
	return result

func _watch_player(player: Node) -> void:
	if is_instance_valid(player) and player.has_signal("died") and not player.is_connected("died", _player_died):
		player.connect("died", _player_died)

func _character_switched(_id: int, _old, replacement) -> void:
	_watch_player(replacement)

func _both_living_in(rect: Rect2) -> bool:
	var players := _active_players()
	for id in [1, 2]:
		if not players.has(id):
			return false
		var player = players[id]
		if player.get("dead") == true or not rect.has_point(player.global_position):
			return false
	return true

func _physics_process(_delta: float) -> void:
	if not _ready_for_encounter:
		return
	# The original opening / recruitment / arrival loading owns controls.
	if state == State.WAITING_FOR_PLAYERS:
		if not stage.sanctis_gameplay_ready():
			return
		var fade = get_node_or_null("/root/Fade")
		if fade != null and fade.is_map_loading():
			return
		if not previous_room.is_cleared or not switcher.can_story_switch():
			return
		if not _both_living_in(room.get_global_rect().grow(-room.start_margin)):
			return
		state = State.INTRO_SETUP
		room.has_started = true
		room._set_walls(true)
		room.queue_redraw()
		room.started.emit()
		_lock_players()
		call_deferred("_intro")
	elif state == State.COMBAT_ACTIVE:
		_check_wipe()
	elif state == State.WAITING_AT_GATE:
		var near := _both_living_in(_gate_rect())
		if _gate_rearm:
			if not near:
				_gate_rearm = false
			return
		if near:
			state = State.MAP_TRANSITION
			_lock_players()
			call_deferred("_advance")

func _player_died(_player) -> void:
	_check_wipe()

func _check_wipe() -> void:
	if state != State.COMBAT_ACTIVE or not is_instance_valid(boss) or boss.dead:
		return
	var players := _active_players()
	for id in [1, 2]:
		if not players.has(id) or players[id].get("dead") != true:
			return
	# Existing story switcher explicitly refuses switches from dead actors;
	# alternate owned classes therefore cannot bypass a complete active wipe.
	state = State.TEAM_WIPE
	GameStats.record_wipe()
	for id in [1, 2]:
		var player = players[id]
		if player.has_method("hold_respawn_for_stage_retry"):
			player.hold_respawn_for_stage_retry()
		else:
			# Mage / Healer in this baseline lack the Map 1 hold API.
			# Record only the same class + owner. On the deferred defeat
			# path retire the old instance and its outstanding death timer.
			var saved: Dictionary = {}
			for key in ["cooldowns", "attack_cooldowns", "paladin_cooldown_remaining", "slash_cd_left", "heal_cd_left", "buff_cd_left"]:
				var value: Variant = player.get(key)
				if value != null:
					saved[key] = value.duplicate(true) if value is Dictionary else value
			_retry_replacements[id] = {"old": player, "parent": player.get_parent(),
				"scene": player.scene_file_path, "name": player.name,
				"max_health": player.get("max_health"), "saved": saved}
	_lock_players()
	_stop_boss()
	call_deferred("_defeat")

func _lock_players() -> void:
	if _locked:
		return
	_locked = true
	switcher.set_story_cutscene_locked(true)
	_lock_physics(switcher)
	for player in _active_players().values():
		_lock_physics(player)
		# Invalidate any in-flight player attack coroutine; keep cooldowns.
		if player.get("dead") != true:
			if player.has_method("_cancel_attack"):
				player._cancel_attack()
			else:
				if "attack_id" in player:
					player.attack_id += 1
				if "attacking" in player:
					player.attacking = false
				if "current_attack" in player:
					player.current_attack = ""
	for room_name in ["Room1", "Room2"]:
		_lock_physics(stage.get_node_or_null(room_name))
	_clear_player_statuses()

func _lock_physics(node: Node) -> void:
	if not is_instance_valid(node) or _physics_states.has(node):
		return
	_physics_states[node] = node.is_physics_processing()
	node.set_physics_process(false)
	if node is CharacterBody2D:
		node.velocity = Vector2.ZERO

func _unlock_players() -> void:
	if not _locked:
		return
	for node in _physics_states:
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			node.set_physics_process(_physics_states[node])
	_physics_states.clear()
	_locked = false
	switcher.set_story_cutscene_locked(false)

func _clear_player_statuses() -> void:
	for player in _active_players().values():
		for status_name in ["StatusPoison", "StatusBurn", "StatusRoot", "StatusSlow"]:
			var effect: Node = player.get_node_or_null(status_name)
			if is_instance_valid(effect):
				effect.set_process(false)
				effect.set_physics_process(false)
				effect.queue_free()

func _clear_player_projectiles() -> void:
	# Remove only attack nodes (not triggers, HUD, props or camera zones).
	# Stage 3 is the only running room at this point.
	for child in stage.get_children():
		if not child is Area2D:
			continue
		var script_path: String = child.get_script().resource_path if child.get_script() != null else ""
		if (child.collision_layer & 12) != 0 or script_path in [
			"res://Scripts/Enemies/arrow.gd", "res://Scripts/VFX/arrow_1.gd",
			"res://Scripts/VFX/arrow_2.gd", "res://Scripts/VFX/knight_slash.gd"]:
			child.set_deferred("monitoring", false)
			child.set_deferred("monitorable", false)
			child.set_physics_process(false)
			child.set_process(false)
			child.queue_free()

func _boss_dialogue_position() -> Vector2:
	return room.to_global(stage.sanctis_dialogue_offset)

func _boss_spawn_position() -> Vector2:
	var marker := room.get_node_or_null("SpawnPoints/Spawn02") as Marker2D
	var origin := marker.global_position if marker != null else room.global_position
	return origin + stage.sanctis_spawn_offset

func _player_dialogue_position(id: int) -> Vector2:
	var offset: Vector2 = stage.sanctis_p1_dialogue_offset if id == 1 else stage.sanctis_p2_dialogue_offset
	return room.to_global(offset)

# Movement is confined to this encounter. The normal player physics loop stays
# disabled, so no manual movement or skill input competes with this walk.
func _walking_arena() -> Rect2:
	return room.get_global_rect().grow(-ARENA_MARGIN)

func _clamp_destination(point: Vector2, arena: Rect2) -> Vector2:
	return Vector2(clampf(point.x, arena.position.x, arena.end.x),
		clampf(point.y, arena.position.y, arena.end.y))

func _living_actor(actor) -> bool:
	return is_instance_valid(actor) and actor is CharacterBody2D and not actor.is_queued_for_deletion() and actor.get("dead") != true

func _face_and_idle(actor, target: Vector2) -> void:
	if not _living_actor(actor):
		return
	actor.velocity = Vector2.ZERO
	var sprite := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	if absf(target.x - actor.global_position.x) > 1.0:
		sprite.flip_h = target.x < actor.global_position.x
	var animation: StringName = &"idle"
	if "idle_animation" in actor:
		animation = StringName(actor.get("idle_animation"))
	if sprite.sprite_frames.has_animation(animation):
		if sprite.animation != animation or not sprite.is_playing():
			sprite.play(animation)

func _animate_walk(actor: CharacterBody2D, motion: Vector2) -> void:
	var sprite := actor.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return
	if absf(motion.x) > 0.1:
		sprite.flip_h = motion.x < 0.0
	var animation: StringName = &"walk"
	if "walk_animation" in actor:
		animation = StringName(actor.get("walk_animation"))
	if sprite.sprite_frames.has_animation(animation):
		if sprite.animation != animation or not sprite.is_playing():
			sprite.play(animation)

func _point_clear(actor: CharacterBody2D, point: Vector2, boss_at: Vector2, reserved: Array[Vector2]) -> bool:
	if not _walking_arena().has_point(point):
		return false
	if point.distance_to(boss_at) < BOSS_SPACING:
		return false
	for other in reserved:
		if point.distance_to(other) < HERO_SPACING:
			return false
	# Test the shape at the candidate without moving the actual player.
	var probe := actor.global_transform
	probe.origin = point
	return not actor.test_move(probe, Vector2.ZERO, null, 0.08, true)

func _victory_destinations(players: Dictionary, boss_at: Vector2) -> Dictionary:
	var result: Dictionary = {}
	var reserved: Array[Vector2] = []
	var arena := _walking_arena()
	for actor in players.values():
		if is_instance_valid(actor) and actor is CharacterBody2D and actor.get("dead") == true:
			reserved.append(actor.global_position)
	# First reserve suitable existing positions. Nearby heroes should only turn,
	# not walk away and back. Dead heroes are never added to the walk list.
	for id in [1, 2]:
		var actor = players.get(id)
		if not _living_actor(actor):
			continue
		var at: Vector2 = actor.global_position
		var distance := at.distance_to(boss_at)
		if distance >= BOSS_SPACING and distance <= VICTORY_NEAR and _point_clear(actor, at, boss_at, reserved):
			result[id] = at
			reserved.append(at)
	# Sample rings around the actual death location, favour the shortest walk.
	# Reject arena edges, blocked standing positions and reserved hero space.
	for id in [1, 2]:
		var actor = players.get(id)
		if result.has(id) or not _living_actor(actor):
			continue
		var at: Vector2 = actor.global_position
		var best := at
		var best_score := INF
		for radius in [VICTORY_RADIUS, 150.0, 185.0]:
			for index in range(16):
				var angle := TAU * float(index) / 16.0
				var candidate := _clamp_destination(boss_at + Vector2.from_angle(angle) * float(radius), arena)
				if not _point_clear(actor, candidate, boss_at, reserved):
					continue
				var score := at.distance_to(candidate) + absf(candidate.distance_to(boss_at) - VICTORY_RADIUS) * 0.35
				if score < best_score:
					best_score = score
					best = candidate
		# No safe candidate: retain the existing position, never snap to a marker.
		result[id] = best
		reserved.append(best)
	return result

func _intro_destinations(players: Dictionary, boss_at: Vector2) -> Dictionary:
	var result: Dictionary = {}
	var reserved: Array[Vector2] = []
	var fallback := _victory_destinations(players, boss_at)
	for id in [1, 2]:
		var actor = players.get(id)
		if not _living_actor(actor):
			continue
		var target := _clamp_destination(_player_dialogue_position(id), _walking_arena())
		if not _point_clear(actor, target, boss_at, reserved):
			target = fallback.get(id, actor.global_position)
			if not _point_clear(actor, target, boss_at, reserved):
				target = actor.global_position
		result[id] = target
		reserved.append(target)
	return result

func _spacing_allows(origin_point: Vector2, next_point: Vector2, obstacle: Vector2, spacing: float) -> bool:
	# If already too close, allow movement away rather than trapping actors.
	var before := origin_point.distance_to(obstacle)
	var after := next_point.distance_to(obstacle)
	return after >= spacing or after > before + 0.01

func _walk_step(actor: CharacterBody2D, goal: Vector2, players: Dictionary, boss_at: Vector2, delta: float) -> bool:
	var start := actor.global_position
	var displacement := goal - start
	var distance := displacement.length()
	if distance <= ARRIVAL_TOLERANCE:
		return false
	var direction := displacement / distance
	var amount := minf(WALK_SPEED * delta, distance)
	var arena := _walking_arena()
	# Try direct movement, then short collision-aware detours. This is local
	# steering, not teleportation or a position tween.
	for angle in [0.0, 0.45, -0.45, 0.85, -0.85, 1.35, -1.35]:
		var motion := direction.rotated(float(angle)) * amount
		var next := start + motion
		if not arena.has_point(next):
			# A hero already in the edge margin may step inward.
			if next.distance_to(_clamp_destination(next, arena)) >= start.distance_to(_clamp_destination(start, arena)):
				continue
		if not _spacing_allows(start, next, boss_at, BOSS_SPACING):
			continue
		var separated := true
		for other in players.values():
			if other == actor or not is_instance_valid(other) or not other is CharacterBody2D:
				continue
			if not _spacing_allows(start, next, other.global_position, HERO_SPACING):
				separated = false
				break
		if not separated or actor.test_move(actor.global_transform, motion):
			continue
		actor.velocity = motion / maxf(delta, 0.001)
		actor.move_and_collide(motion)
		if actor.global_position.distance_to(start) > 0.01:
			_animate_walk(actor, motion)
			return true
	actor.velocity = Vector2.ZERO
	return false

func _walk_players_to_dialogue(victory: bool, boss_at: Vector2) -> void:
	var players := _active_players()
	var destinations := _victory_destinations(players, boss_at) if victory else _intro_destinations(players, boss_at)
	var elapsed := 0.0
	var stalled: Dictionary = {}
	var best_distances: Dictionary = {}
	var no_progress: Dictionary = {}
	var finished: Dictionary = {}
	# Both actors take a collision-aware step every physics tick. Lock is
	# already held by the encounter. Paused time does not consume the budget.
	while is_inside_tree() and elapsed < WALK_TIMEOUT:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		if state != State.INTRO_SETUP and state != State.VICTORY_DIALOGUE:
			break
		var delta := get_physics_process_delta_time()
		elapsed += delta
		for id in destinations:
			if finished.has(id):
				continue
			var actor = players.get(id)
			if not _living_actor(actor):
				finished[id] = true
				continue
			var target: Vector2 = destinations[id]
			if actor.global_position.distance_to(target) <= ARRIVAL_TOLERANCE:
				_face_and_idle(actor, boss_at)
				finished[id] = true
				continue
			if _walk_step(actor, target, players, boss_at, delta):
				stalled[id] = 0.0
				var remaining: float = actor.global_position.distance_to(target)
				if remaining < float(best_distances.get(id, INF)) - 1.0:
					best_distances[id] = remaining
					no_progress[id] = 0.0
				else:
					no_progress[id] = float(no_progress.get(id, 0.0)) + delta
					if no_progress[id] >= 1.5:
						_face_and_idle(actor, boss_at)
						finished[id] = true
			else:
				_face_and_idle(actor, boss_at)
				stalled[id] = float(stalled.get(id, 0.0)) + delta
				if stalled[id] >= 1.0:
					finished[id] = true
		if finished.size() == destinations.size():
			break
	# Timeout/obstacle handling never changes world coordinates. Resume from
	# the last physically reached location, even if a target was unreachable.
	for id in destinations:
		_face_and_idle(players.get(id), boss_at)
	if is_instance_valid(boss) and not boss.dead:
		for id in [1, 2]:
			var actor = players.get(id)
			if _living_actor(actor):
				boss._face(actor.global_position.x)
				break

func _lock_camera() -> void:
	_camera_position = camera.global_position
	_camera_zoom = camera.zoom
	for zone in get_tree().get_nodes_in_group("camera_zones"):
		if not stage.is_ancestor_of(zone):
			continue
		_camera_states[zone] = zone.is_physics_processing()
		zone.set_physics_process(false)
		var tween: Variant = zone.get("_tween")
		if tween is Tween and tween.is_valid():
			tween.kill()
			zone.set("_gliding", false)
	var arena_zone = stage.get_node_or_null("CameraZone3")
	var destination: Vector2 = room.global_position
	var zoom_value: Vector2 = camera.zoom
	# Use the same arena camera framing, not a new gameplay camera.
	if arena_zone != null and arena_zone.has_method("_target_zoom") and arena_zone.has_method("_fixed_target"):
		var scalar: float = arena_zone._target_zoom(camera)
		destination = arena_zone._fixed_target(scalar)
		zoom_value = Vector2.ONE * scalar
	destination += stage.sanctis_camera_offset
	_camera_position = destination - stage.sanctis_camera_offset
	_camera_zoom = zoom_value
	_camera_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_property(camera, "global_position", destination, maxf(0.01, float(stage.sanctis_transition_duration)))
	_camera_tween.tween_property(camera, "zoom", zoom_value, maxf(0.01, float(stage.sanctis_transition_duration)))
	await _camera_tween.finished

func _restore_camera() -> void:
	if is_instance_valid(_camera_tween) and _camera_tween.is_valid():
		_camera_tween.kill()
	if is_instance_valid(camera):
		var duration := maxf(0.01, float(stage.sanctis_transition_duration))
		_camera_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_camera_tween.tween_property(camera, "global_position", _camera_position, duration)
		_camera_tween.tween_property(camera, "zoom", _camera_zoom, duration)
		await _camera_tween.finished
		if not is_inside_tree():
			return
		camera.force_update_scroll()
	for zone in _camera_states:
		if is_instance_valid(zone):
			zone.set_physics_process(_camera_states[zone])
	_camera_states.clear()

func _make_indicator(position: Vector2) -> void:
	_remove_indicator()
	speaker_indicator = Polygon2D.new()
	speaker_indicator.name = "SanctisSpeaker"
	speaker_indicator.polygon = PackedVector2Array([Vector2(0,-5), Vector2(5,0), Vector2(0,5), Vector2(-5,0)])
	speaker_indicator.color = Color("#f7d78a")
	speaker_indicator.z_index = 4
	add_child(speaker_indicator)
	speaker_indicator.global_position = position + Vector2(0,-105)

func _remove_indicator() -> void:
	if is_instance_valid(speaker_indicator):
		speaker_indicator.hide()
		speaker_indicator.queue_free()
	speaker_indicator = null

func _play_dialogue(id: String) -> void:
	if not _portrait_ready:
		push_error("[SANCTIS] Dialogue resources unavailable: " + id)
		return
	_old_dialogue_speed = dialogue.typing_speed
	_old_skip = dialogue.skip_available
	dialogue.typing_speed = stage.sanctis_text_speed
	dialogue.skip_available = true
	if dialogue.begin_cutscene(id):
		await dialogue.completed
	else:
		push_error("[SANCTIS] Could not start " + id)
	if is_inside_tree():
		dialogue.typing_speed = _old_dialogue_speed
		dialogue.skip_available = _old_skip

func _intro() -> void:
	if state != State.INTRO_SETUP:
		return
	# One real boss, one initial placement. No visual stand-in or post-dialogue
	# relocation; the same inactive instance becomes the combat boss.
	_intro_music = BossMusicPlayer.start_intro(self, preload("res://Assets/Audio/Bishop_Theme.mp3"))
	_clear_player_projectiles()
	if hud != null:
		await hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	await _lock_camera()
	if not is_inside_tree():
		return
	await _spawn_boss_animated(_boss_dialogue_position())
	if not is_inside_tree() or not is_instance_valid(boss):
		return
	await _walk_players_to_dialogue(false, boss.global_position)
	if not is_inside_tree():
		return
	_make_indicator(boss.global_position)
	state = State.INTRO_DIALOGUE
	await _play_dialogue("sanctis_intro")
	if not is_inside_tree():
		return
	_remove_indicator()
	await _restore_camera()
	if not is_inside_tree():
		return
	if hud != null:
		await hud.show_gameplay_hud()
	if not is_inside_tree():
		return
	_activate_combat()

func _spawn_boss_animated(at: Vector2) -> void:
	if is_instance_valid(boss):
		return
	await room._encounter.play_boss_spawn_warning(at, hostiles)
	if not is_inside_tree():
		return
	_spawn_boss(at)
	if not is_instance_valid(boss):
		return
	# The same inactive actor remains for dialogue and combat.
	var original_alpha: float = boss.modulate.a
	boss.modulate.a = 0.0
	var reveal := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	reveal.tween_property(boss, "modulate:a", original_alpha, 0.3)
	await reveal.finished

func _spawn_boss(at: Vector2) -> void:
	if is_instance_valid(boss):
		return
	boss = BishopScene.instantiate() as Bishop
	boss.corpse_lifetime = 0.0 # keep the original death pose for victory dialogue
	boss.set_physics_process(false)
	hostiles.add_child(boss)
	boss._start_music(_intro_music)
	_intro_music = null
	boss.global_position = at
	var active := _active_players()
	if active.has(1) and is_instance_valid(active[1]):
		boss._face(active[1].global_position.x)
	boss.set_physics_process(false)
	if boss.is_in_group("enemies"):
		boss.remove_from_group("enemies")
	boss.collision_shape.set_deferred("disabled", true)
	var bar = boss.get_node_or_null("Healthbar")
	if bar != null:
		bar.character_name = "Sanctis"
	boss.died.connect(_boss_died)
	room._encounter._register(boss)
	room.enemy_spawned.emit(boss)

func _activate_combat() -> void:
	if not is_instance_valid(boss):
		return
	state = State.COMBAT_ACTIVE
	if not boss.is_in_group("enemies"):
		boss.add_to_group("enemies")
	boss.collision_shape.set_deferred("disabled", false)
	boss.set_physics_process(true)
	_unlock_players()

func _stop_boss() -> void:
	if not is_instance_valid(boss):
		return
	boss.attack_id += 1
	boss.attack_target = null
	boss.attacking = false
	boss.velocity = Vector2.ZERO
	boss.target_groups = boss.target_groups.duplicate()
	boss.target_groups.clear()
	boss.set_physics_process(false)
	boss._restore_after_teleport()
	boss._music_stop()
	if boss.is_in_group("enemies"):
		boss.remove_from_group("enemies")
	boss.collision_shape.set_deferred("disabled", true)
	if not boss.dead:
		boss.animated_sprite.play(boss.idle_animation)

func _cleanup_hostiles(keep_boss: bool) -> void:
	# Bishop's existing spell sprites, summons, arrows and ghosts use
	# get_parent().add_child(); isolating that parent gives bounded cleanup.
	# The vortex is a child of Bishop rather than a sibling.
	if is_instance_valid(boss):
		boss._free_chant_fx()
		if is_instance_valid(boss.vortex):
			boss.vortex.process_mode = Node.PROCESS_MODE_DISABLED
			boss.vortex.queue_free()
		boss.vortex = null
	for child in hostiles.get_children():
		if keep_boss and child == boss:
			continue
		if child.is_in_group("enemies"):
			child.remove_from_group("enemies")
		child.process_mode = Node.PROCESS_MODE_DISABLED
		if child is CollisionObject2D:
			child.set_deferred("collision_layer", 0)
			child.set_deferred("collision_mask", 0)
		if child is Area2D:
			child.set_deferred("monitoring", false)
			child.set_deferred("monitorable", false)
		child.queue_free()
	_clear_player_statuses()
	_clear_player_projectiles()

func _boss_died(_enemy) -> void:
	if state != State.COMBAT_ACTIVE:
		return
	state = State.VICTORY_DIALOGUE
	GameStats.record_boss("sanctis")
	_lock_players()
	call_deferred("_victory")

func _victory() -> void:
	if state != State.VICTORY_DIALOGUE:
		return
	_stop_boss()
	_cleanup_hostiles(true)
	if hud != null:
		await hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	if is_instance_valid(boss):
		boss.animated_sprite.modulate.a = 1.0
	await _lock_camera()
	if not is_inside_tree():
		return
	if is_instance_valid(boss):
		# The actual corpse location is the reference, including boundary kills.
		await _walk_players_to_dialogue(true, boss.global_position)
		if not is_inside_tree():
			return
		_make_indicator(boss.global_position)
	await _play_dialogue("sanctis_victory")
	if not is_inside_tree():
		return
	_remove_indicator()
	await _restore_camera()
	if not is_inside_tree():
		return
	_cleanup_hostiles(false)
	boss = null
	# Only after victory dialogue/Skip: walls open, cleared signal fires.
	state = State.STAGE_CLEARED
	room._on_cleared()
	if hud != null:
		await hud.show_gameplay_hud()
	if not is_inside_tree():
		return
	_unlock_players()
	state = State.WAITING_AT_GATE

func _defeat() -> void:
	if state != State.TEAM_WIPE:
		return
	_cleanup_hostiles(true)
	# Retire only the classes without the retry hold API, preserving their
	# actual death position and ongoing animation in the visual fallback.
	for id in _retry_replacements:
		var record: Dictionary = _retry_replacements[id]
		var old = record["old"]
		if is_instance_valid(old):
			_preserve_defeated_visual(old, id)
			old.remove_from_group("players")
			old.hide()
			old.queue_free()
	if hud != null:
		await hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	# Neither dead heroes nor the surviving boss are repositioned.
	if is_instance_valid(boss):
		boss.animated_sprite.modulate.a = 1.0
		_make_indicator(boss.global_position)
	await _lock_camera()
	if not is_inside_tree():
		return
	state = State.DEFEAT_DIALOGUE
	await _play_dialogue("sanctis_defeat")
	if not is_inside_tree():
		return
	_remove_indicator()
	state = State.RETRY_POPUP
	await retry_popup.show_retry()

func _preserve_defeated_visual(player: Node2D, id: int) -> void:
	var source := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if source == null or source.sprite_frames == null:
		return
	var anchor := Node2D.new()
	anchor.name = "DefeatedPlayer%dVisual" % id
	stage.add_child(anchor)
	# This is a new visual-only node, not a relocation of the dead player.
	anchor.global_position = player.global_position
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = source.sprite_frames
	sprite.transform = anchor.global_transform.affine_inverse() * source.global_transform
	sprite.offset = source.offset
	sprite.centered = source.centered
	sprite.flip_h = source.flip_h
	sprite.flip_v = source.flip_v
	sprite.speed_scale = source.speed_scale
	sprite.z_index = source.z_index
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anchor.add_child(sprite)
	var death: StringName = &"death"
	if "death_animation" in player:
		death = StringName(player.get("death_animation"))
	if sprite.sprite_frames.has_animation(death):
		sprite.animation = death
		if source.animation == death:
			if source.is_playing():
				sprite.play(death)
			sprite.set_frame_and_progress(source.frame, source.frame_progress)
		else:
			sprite.play(death)
	else:
		sprite.animation = source.animation
		sprite.set_frame_and_progress(source.frame, source.frame_progress)
	_defeated_visuals.append(anchor)

func _retry() -> void:
	if state != State.RETRY_POPUP:
		return
	state = State.RETRY_INITIALIZATION
	GameStats.record_retry()
	_gate_rearm = false
	for visual in _defeated_visuals:
		if is_instance_valid(visual):
			visual.queue_free()
	_defeated_visuals.clear()
	_cleanup_hostiles(false)
	boss = null
	await get_tree().process_frame
	if not is_inside_tree():
		return
	for id in _retry_replacements:
		var record: Dictionary = _retry_replacements[id]
		var scene := load(record["scene"]) as PackedScene
		if scene == null or not is_instance_valid(record["parent"]):
			push_error("[SANCTIS] Could not restore owned class for Player %d" % id)
			return
		var replacement = scene.instantiate()
		replacement.name = record["name"]
		replacement.set("max_health", record["max_health"])
		record["parent"].add_child(replacement)
		if replacement.has_method("set_controller"):
			replacement.set_controller(id)
		# Match existing respawn behavior: Mage resets attack cooldowns,
		# Healer retains its cooldown values. Do not modify inactive snapshots.
		if String(record["scene"]).get_file().get_basename().to_lower() == "healer":
			for key in record["saved"]:
				replacement.set(key, record["saved"][key])
		switcher._characters[id] = replacement
		stage._apply_environment_collision(replacement)
		_watch_player(replacement)
		_lock_physics(replacement)
	_retry_replacements.clear()
	var players := _active_players()
	for id in [1, 2]:
		if not players.has(id):
			push_error("[SANCTIS] Missing active player during retry.")
			return
		var player = players[id]
		player.global_position = _player_dialogue_position(id)
		player.velocity = Vector2.ZERO
		if player.has_method("respawn_after_stage_retry"):
			player.respawn_after_stage_retry()
		elif player.get("dead") == true:
			player.respawn()
		_lock_physics(player)
	await _restore_camera()
	if not is_inside_tree():
		return
	# Original room walls and Stages 1/2 remain intact.
	room._set_walls(true)
	await _spawn_boss_animated(_boss_spawn_position())
	if not is_inside_tree() or not is_instance_valid(boss):
		return
	if hud != null:
		await hud.show_gameplay_hud()
	if not is_inside_tree():
		return
	_activate_combat()

func _gate_rect() -> Rect2:
	# The northern castle gate is decorative. The static eastern door owns
	# the actual interaction rectangle; never fall back to the old gate.
	var wall = stage.get_parent().get_node_or_null("Map2_Environment/Foreground/Stage3ExitWall")
	if not is_instance_valid(wall) or not wall.has_method("get_approach_rect"):
		return Rect2()
	return wall.get_approach_rect(stage.sanctis_gate_distance)

func _advance() -> void:
	if state != State.MAP_TRANSITION:
		return
	await stage.advance_sanctis_gate()
	if not is_inside_tree():
		return
	if not stage._transition_started:
		state = State.WAITING_AT_GATE
		_gate_rearm = true
		_unlock_players()
