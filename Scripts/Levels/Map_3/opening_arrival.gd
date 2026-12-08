extends RefCounted
## Called by the persistent Fade only for Map 2 -> Map 3.
## Mirrors first Map 2 arrival without an early LoadingScreen.
static func enter(fade, destination: String, previous_pause: bool) -> Error:
	var tree: SceneTree = fade.get_tree()
	if fade.is_map_loading():
		return ERR_BUSY
	fade._map_loading = true
	tree.paused = true
	await fade.fade(1.0, 0.3).finished
	var load_error: Error = ResourceLoader.load_threaded_request(destination, "PackedScene")
	var packed: PackedScene
	if load_error == OK:
		while true:
			var status := ResourceLoader.load_threaded_get_status(destination)
			if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await tree.process_frame
			elif status == ResourceLoader.THREAD_LOAD_LOADED:
				packed = ResourceLoader.load_threaded_get(destination) as PackedScene
				if packed == null:
					load_error = ERR_CANT_OPEN
				break
			else:
				if status == ResourceLoader.THREAD_LOAD_FAILED:
					ResourceLoader.load_threaded_get(destination)
				load_error = ERR_CANT_OPEN
				break
	if load_error == OK:
		load_error = tree.change_scene_to_packed(packed)
		if load_error == OK:
			await tree.scene_changed
			# Let normal PlayerSpawn and CharacterSwitcher initialization finish.
			for frame in range(3):
				await tree.process_frame
	await fade.fade(0.0, 0.3).finished
	fade._map_loading = false
	tree.paused = previous_pause
	fade.map_loading_finished.emit()
	if load_error != OK:
		push_error("[MAP 3 OPENING] Arrival failed: %d" % load_error)
	return load_error
