extends Node
## Stage 3 continuation. Avarion owns the existing camera, player lock and dialogue.
const Recruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const QueenScene = preload("res://Scenes/Bosses/queen.tscn")
const Portrait = preload("res://Assets/UI/Healthbar/Portraits/tomyris.png")
const HealthbarScene = preload("res://Scenes/UI/Healthbar.tscn")
const RetryPopup = preload("res://Scenes/UI/StageRetryPopup.tscn")
const FadeScene = preload("res://Scenes/UI/Fade.tscn")
const LoadingScreen = preload("res://Scenes/UI/LoadingScreen.tscn")
const RevealThunder = preload("res://Assets/Audio/VFX/tomyris_reveal_thunder.wav")
const PhaseFrame = preload("res://Scripts/Systems/boss_phase_frame.gd")
const TransformSheet = preload("res://Assets/VFX/DarkTransformation/dark_transform_8bit.png")
const CursedEnvironmentScene = preload("res://Scenes/Map_3/CursedEnvironment.tscn")
const IDS = ["knight", "archer", "mage", "healer"]
const SPEAKERS = {"Aurelian":"knight", "Vaelis":"archer", "Elarith":"mage", "Sera":"healer"}
enum State { SETUP, DA1, TRANSFORM, DA2, LOADING, COMBAT, DEFEAT, RETRY, VICTORY, EPILOGUE, COMPLETE }
var state: State = State.SETUP
var enc
var stage
var room: BattleRoom
var switcher: CharacterSwitcher
var queen: Queen
var hostiles: Node2D
var staging: Node2D
var cursed: Node2D
var background_vignette: Sprite2D
var actors: Dictionary = {}
var active_classes: Dictionary = {}
var start_points: Dictionary = {}
var retry_popup
var _intro_music: BossMusicPlayer
var _transformed := false
var _standard_map_restored := false
var _epilogue_focus_started := false
var _epilogue_vignette: TextureRect
const EpilogueFont = preload("res://Scripts/UI/Dialogue/dialogue_pixel_font.gd")
const EpilogueVignette = preload("res://Assets/Environments/Map_3/QueenStage/Background/vignette_1152x648.png")

# Cinematic impact only; does not affect player movement or hitboxes.
const REVEAL_IMPACT_SECONDS: float = 0.30
const REVEAL_FLASH_ALPHA: float = 0.18
# Screen-pixel amplitudes, independent of camera zoom.
const QUAKE_BUILD_SECONDS: float = 0.40
const QUAKE_BASE_PIXELS: float = 3.0
const QUAKE_IMPACT_PIXELS: float = 9.0
const QUAKE_IMPACT_DECAY: float = 0.85
const QUAKE_RELEASE_SECONDS: float = 0.55
var _quake_camera: Camera2D
var _quake_base_offset := Vector2.ZERO
var _quake_active: bool = false
var _quake_elapsed: float = 0.0
var _quake_impact_elapsed: float = -1.0
var _quake_release_elapsed: float = -1.0
var _impact_elapsed: float = 0.0
var _impact_active: bool = false
var _impact_bolt: Node2D
var _impact_flash_layer: CanvasLayer
var _impact_flash: ColorRect

func begin(previous: Node) -> void:
	enc = previous
	stage = enc.stage
	room = enc.room
	switcher = enc.switcher
	if not is_instance_valid(switcher):
		push_error("[TOMYRIS] Missing CharacterSwitcher")
		return
	_intro_music = BossMusicPlayer.start_intro(self, preload("res://Assets/Audio/Queen_Phase_1.mp3"))
	hostiles = Node2D.new()
	hostiles.name = "TomyrisCombatActors"
	hostiles.y_sort_enabled = true
	stage.add_child(hostiles)
	retry_popup = RetryPopup.instantiate()
	add_child(retry_popup)
	var label = retry_popup.get_node_or_null("Screen/Center/Panel/Stage")
	if label is Label:
		label.text = "MAP 3 - TOMYRIS"
	retry_popup.retry_requested.connect(_retry)
	enc.dialogue.speaker_changed.connect(_speaker_changed)
	_build_cursed_environment()
	await _party_staging()
	if not is_inside_tree():
		return
	state = State.DA1
	await enc._play_dialogue("tomyris_da1")
	if not is_inside_tree():
		return
	enc._remove_indicator()
	state = State.TRANSFORM
	await _dark_transformation()
	if not is_inside_tree() or not is_instance_valid(queen):
		_stop_earthquake()
		_stop_reveal_impact()
		return
	# Queue the whole formation before awaiting movement. All three heroes
	# start on the same physics tick and turn toward Tomyris together.
	var goals: Dictionary = {}
	for id in ["knight", "healer", "archer"]:
		goals[id] = _formation_c(id)
	await _walk_visuals(goals, true)
	if not is_inside_tree():
		return
	# The aftershock lasts for the actual group walk, then eases out.
	await _settle_earthquake()
	if not is_inside_tree() or not is_instance_valid(queen):
		return
	queen._face(room.global_position.x + 200.0)
	state = State.DA2
	enc._make_indicator(queen.global_position)
	await enc._play_dialogue("tomyris_da2")
	if not is_inside_tree():
		return
	enc._remove_indicator()
	await _load_combat(false)

