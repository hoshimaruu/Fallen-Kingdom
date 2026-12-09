extends Node
## Stage 3 continuation. Avarion owns the existing camera, player lock and dialogue.
const Recruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const QueenScene = preload("res://Scenes/Bosses/queen.tscn")
const Portrait = preload("res://Assets/UI/Healthbar/Portraits/tomyris.png")
const HealthbarScene = preload("res://Scenes/UI/Healthbar.tscn")
const RetryPopup = preload("res://Scenes/UI/StageRetryPopup.tscn")
const FadeScene = preload("res://Scenes/UI/Fade.tscn")
const LoadingScreen = preload("res://Scenes/UI/LoadingScreen.tscn")
const TransformSheet = preload("res://Assets/VFX/DarkTransformation/dark_transform_8bit.png")
const Env = "res://Assets/Environments/Map_3/QueenStage/"
const IDS = ["knight", "archer", "mage", "healer"]
const SPEAKERS = {"Aurelian":"knight", "Vaelis":"archer", "Elarith":"mage", "Sera":"healer"}
enum State { SETUP, DA1, TRANSFORM, DA2, LOADING, COMBAT, DEFEAT, RETRY, VICTORY, COMPLETE }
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
var _transformed := false

func begin(previous: Node) -> void:
	enc = previous
	stage = enc.stage
	room = enc.room
	switcher = enc.switcher
	if not is_instance_valid(switcher):
		push_error("[TOMYRIS] Missing CharacterSwitcher")
		return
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
		return
	# Queue the whole formation before awaiting movement. All three heroes
	# start on the same physics tick and turn toward Tomyris together.
	var goals: Dictionary = {}
	for id in ["knight", "healer", "archer"]:
		goals[id] = _formation_c(id)
	await _walk_visuals(goals, true)
	if not is_inside_tree():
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
	elif state in [State.DA2, State.VICTORY, State.DEFEAT] and is_instance_valid(queen):
		enc._make_indicator(queen.global_position)

func _dark_transformation() -> void:
	var mage = actors.get("mage")
	if not is_instance_valid(mage):
		push_error("[TOMYRIS] Missing Mage visual.")
		return
	var at: Vector2 = mage.global_position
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
	print("[TOMYRIS] Betrayal revealed; Mage permanently removed.")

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
	queen.set_physics_process(false)
	queen.cinematic_active = true
	if queen.is_in_group("enemies"):
		queen.remove_from_group("enemies")
	queen.collision_shape.set_deferred("disabled",true)
	queen._face(room.global_position.x + 200.0)
	queen.died.connect(_queen_died)
	room._encounter._register(queen)
	room.enemy_spawned.emit(queen)

func _build_cursed_environment() -> void:
	# All art is map-local and visual only. Cover the original Stage 3 viewport,
	# but preserve physical walls, navigation and the camera's actual room rect.
	cursed = Node2D.new()
	cursed.name = "CursedEnvironment"
	cursed.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Original map art is before Functions in the scene tree. Insert the
	# cursed art between them, not at the end of the root's children.
	# Functions is Z=1; several skill telegraphs are relative Z=-1 and
	# therefore draw at effective Z=0, just like this floor. Tree order
	# must put the floor first so those indicators stay visible.
	var map_root: Node = stage.get_parent()
	cursed.z_index = 0
	map_root.add_child(cursed)
	map_root.move_child(cursed, stage.get_index())
	var arena := room.get_global_rect()
	var width := arena.size.x
	var center := arena.get_center()
	# The dirt and vignette replace only the former flat backdrop. Keep this
	# behind the existing arena art, world indicators, characters and HUD.
	_build_exterior_background(arena)
	# Modular flooring. The tile texture has no baked collision.
	var tiles: Array[Texture2D] = []
	for i in range(1,5):
		tiles.append(load(Env + "floor_tile_%02d.png" % i) as Texture2D)
	var unit := 32.0
	for y in range(ceili(arena.size.y / unit)):
		for x in range(ceili(arena.size.x / unit)):
			var at := arena.position + Vector2(x,y)*unit
			var size := Vector2(minf(unit,arena.end.x-at.x),minf(unit,arena.end.y-at.y))
			_add_texture(tiles[(x*7+y*3)%4],at,size)
	# Keep masonry proportions: resize by one uniform factor, not stretching
	# the floor and castle together as a single screenshot.
	var art_scale := width / 1500.0
	var top_size := Vector2(1648,436) * art_scale
	_add_art("back_wall_and_sky.png",Vector2(center.x-top_size.x/2.0,arena.position.y-top_size.y),top_size)
	var front_size := Vector2(1648,174)*art_scale
	_add_art("foreground_parapet.png",Vector2(center.x-front_size.x/2.0,arena.end.y),front_size)
	_add_art("left_boundary.png",Vector2(arena.position.x-45,arena.position.y),Vector2(45,arena.size.y))
	_add_art("right_boundary.png",Vector2(arena.end.x,arena.position.y),Vector2(30,arena.size.y))
	var positions := [Vector2(.12,.18),Vector2(.31,.03),Vector2(.34,.68),Vector2(.65,.72),Vector2(.78,.18)]
	for i in range(5):
		var t: Texture2D = load(Env + "crack_%02d.png" % (i+1))
		_add_texture(t,arena.position+arena.size*positions[i],t.get_size()*art_scale)
	_add_art("ritual_sigil.png",arena.position+arena.size*Vector2(.68,.34),Vector2(175,138))
	cursed.hide()

