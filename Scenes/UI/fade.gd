extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect

func _ready() -> void:
	layer = 10
	color_rect.color = Color.BLACK
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	color_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color_rect.modulate.a = 0.0

func fade(target_alpha: float, duration: float = 0.3) -> Tween:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(color_rect, "modulate:a", target_alpha, duration)
	return tween

func change_scene_with_fade(scene_path: String) -> Error:
	# The validated team-name confirmation already calls this entry point.
	# Route only the menu-to-Map-1 start through the persistent loading screen.
	if _map_loading:
		return ERR_BUSY
	var current: Node = get_tree().current_scene
	if current != null and current.scene_file_path == MAIN_MENU and scene_path in [MAP1, MAP1_BINARY]:
		return await load_map_with_screen(scene_path, get_tree().paused)
	if current != null and current.scene_file_path == MAP2 and scene_path == MAP3:
		return await load_map_with_screen(scene_path, get_tree().paused)
	print("Fading to black...")
	await fade(1.0, 0.3).finished

	print("Changing scene...")
	var tree: SceneTree = get_tree()
	var error: Error = tree.change_scene_to_file(scene_path)

	if error != OK:
		push_error("Failed to change scene: " + str(error))
		await fade(0.0, 0.3).finished
		return error

	# Wait until Godot finishes processing the scene change.
	while tree.current_scene == null or tree.current_scene.scene_file_path != scene_path:
		await tree.process_frame

	print("Gameplay loaded. Fading in...")
	await fade(0.0, 0.3).finished

	print("Fade-in complete!")
	return OK


# Menu-to-Map-1 and map-to-map loading. This autoload survives scene changes.
signal map_loading_finished
const MapLoadingScreen = preload("res://Scenes/UI/LoadingScreen.tscn")
const StoryRecruitment = preload("res://Scripts/Systems/story_recruitment.gd")
const Map3OpeningArrival = preload("res://Scripts/Levels/Map_3/opening_arrival.gd")
const MAP1 := "res://Scenes/Map_1/Map_1.tscn"
const MAP1_BINARY := "res://Scenes/Map_1/Map_1.scn"
const MAP2 := "res://Scenes/Map_2/map_2.tscn"
const MAP3 := "res://Scenes/Map_3/Map_3.tscn"
const MAIN_MENU := "res://Scenes/UI/Main_menu.tscn"
var _map_loading: bool = false

func is_map_loading() -> bool:
	return _map_loading

func supports_map_loading(source: String, destination: String) -> bool:
	return (source == MAIN_MENU and destination in [MAP1, MAP1_BINARY]) or (source in [MAP1, MAP1_BINARY] and destination == MAP2) or (source == MAP2 and destination == MAP3)

func wait_for_map_loading() -> void:
	while _map_loading:
		await map_loading_finished

func load_map_with_screen(destination: String, previous_pause: bool) -> Error:
	var tree: SceneTree = get_tree()
	if _map_loading:
		return ERR_BUSY
	if tree.current_scene == null or not supports_map_loading(tree.current_scene.scene_file_path, destination):
		return ERR_INVALID_PARAMETER
	if tree.current_scene.scene_file_path in [MAP1, MAP1_BINARY] and destination == MAP2 and not StoryRecruitment.switching_unlocked(tree.root):
		return await _enter_map2_opening(previous_pause)
	# Map 3 reveals the opening dialogue before showing its local loading UI.
	if tree.current_scene.scene_file_path == MAP2 and destination == MAP3:
		return await Map3OpeningArrival.enter(self, destination, previous_pause)
	_map_loading = true
	tree.paused = true
	var overlay = MapLoadingScreen.instantiate()
	add_child(overlay)
	await overlay.enter()
	while true:
		# Start after the overlay is visible; polling yields every process frame.
		var request_error: Error = ResourceLoader.load_threaded_request(destination, "PackedScene")
		var load_error: Error = request_error
		var packed: PackedScene = null
		if request_error == OK:
			while true:
				var progress: Array = []
				var status := ResourceLoader.load_threaded_get_status(destination, progress)
				if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					overlay.update_progress(float(progress[0]) if not progress.is_empty() else 0.0, not progress.is_empty())
					await tree.process_frame
				elif status == ResourceLoader.THREAD_LOAD_LOADED:
					packed = ResourceLoader.load_threaded_get(destination) as PackedScene
					load_error = OK if packed != null else ERR_CANT_OPEN
					break
				else:
					# Consume a failed completed request so Retry can issue a new one.
					if status == ResourceLoader.THREAD_LOAD_FAILED:
						ResourceLoader.load_threaded_get(destination)
					load_error = ERR_CANT_OPEN
					break
		if packed != null and load_error == OK:
			overlay.update_progress(1.0)
			load_error = tree.change_scene_to_packed(packed)
			if load_error == OK:
				await tree.scene_changed
				# PlayerSpawn waits two process frames in the supplied maps.
				# These are initialization frames, not an artificial display delay.
				for frame in range(3):
					await tree.process_frame
				await overlay.leave()
				_finish_map_loading(overlay, previous_pause)
				return OK
		push_error("[LOADING] Could not load %s (error %d)" % [destination, load_error])
		overlay.show_failure()
		var action: String = await overlay.recovery_selected
		if action == "retry":
			overlay.prepare()
			continue
		# Emergency escape only. Normal menu navigation still uses the old fade.
		color_rect.modulate.a = 1.0
		var menu_error: Error = tree.change_scene_to_file(MAIN_MENU)
		if menu_error != OK:
			color_rect.modulate.a = 0.0
			continue
		await tree.scene_changed
		await overlay.leave()
		_finish_map_loading(overlay, false)
		await fade(0.0, 0.3).finished
		return ERR_CANT_OPEN
	return ERR_CANT_OPEN