func _scene_for(id: String) -> PackedScene:
	match id:
		"knight": return switcher.knight_scene
		"archer": return switcher.archer_scene
		"mage": return switcher.mage_scene
		"healer": return switcher.healer_scene
	return null

func _class_id(actor: Node) -> String:
	return actor.scene_file_path.get_file().get_basename().to_lower()

func _formation_a(id: String) -> Vector2:
	var offsets = {"knight":Vector2(-175,-102), "archer":Vector2(-70,-36),
		"mage":Vector2(-175,30), "healer":Vector2(-70,96)}
	return room.global_position + offsets[id]

func _formation_c(id: String) -> Vector2:
	var offsets = {"knight":Vector2(80,-100), "healer":Vector2(172,0), "archer":Vector2(80,100)}
	return room.global_position + offsets[id]

func _new_staging() -> void:
	staging = Node2D.new()
	staging.name = "BetrayalStaging"
	staging.y_sort_enabled = true
	stage.add_child(staging)

func _clone_visual(body: Node2D, at: Vector2, use_death: bool = false) -> Node2D:
	var source := body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var anchor := Node2D.new()
	staging.add_child(anchor)
	anchor.global_position = at
	if source == null or source.sprite_frames == null:
		return anchor
	var sprite := AnimatedSprite2D.new()
	sprite.name = "IdleVisual"
	sprite.sprite_frames = source.sprite_frames
	# The body can be an off-tree PackedScene instance, so use local transforms.
	sprite.transform = body.transform * source.transform
	sprite.position -= body.position
	sprite.offset = source.offset
	sprite.centered = source.centered
	sprite.flip_h = source.flip_h
	sprite.flip_v = source.flip_v
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anchor.add_child(sprite)
	if use_death and sprite.sprite_frames.has_animation(&"death"):
		sprite.play(&"death")
		if source.animation == &"death":
			sprite.set_frame_and_progress(source.frame, source.frame_progress)
			if not source.is_playing():
				sprite.pause()
	elif sprite.sprite_frames.has_animation(&"idle"):
		sprite.play(&"idle")
	return anchor

func _party_staging() -> void:
	_new_staging()
	var current = enc._active_players()
	var live_by_class: Dictionary = {}
	for player_id in [1, 2]:
		var player = current.get(player_id)
		if not is_instance_valid(player):
			# A respawn coroutine may be in flight; prefer the switcher's reference.
			player = switcher.get_character(player_id)
		if not is_instance_valid(player):
			active_classes[player_id] = "knight" if player_id == 1 else "archer"
			continue
		var id := _class_id(player)
		active_classes[player_id] = id
		live_by_class[id] = player
		switcher._save_class_state(player)
	for id in IDS:
		if live_by_class.has(id):
			var original = live_by_class[id]
			actors[id] = _clone_visual(original, original.global_position)
		else:
			var packed := _scene_for(id)
			if packed == null:
				push_error("[TOMYRIS] Missing class scene: " + id)
				continue
			var sample = packed.instantiate()
			actors[id] = _clone_visual(sample, _formation_a(id) + Vector2(-60,0))
			actors[id].modulate.a = 0.0
			create_tween().tween_property(actors[id], "modulate:a", 1.0, 0.25)
			sample.free()
	# Visual-only actors now replace the on-screen party. Retire real instances
	# to cancel any pending death/respawn coroutine; restore under loading.
	for player in live_by_class.values():
		player.hide()
		switcher._remove_character(player)
	switcher._characters.clear()
	enc._clear_player_projectiles()
	var goals: Dictionary = {}
	for id in actors:
		goals[id] = _formation_a(id)
	await _walk_visuals(goals, false)