func _build_exterior_background(arena: Rect2) -> void:
	var folder := Env + "Background/"
	var ground_texture := load(folder + "dirt_seamless.png") as Texture2D
	# Same world-space coverage as the previous sky backdrop, but tiled at
	# native size rather than stretching a small dirt patch across the map.
	var ground_size := Vector2(2800.0, 1800.0)
	var ground := Sprite2D.new()
	ground.name = "CursedDirt"
	ground.texture = ground_texture
	ground.centered = false
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground.region_enabled = true
	ground.region_rect = Rect2(Vector2.ZERO, ground_size)
	ground.region_filter_clip_enabled = false
	cursed.add_child(ground)
	ground.global_position = arena.get_center() - ground_size * 0.5

	# Decorative, non-colliding props. Coordinates are relative to the
	# physical combat rectangle; none are placed inside its playable area.
	# The side areas stay sparse, with the existing castle as the focal point.
	var placements: Array = [
		["dead_grass_01.png", Vector2(-278, 12), 1.0],
		["rock_single.png", Vector2(-105, 38), 0.9],
		["dead_grass_02.png", Vector2(-234, 116), 0.85],
		["rock_cluster_01.png", Vector2(-285, 235), 1.0],
		["dead_grass_03.png", Vector2(-153, 330), 1.05],
		["rock_single.png", Vector2(-255, 414), 0.8],
		["dead_grass_01.png", Vector2(-286, 530), 0.9],
		["rock_cluster_02.png", Vector2(arena.size.x + 205, 20), 0.9],
		["dead_grass_03.png", Vector2(arena.size.x + 288, 120), 1.0],
		["rock_cluster_01.png", Vector2(arena.size.x + 126, 270), 0.9],
		["dead_grass_02.png", Vector2(arena.size.x + 278, 355), 1.0],
		["rock_single.png", Vector2(arena.size.x + 190, 490), 0.85],
		["dead_grass_01.png", Vector2(arena.size.x + 95, 536), 0.9],
		["rock_single.png", Vector2(106, arena.size.y + 165), 0.85],
		["dead_grass_03.png", Vector2(arena.size.x - 126, arena.size.y + 155), 0.9],
	]
	for item in placements:
		var texture := load(folder + String(item[0])) as Texture2D
		if texture == null:
			continue
		var offset: Vector2 = item[1]
		_add_texture(texture, arena.position + offset, texture.get_size() * float(item[2]))

	# Draw after exterior props, before the arena floor and architecture.
	# This is deliberately not a CanvasLayer or screen-wide post-process:
	# the existing gameplay, outlines and HUD remain unaffected.
	background_vignette = Sprite2D.new()
	background_vignette.name = "ExteriorVignette"
	background_vignette.texture = load(folder + "vignette_1152x648.png") as Texture2D
	background_vignette.centered = false
	background_vignette.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	background_vignette.modulate.a = 0.9
	cursed.add_child(background_vignette)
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

func _process(_delta: float) -> void:
	if is_instance_valid(cursed) and cursed.is_visible_in_tree():
		_fit_exterior_vignette()

func _add_art(file: String, at: Vector2, dimensions: Vector2) -> void:
	_add_texture(load(Env+file) as Texture2D,at,dimensions)

func _add_texture(texture: Texture2D, at: Vector2, dimensions: Vector2) -> void:
	if texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = dimensions / texture.get_size()
	cursed.add_child(sprite)
	sprite.global_position = at

func _load_combat(retrying: bool) -> void:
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
	await _load_combat(true)

func _queen_died(_enemy) -> void:
	# The original Queen script intercepts both false death and Last Stand.
	# Only a real final death emits Enemy.died.
	if state != State.COMBAT or not is_instance_valid(queen) or not queen.dead:
		return
	state = State.VICTORY
	enc._lock_players()
	call_deferred("_victory")

func _victory() -> void:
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
	await enc._restore_camera()
	if not is_inside_tree():
		return
	state = State.COMPLETE
	room._encounter.is_cleared = true
	room._on_cleared()
	# Ending intentionally left separate. Keep the cursed arena and restored
	# player ownership while allowing exploration after the final dialogue.
	if enc.hud != null:
		await enc.hud.show_gameplay_hud()
	if is_inside_tree():
		enc._unlock_players()