func _finish_map_loading(overlay: Node, previous_pause: bool) -> void:
	overlay.queue_free()
	_map_loading = false
	get_tree().paused = previous_pause
	map_loading_finished.emit()

# Map 2 first arrival: prepare the scene behind black, then reveal its opening.
# The Map 2 controller presents the existing LoadingScreen AFTER the dialogue.
func _enter_map2_opening(previous_pause: bool) -> Error:
	var tree := get_tree()
	_map_loading = true
	tree.paused = true
	var arrival_state := _capture_map2_arrival_state(tree.current_scene)
	await fade(1.0, 0.3).finished
	var load_error := ResourceLoader.load_threaded_request(MAP2, "PackedScene")
	var packed: PackedScene
	if load_error == OK:
		while true:
			var status := ResourceLoader.load_threaded_get_status(MAP2)
			if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await tree.process_frame
			elif status == ResourceLoader.THREAD_LOAD_LOADED:
				packed = ResourceLoader.load_threaded_get(MAP2) as PackedScene
				if packed == null:
					load_error = ERR_CANT_OPEN
				break
			else:
				if status == ResourceLoader.THREAD_LOAD_FAILED:
					ResourceLoader.load_threaded_get(MAP2)
				load_error = ERR_CANT_OPEN
				break
	if load_error == OK:
		load_error = tree.change_scene_to_packed(packed)
		if load_error == OK:
			await tree.scene_changed
			_apply_map2_arrival_state(tree.current_scene, arrival_state)
			for frame in range(3):
				await tree.process_frame
	await fade(0.0, 0.3).finished
	_map_loading = false
	tree.paused = previous_pause
	map_loading_finished.emit()
	if load_error != OK:
		push_error("[MAP 2 OPENING] Arrival failed: %d" % load_error)
	return load_error

# Map 1 only permits living Knight/Archer at the exit. Carry their authored
# health and remaining skill/switch cooldown fields across the scene boundary.
# Do not carry transient attack animations, positions or combat objects.
func _capture_map2_arrival_state(map: Node) -> Dictionary:
	var result: Dictionary = {"players": {}, "switch_cooldowns": {}}
	for player in get_tree().get_nodes_in_group("players"):
		if not map.is_ancestor_of(player):
			continue
		var id: int = int(player.get("player_id"))
		if id not in [1, 2] or player.get("dead") == true:
			continue
		var entry: Dictionary = {"scene": player.scene_file_path}
		for property in player.get_property_list():
			var key: String = String(property["name"])
			if key in ["health", "max_health", "cooldowns", "attack_cooldowns", "paladin_cooldown_remaining"]:
				var value: Variant = player.get(key)
				entry[key] = value.duplicate(true) if value is Dictionary else value
		result["players"][id] = entry
	var switcher := map.get_node_or_null("Functions/CharacterSwitcher")
	if switcher != null:
		var cooldowns: Variant = switcher.get("_cooldowns")
		if cooldowns is Dictionary:
			result["switch_cooldowns"] = cooldowns.duplicate(true)
	return result

func _apply_map2_arrival_state(map: Node, state: Dictionary) -> void:
	for player in get_tree().get_nodes_in_group("players"):
		if not map.is_ancestor_of(player):
			continue
		var id: int = int(player.get("player_id"))
		var entry: Dictionary = state["players"].get(id, {})
		if entry.is_empty() or entry["scene"] != player.scene_file_path:
			continue
		for key in entry:
			if key != "scene":
				player.set(key, entry[key])
		if player.has_method("_update_healthbar"):
			player.call("_update_healthbar")
		var bar: Node = player.get_node_or_null("Healthbar")
		if bar != null and bar.has_method("sync_immediate"):
			bar.call("sync_immediate")
	var switcher := map.get_node_or_null("Functions/CharacterSwitcher")
	if switcher != null:
		switcher.set("_cooldowns", state["switch_cooldowns"])