func _walk_visuals(goals: Dictionary, face_left: bool) -> void:
	# A shared travel duration synchronizes both the start and arrival of
	# the visual actors. Each covers its own distance without teleporting.
	var longest_distance := 0.0
	var distances: Dictionary = {}
	for id in goals:
		var actor = actors.get(id)
		if not is_instance_valid(actor):
			continue
		var goal: Vector2 = goals[id]
		var distance: float = actor.global_position.distance_to(goal)
		distances[id] = distance
		longest_distance = maxf(longest_distance, distance)
	var duration := maxf(longest_distance / 125.0, 0.001)
	var elapsed := 0.0
	# Only visual stand-ins move here; their targets are inside the arena.
	# Paused time is excluded, and a timeout never snaps actor positions.
	while is_inside_tree() and elapsed < 8.0:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		var delta := get_physics_process_delta_time()
		elapsed += delta
		var all_arrived := true
		for id in goals:
			var actor = actors.get(id)
			if not is_instance_valid(actor):
				continue
			var goal: Vector2 = goals[id]
			var motion: Vector2 = goal - actor.global_position
			var sprite = actor.get_node_or_null("IdleVisual")
			if motion.length() > 0.01:
				all_arrived = false
				var speed := float(distances.get(id, 0.0)) / duration
				actor.global_position = actor.global_position.move_toward(goal, speed * delta)
				if sprite != null:
					if absf(motion.x) > 0.01:
						sprite.flip_h = motion.x < 0.0
					if sprite.sprite_frames.has_animation(&"walk") and sprite.animation != &"walk":
						sprite.play(&"walk")
		if all_arrived:
			break
	# Only turn the party toward its next speaker once group movement ends.
	for id in goals:
		var actor = actors.get(id)
		if is_instance_valid(actor):
			var sprite = actor.get_node_or_null("IdleVisual")
			if sprite != null:
				sprite.flip_h = face_left
				if sprite.sprite_frames.has_animation(&"idle"):
					sprite.play(&"idle")

func _speaker_changed(speaker: String) -> void:
	if state == State.DA1:
		var actor = actors.get(SPEAKERS.get(speaker, ""))
		if is_instance_valid(actor):
			enc._make_indicator(actor.global_position + Vector2(0, 60))
	elif state == State.EPILOGUE:
		var actor = actors.get(SPEAKERS.get(speaker, ""))
		if is_instance_valid(actor):
			enc._make_indicator(actor.global_position + Vector2(0, 60))
		if speaker == "Sera":
			_focus_epilogue()
	elif state in [State.DA2, State.VICTORY, State.DEFEAT] and is_instance_valid(queen):
		enc._make_indicator(queen.global_position)

func _dark_transformation() -> void:
	var mage = actors.get("mage")
	if not is_instance_valid(mage):
		push_error("[TOMYRIS] Missing Mage visual.")
		return
	var at: Vector2 = mage.global_position
	_start_earthquake()
	var effect := AnimatedSprite2D.new()
	effect.name = "DarkTransformation"
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	effect.z_index = 20
	var frames := SpriteFrames.new()
	frames.add_animation(&"transform")
	frames.set_animation_speed(&"transform",10.0)
	frames.set_animation_loop(&"transform",false)
	for i in range(12):
		var frame := AtlasTexture.new()
		frame.atlas = TransformSheet
		frame.region = Rect2((i % 4) * 96, floori(float(i) / 4.0) * 96, 96, 96)
		frames.add_frame(&"transform",frame)
	effect.sprite_frames = frames
	effect.scale = Vector2.ONE * 2.0
	effect.offset = Vector2(0,-38)
	stage.add_child(effect)
	effect.global_position = at
	effect.frame_changed.connect(func():
		if effect.frame >= 6 and not _transformed:
			_reveal(at)
	)
	PhaseFrame.accent_move(effect, at + Vector2(0, -32), Color(0.51, 0.24, 0.68), 1.18)
	effect.play(&"transform")
	await effect.animation_finished
	if is_instance_valid(effect):
		effect.queue_free()
	if not _transformed:
		_reveal(at)

func _reveal(at: Vector2) -> void:
	if _transformed:
		return
	_transformed = true
	Sfx.play(Sfx.MAGIC, 0.55)
	var mage = actors.get("mage")
	if is_instance_valid(mage):
		mage.hide()
		mage.queue_free()
	actors.erase("mage")
	Recruitment.reveal_mage(get_tree().root)
	if switcher.mage_scene != null:
		switcher._class_states.erase(switcher.mage_scene.resource_path)
	for id in [1, 2]:
		if active_classes.get(id) == "mage":
			active_classes[id] = "knight" if id == 1 else "archer"
	cursed.show()
	_fit_exterior_vignette()
	_spawn_queen(at)
	_play_reveal_impact(at)
	print("[TOMYRIS] Betrayal revealed; Mage permanently removed.")

func _play_reveal_impact(at: Vector2) -> void:
	# Called once at animation frame 7 (index 6), after DA1 and at the map swap.
	_stop_reveal_impact()
	var viewport := get_viewport()
	if viewport == null:
		return
	# Strengthen the existing quake without resetting its phase or baseline.
	_quake_impact_elapsed = 0.0
	_impact_elapsed = 0.0
	_impact_active = true

	# A hard-edged lightning bolt in world space. It has no collision or damage.
	_impact_bolt = Node2D.new()
	_impact_bolt.name = "TomyrisRevealLightning"
	_impact_bolt.z_index = 24
	add_child(_impact_bolt)
	_impact_bolt.global_position = at
	var view := viewport.get_visible_rect()
	var canvas := viewport.get_canvas_transform()
	var target_screen := canvas * at
	var top_world := canvas.affine_inverse() * Vector2(target_screen.x, view.position.y - 24.0)
	var height := maxf(at.y - top_world.y, 180.0)
	var points := PackedVector2Array([
		Vector2(-33, -height), Vector2(11, -height * 0.78),
		Vector2(-18, -height * 0.61), Vector2(23, -height * 0.43),
		Vector2(-10, -height * 0.22), Vector2.ZERO
	])
	_reveal_bolt_line(points, 13.0, Color(0.30, 0.06, 0.48))
	_reveal_bolt_line(points, 7.0, Color(0.78, 0.35, 0.98))
	_reveal_bolt_line(points, 3.0, Color(0.97, 0.88, 1.0))
	var branch := PackedVector2Array([
		Vector2(-18, -height * 0.61), Vector2(-57, -height * 0.47),
		Vector2(-41, -height * 0.37), Vector2(-76, -height * 0.23)
	])
	_reveal_bolt_line(branch, 6.0, Color(0.51, 0.13, 0.79))
	_reveal_bolt_line(branch, 2.5, Color(0.91, 0.66, 1.0))

	# A single soft flash above the world, below GameplayHUD (6) / DialogueUI (9).
	_impact_flash_layer = CanvasLayer.new()
	_impact_flash_layer.name = "TomyrisRevealFlash"
	_impact_flash_layer.layer = 2
	add_child(_impact_flash_layer)
	_impact_flash = ColorRect.new()
	_impact_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_flash.color = Color(0.79, 0.55, 1.0, REVEAL_FLASH_ALPHA)
	_impact_flash_layer.add_child(_impact_flash)
	_impact_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var thunder := AudioStreamPlayer.new()
	thunder.name = "TomyrisRevealThunder"
	thunder.stream = RevealThunder
	thunder.volume_db = -8.0
	add_child(thunder)
	thunder.finished.connect(thunder.queue_free)
	thunder.play()
	_update_reveal_impact(0.0)

func _reveal_bolt_line(points: PackedVector2Array, width: float, tint: Color) -> void:
	var line := Line2D.new()
	line.points = points
	line.width = width
	line.default_color = tint
	line.antialiased = false
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_impact_bolt.add_child(line)

func _start_earthquake() -> void:
	_stop_earthquake()
	_quake_camera = get_viewport().get_camera_2d()
	if not is_instance_valid(_quake_camera):
		return
	_quake_base_offset = _quake_camera.offset
	_quake_elapsed = 0.0
	_quake_impact_elapsed = -1.0
	_quake_release_elapsed = -1.0
	_quake_active = true

func _update_earthquake(delta: float) -> void:
	if not _quake_active:
		return
	if not is_instance_valid(_quake_camera):
		_stop_earthquake()
		return
	_quake_elapsed += delta
	if _quake_impact_elapsed >= 0.0:
		_quake_impact_elapsed += delta
	if _quake_release_elapsed >= 0.0:
		_quake_release_elapsed += delta
		if _quake_release_elapsed >= QUAKE_RELEASE_SECONDS:
			_stop_earthquake()
			return
	# Continuous waves, rather than random per-frame offset jumps.
	var build := smoothstep(0.0, QUAKE_BUILD_SECONDS, _quake_elapsed)
	var impact := 0.0
	if _quake_impact_elapsed >= 0.0:
		var rise := smoothstep(0.0, 0.045, _quake_impact_elapsed)
		var decay := 1.0 - smoothstep(0.045, QUAKE_IMPACT_DECAY, _quake_impact_elapsed)
		impact = QUAKE_IMPACT_PIXELS * rise * decay
	var release := 1.0
	if _quake_release_elapsed >= 0.0:
		release = 1.0 - smoothstep(0.0, QUAKE_RELEASE_SECONDS, _quake_release_elapsed)
	var amplitude := (QUAKE_BASE_PIXELS * build + impact) * release
	var t := _quake_elapsed
	var displacement := Vector2(
		0.66 * sin(TAU * 8.0 * t) + 0.34 * sin(TAU * 13.0 * t + 0.8),
		0.72 * sin(TAU * 10.0 * t + 0.5) + 0.28 * sin(TAU * 16.0 * t)
	)
	var zoom := _quake_camera.zoom
	displacement /= Vector2(maxf(absf(zoom.x), 0.01), maxf(absf(zoom.y), 0.01))
	_quake_camera.offset = _quake_base_offset + displacement * amplitude
	_quake_camera.force_update_scroll()

func _settle_earthquake() -> void:
	if not _quake_active:
		return
	_quake_release_elapsed = 0.0
	while is_inside_tree() and _quake_active:
		await get_tree().process_frame

func _stop_earthquake() -> void:
	if _quake_active and is_instance_valid(_quake_camera):
		_quake_camera.offset = _quake_base_offset
		if _quake_camera.is_inside_tree():
			_quake_camera.force_update_scroll()
	_quake_active = false
	_quake_camera = null
	_quake_release_elapsed = -1.0
	_quake_impact_elapsed = -1.0

func _update_reveal_impact(delta: float) -> void:
	if not _impact_active:
		return
	_impact_elapsed += delta
	if _impact_elapsed >= REVEAL_IMPACT_SECONDS:
		_stop_reveal_impact()
		return
	if is_instance_valid(_impact_bolt):
		_impact_bolt.modulate.a = clampf(1.0 - (_impact_elapsed - 0.07) / 0.23, 0.0, 1.0)
	if is_instance_valid(_impact_flash):
		_impact_flash.color.a = REVEAL_FLASH_ALPHA * clampf(1.0 - _impact_elapsed / 0.20, 0.0, 1.0)

func _stop_reveal_impact() -> void:
	# Lightning/flash cleanup must not stop the ongoing earthquake.
	_impact_active = false
	if is_instance_valid(_impact_bolt):
		_impact_bolt.hide()
		_impact_bolt.queue_free()
	_impact_bolt = null
	if is_instance_valid(_impact_flash_layer):
		_impact_flash_layer.hide()
		_impact_flash_layer.queue_free()
	_impact_flash_layer = null
	_impact_flash = null

func _exit_tree() -> void:
	_stop_earthquake()
	_stop_reveal_impact()

func _spawn_queen(at: Vector2) -> void:
	queen = QueenScene.instantiate() as Queen
	queen.name = "Tomyris"
	queen.arena_bounds = room.get_global_rect()
	queen.corpse_lifetime = 0.0
	queen.phase_two_enabled = true
	queen.final_stand_enabled = true
	queen.cinematic_active = true
	var anchor := Marker2D.new()
	anchor.name = "HealthBarAnchor"
	anchor.position = Vector2(0,-48)
	queen.add_child(anchor)
	var bar = HealthbarScene.instantiate()
	bar.name = "Healthbar"
	bar.variant = 2
	bar.team_affiliation = 2
	bar.character_name = "Tomyris"
	bar.portrait_texture = Portrait
	queen.add_child(bar)
	queen.position = hostiles.to_local(at)
	hostiles.add_child(queen)
	queen._start_music(_intro_music)
	_intro_music = null
	queen.set_physics_process(false)
	queen.cinematic_active = true
	if queen.is_in_group("enemies"):
		queen.remove_from_group("enemies")
	queen.collision_shape.set_deferred("disabled",true)
	queen._face(room.global_position.x + 200.0)
	queen.curse_release_peak.connect(_restore_standard_map)
	queen.died.connect(_queen_died)
	room._encounter._register(queen)
	room.enemy_spawned.emit(queen)

func _build_cursed_environment() -> void:
	# The editable scene is instanced before Functions in Map_3.tscn so
	# the floor draws before world-space skill telegraphs at effective Z=0.
	var map_root: Node = stage.get_parent()
	cursed = map_root.get_node_or_null("CursedEnvironment") as Node2D
	if not is_instance_valid(cursed):
		# Compatibility with direct tests or older Map 3 scene variants.
		cursed = CursedEnvironmentScene.instantiate() as Node2D
		map_root.add_child(cursed)
		cursed.global_position = room.get_global_rect().get_center()
		map_root.move_child(cursed, stage.get_index())
	cursed.hide()
	background_vignette = cursed.get_node_or_null("ExteriorVignette") as Sprite2D
	_fit_exterior_vignette()

func _fit_exterior_vignette() -> void:
	if not is_instance_valid(background_vignette) or background_vignette.texture == null:
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var view := viewport.get_visible_rect()
	var texture_size := background_vignette.texture.get_size()
	# Map logical viewport pixels back into the world. This keeps the
	# vignette pinned to screen edges during camera moves, zoom and resize.
	var screen_transform := Transform2D(
		Vector2(view.size.x / texture_size.x, 0.0),
		Vector2(0.0, view.size.y / texture_size.y),
		view.position
	)
	background_vignette.global_transform = viewport.get_canvas_transform().affine_inverse() * screen_transform

func _process(delta: float) -> void:
	if not get_tree().paused:
		_update_earthquake(delta)
		_update_reveal_impact(delta)
	if is_instance_valid(cursed) and cursed.is_visible_in_tree():
		_fit_exterior_vignette()

func _load_combat(retrying: bool) -> void:
	_stop_earthquake()
	_stop_reveal_impact()
	state = State.LOADING
	var fade = FadeScene.instantiate()
	add_child(fade)
	await fade.fade(1.0,0.3).finished
	if not is_inside_tree():
		return
	var overlay = LoadingScreen.instantiate()
	add_child(overlay)
	await overlay.enter()
	if not is_inside_tree():
		return
	overlay.update_progress(0.2)
	if retrying:
		_cleanup_queen(false)
		await get_tree().process_frame
		_spawn_queen(_formation_a("mage"))
		queen.modulate.a = 0.0
	# Ensure all remaining reserve snapshots are full HP, too.
	for id in ["knight","archer","healer"]:
		var packed := _scene_for(id)
		if packed == null:
			continue
		if not switcher._class_states.has(packed.resource_path):
			var sample = packed.instantiate()
			var max_hp: int = int(sample.get("max_health"))
			switcher._class_states[packed.resource_path] = {"health":max_hp,"max_health":max_hp}
			sample.free()
		else:
			var snapshot: Dictionary = switcher._class_states[packed.resource_path]
			if snapshot.has("max_health"):
				snapshot["health"] = snapshot["max_health"]
	for player_id in [1,2]:
		var id: String = active_classes.get(player_id,"knight" if player_id == 1 else "archer")
		if id == "mage" or Recruitment.owner_of(get_tree().root,id) != player_id:
			id = "knight" if player_id == 1 else "archer"
		var packed := _scene_for(id)
		var parent = stage.get_node_or_null("Player%d" % player_id)
		if packed == null or parent == null:
			push_error("[TOMYRIS] Missing player scene or parent for P%d" % player_id)
			return
		var player = packed.instantiate()
		parent.add_child(player)
		if player.has_method("set_controller"):
			player.set_controller(player_id)
		var at := _formation_c(id)
		if not retrying and is_instance_valid(actors.get(id)):
			at = actors[id].global_position
		player.global_position = at
		start_points[player_id] = at
		if switcher._class_states.has(packed.resource_path):
			switcher._restore_class_state(player,switcher._class_states[packed.resource_path])
		player.set("health",player.get("max_health"))
		if player.has_method("_update_healthbar"):
			player._update_healthbar()
		var bar = player.get_node_or_null("Healthbar")
		if bar != null and bar.has_method("sync_immediate"):
			bar.sync_immediate()
		stage._apply_environment_collision(player)
		switcher._characters[player_id] = player
		enc._lock_physics(player)
		enc._face_and_idle(player,queen.global_position)
		active_classes[player_id] = id
		switcher.character_switched.emit(player_id,null,player)
	if is_instance_valid(staging):
		staging.hide()
		staging.queue_free()
	actors.clear()
	switcher._find_characters()
	overlay.update_progress(0.65)
	await enc._restore_camera()
	if not is_inside_tree():
		return
	room._set_walls(true)
	overlay.update_progress(1.0)
	await fade.fade(0.0,0.3).finished
	if not is_inside_tree():
		return
	await overlay.leave()
	if not is_inside_tree():
		return
	overlay.queue_free()
	fade.queue_free()
	if retrying and is_instance_valid(queen):
		await room._encounter.play_boss_spawn_warning(queen.global_position, hostiles)
		if not is_inside_tree() or not is_instance_valid(queen):
			return
		var reveal := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		reveal.tween_property(queen, "modulate:a", 1.0, 0.3)
		await reveal.finished
		if not is_inside_tree():
			return
	if enc.hud != null:
		await enc.hud.show_gameplay_hud()
	if not is_inside_tree():
		return
	queen.cinematic_active = false
	if not queen.is_in_group("enemies"):
		queen.add_to_group("enemies")
	queen.collision_shape.set_deferred("disabled",false)
	queen.set_physics_process(true)
	state = State.COMBAT
	enc._unlock_players()
	switcher.set_physics_process(true)
	print("[TOMYRIS] Combat active; Last Stand preserved.")

func _physics_process(_delta: float) -> void:
	if state != State.COMBAT or not is_instance_valid(queen) or queen.dead or queen.cinematic_active:
		return
	var current = enc._active_players()
	for id in [1,2]:
		if not current.has(id) or current[id].get("dead") != true:
			return
	state = State.DEFEAT
	GameStats.record_wipe()
	enc._lock_players()
	_stop_queen()
	# Preserve actual death locations and poses while cancelling respawn timers.
	_new_staging()
	for id in [1,2]:
		var player = current[id]
		active_classes[id] = _class_id(player)
		switcher._save_class_state(player)
		_clone_visual(player,player.global_position,true)
		player.hide()
		switcher._remove_character(player)
	switcher._characters.clear()
	call_deferred("_defeat")

func _stop_queen() -> void:
	if not is_instance_valid(queen):
		return
	queen.attack_id += 1
	queen._final_token += 1
	queen._final_busy = false
	queen.final_stand = false
	queen.cinematic_active = true
	queen.attack_target = null
	queen.attacking = false
	queen.velocity = Vector2.ZERO
	queen.target_groups = queen.target_groups.duplicate()
	queen.target_groups.clear()
	queen.set_physics_process(false)
	if queen.is_in_group("enemies"):
		queen.remove_from_group("enemies")
	queen.collision_shape.set_deferred("disabled",true)
	queen._clear_hazards()
	queen._remove_final_stand_timer()
	queen._remove_final_aura()
	queen._music_stop()
	if not queen.dead:
		queen.animated_sprite.play(queen.idle_animation)

func _cleanup_queen(keep: bool) -> void:
	if is_instance_valid(queen):
		queen._clear_hazards()
	for child in hostiles.get_children():
		if keep and child == queen:
			continue
		# Preserve the Queen's existing victory music after real death.
		if keep and child is AudioStreamPlayer and is_instance_valid(queen) and queen.dead:
			continue
		child.process_mode = Node.PROCESS_MODE_DISABLED
		if child.is_in_group("enemies"):
			child.remove_from_group("enemies")
		if child is CollisionObject2D:
			child.set_deferred("collision_layer",0)
			child.set_deferred("collision_mask",0)
		if child is Area2D:
			child.set_deferred("monitoring",false)
			child.set_deferred("monitorable",false)
		child.queue_free()
	enc._clear_player_statuses()
	enc._clear_player_projectiles()
	if not keep:
		queen = null

func _defeat() -> void:
	if state != State.DEFEAT:
		return
	_cleanup_queen(true)
	if enc.hud != null:
		await enc.hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	await enc._lock_camera()
	if not is_inside_tree():
		return
	enc._make_indicator(queen.global_position)
	await enc._play_dialogue("tomyris_defeat")
	if not is_inside_tree():
		return
	enc._remove_indicator()
	state = State.RETRY
	await retry_popup.show_retry()

func _retry() -> void:
	if state != State.RETRY:
		return
	GameStats.record_retry()
	await _load_combat(true)

func _restore_standard_map() -> void:
	# The original environment is still underneath this overlay. Do not
	# reload Map_3 or touch its completed encounters, walls or player state.
	if _standard_map_restored or not _transformed:
		return
	if not is_instance_valid(queen) or not queen.dead:
		return
	if state not in [State.COMBAT, State.VICTORY]:
		return
	if not is_instance_valid(cursed):
		return
	cursed.hide()
	_standard_map_restored = true
	print("[TOMYRIS] Curse lifted; standard Map 3 restored.")

func _queen_died(_enemy) -> void:
	# The original Queen script intercepts both false death and Last Stand.
	# Only a real final death emits Enemy.died.
	if state != State.COMBAT or not is_instance_valid(queen) or not queen.dead:
		return
	state = State.VICTORY
	GameStats.record_boss("tomyris")
	GameStats.stop_clock()
	enc._lock_players()
	call_deferred("_victory")

func _victory() -> void:
	# Fallback if death cinematic or dissolve was disabled in the Inspector.
	# Normal runs already restored the world at the flash peak.
	_restore_standard_map()
	_cleanup_queen(true)
	if enc.hud != null:
		await enc.hud.hide_gameplay_hud()
	if not is_inside_tree():
		return
	await enc._lock_camera()
	if not is_inside_tree():
		return
	if is_instance_valid(queen):
		enc._make_indicator(queen.global_position)
	await enc._play_dialogue("tomyris_victory")
	if not is_inside_tree():
		return
	enc._remove_indicator()
	# The final dialogue takes place in the restored arena. Keep inputs and
	# room camera locked throughout; never re-enter the combat state.
	await _epilogue()

func _epilogue_position(id: String) -> Vector2:
	var offsets := {
		"archer": Vector2(-104, -74),
		"knight": Vector2(104, -74),
		"healer": Vector2(0, 48)
	}
	var offset: Vector2 = offsets[id]
	return room.get_global_rect().get_center() + offset

func _epilogue() -> void:
	state = State.EPILOGUE
	var fade = FadeScene.instantiate()
	add_child(fade)
	await fade.fade(1.0, 0.3).finished
	if not is_inside_tree():
		return
	var overlay = LoadingScreen.instantiate()
	add_child(overlay)
	await overlay.enter()
	if not is_inside_tree():
		return
	overlay.update_progress(0.2)
	_restore_standard_map()
	# Stage three living visual stand-ins even when a reserve class or a
	# player is dead. These have no input, hitboxes, skills or respawn logic.
	_new_staging()
	staging.name = "FinalPartyStaging"
	actors.clear()
	var current: Dictionary = enc._active_players()
	for id in ["archer", "knight", "healer"]:
		var packed := _scene_for(id)
		if packed == null:
			push_error("[TOMYRIS] Missing epilogue scene: " + id)
			continue
		var sample := packed.instantiate() as Node2D
		if sample == null:
			continue
		var actor := _clone_visual(sample, _epilogue_position(id))
		actor.name = id.capitalize()
		actors[id] = actor
		sample.free()
		_epilogue_face(id, id != "archer")
	# Remove actual bodies before revealing the staged scene, including any
	# respawning reference. No duplicate actors remain on screen.
	for player_id in [1, 2]:
		var player = current.get(player_id)
		if not is_instance_valid(player):
			player = switcher.get_character(player_id)
		if is_instance_valid(player) and player.get_parent() != null:
			player.hide()
			switcher._remove_character(player)
	switcher._characters.clear()
	enc._clear_player_projectiles()
	# Retain root-owned victory music until Sera speaks; remove the corpse
	# and any remaining hostile visuals behind the loading screen.
	if is_instance_valid(queen):
		queen.hide()
	if is_instance_valid(enc.camera):
		enc.camera.force_update_scroll()
	overlay.update_progress(0.8)
	await get_tree().create_timer(0.8, false).timeout
	if not is_inside_tree():
		return
	overlay.update_progress(1.0)
	await fade.fade(0.0, 0.3).finished
	await overlay.leave()
	if not is_inside_tree():
		return
	overlay.queue_free()
	fade.queue_free()
	await enc._play_dialogue("final_da1")
	if not is_inside_tree():
		return
	enc._remove_indicator()
	# If the dialogue was skipped before Sera, still play the final beat.
	_focus_epilogue()
	_epilogue_face("healer", false)
	await get_tree().create_timer(1.5, false).timeout
	if not is_inside_tree():
		return
	await _show_ending()

func _epilogue_face(id: String, face_left: bool) -> void:
	var actor = actors.get(id)
	if not is_instance_valid(actor):
		return
	var sprite := actor.get_node_or_null("IdleVisual") as AnimatedSprite2D
	if sprite != null:
		sprite.flip_h = face_left
		if sprite.sprite_frames.has_animation(&"idle"):
			sprite.play(&"idle")

func _focus_epilogue() -> void:
	# Dialogue pages can emit speaker_changed more than once per speaker.
	if _epilogue_focus_started:
		return
	_epilogue_focus_started = true
	var camera := enc.camera as Camera2D
	var healer = actors.get("healer")
	if is_instance_valid(camera) and is_instance_valid(healer):
		var focus := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		focus.tween_property(camera, "zoom", camera.zoom * 1.16, 2.0)
		focus.tween_property(camera, "global_position",
			camera.global_position.lerp(healer.global_position, 0.35), 2.0)
	# Screen-space vignette below the dialogue lowerbox (layer 9).
	var layer := CanvasLayer.new()
	layer.name = "EpilogueVignette"
	layer.layer = 2
	add_child(layer)
	_epilogue_vignette = TextureRect.new()
	_epilogue_vignette.texture = EpilogueVignette
	_epilogue_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_epilogue_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_epilogue_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_epilogue_vignette.modulate.a = 0.0
	layer.add_child(_epilogue_vignette)
	_epilogue_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_tween().tween_property(_epilogue_vignette, "modulate:a", 0.30, 2.0)
	# Victory music is deliberately root-owned by queen.gd. Match that stream,
	# rather than fading unrelated audio, settings or the Master bus.
	if is_instance_valid(queen) and queen.victory_music != null:
		for child in get_tree().root.get_children():
			if child is AudioStreamPlayer and child.stream == queen.victory_music and child.playing:
				var music := child as AudioStreamPlayer
				var music_fade := create_tween()
				music_fade.tween_property(music, "volume_db", -60.0, 2.0)
				music_fade.tween_callback(func():
					if is_instance_valid(music):
						music.stop()
						music.queue_free()
				)

func _show_ending() -> void:
	var fade = FadeScene.instantiate()
	add_child(fade)
	await fade.fade(1.0, 1.0).finished
	if not is_inside_tree():
		return
	state = State.COMPLETE
	room._encounter.is_cleared = true
	room._on_cleared()
	GameStats.finish_run()
	# The results read the finalized snapshot without changing scoring or
	# gameplay state. Keep the existing black fade underneath the new layer.
	var results := preload("res://Scenes/UI/FinalResults.tscn").instantiate()
	add_child(results)
