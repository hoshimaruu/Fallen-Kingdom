class_name Queen
extends Boss

# BOSS 4: THE QUEEN
# She never walks. She stands, casts, and teleports away from danger.
#
#   Fireball       (basic)     A fireball that damages and BURNS.
#   How Cold...    (skill)     Freezes every player in place for a moment, then
#                              slows them, and summons two bats whose bites slow.
#   Meteor Shower  (ultimate)  Below half health. Meteors fall where the players
#                              stand (and around them) and leave burning ground.
#                              It shares its cooldown with How Cold..., so once
#                              she is below half health she alternates the two.
#   Teleport                   Jumps away when a player gets too close, and now
#                              and then on her own to reposition.
#   Flame Burst                A player hugging her gets a warning ring, then a
#                              burst. Step out of the ring, she then teleports.
#
# PHASE TWO
#   Her first "death" is fake: a short cinematic, then she rises again. From then
#   on a shield protects her. She can only be hurt while EXPOSED, and a gold
#   arrow and timer above her head show when. See the Phase Two group.
#
# SHE WATCHES HOW YOU PLAY
#   Standing still ........ Fireball becomes a 3-way FAN, Meteor Shower drops a
#                           RING of meteors with a gap and then one in the middle.
#   Running around ........ Fireballs are aimed AHEAD of you (a little less than
#                           perfect), meteors land a bit ahead of you.
#   Staying far away ...... Fireball VOLLEY (three in a row) and a SWEEP of
#                           meteors marching towards you.
#   Hugging her ........... Flame Burst, then she teleports away.
#
# SHE CAN BE PUNISHED  (the reward for playing well)
#   After Meteor Shower she is exhausted: EXPOSED for a few seconds, she does
#   nothing and takes extra damage. Killing both of her bats quickly shatters
#   her guard the same way.
#
# Animations in the Queen's SpriteFrames (names can be changed in the Inspector):
#   idle, teleport, fireball, how_cold, meteor_shower, hurt, death
# Effects, also stored in the same SpriteFrames:
#   fireball_projectile, fireball_impact, frost_wave, frost_impact,
#   meteor_projectile, meteor_impact, burning_ground, teleport_particles

signal meteor_shower_started
signal bats_summoned(count: int)
signal false_death
signal phase_two_started

# =========================================================
# ANIMATIONS
# =========================================================

@export_group("Animations")
@export var teleport_animation: StringName = &"teleport"
@export var fireball_animation: StringName = &"fireball"
@export var how_cold_animation: StringName = &"how_cold"
@export var meteor_animation: StringName = &"meteor_shower"
@export var fireball_projectile_animation: StringName = &"fireball_projectile"
@export var fireball_impact_animation: StringName = &"fireball_impact"
@export var frost_wave_animation: StringName = &"frost_wave"
@export var frost_impact_animation: StringName = &"frost_impact"
@export var meteor_projectile_animation: StringName = &"meteor_projectile"
@export var meteor_impact_animation: StringName = &"meteor_impact"
@export var burning_ground_animation: StringName = &"burning_ground"
@export var teleport_particles_animation: StringName = &"teleport_particles"
@export var enraged_aura_animation: StringName = &"enraged_aura"

# =========================================================
# GENERAL
# =========================================================

@export_group("General")
# Global rectangle she, her bats and her meteors stay inside. Leave at size 0 to
# use the BattleRoom she is standing in. Walls are always avoided.
@export var arena_bounds: Rect2 = Rect2()
# Pause after any action. Raise it to make her slower.
@export var action_cooldown: float = 1.2
# 1.0 = normal. 1.5 = every cooldown 50% longer. Use it to balance the fight.
@export var cooldown_multiplier: float = 1.0

# =========================================================
# FIREBALL (basic attack)
# =========================================================

@export_group("Fireball")
@export var fireball_hit_frame: int = 5
@export var fireball_damage: int = 16
@export var fireball_speed: float = 230.0
@export var fireball_hit_radius: float = 14.0
@export var fireball_max_range: float = 650.0
# Where the fireball leaves the staff (facing right, before scaling).
@export var fireball_muzzle: Vector2 = Vector2(16.0, -26.0)
@export var fireball_cooldown: float = 3.5
# She only casts when a player is closer than this.
@export var cast_range: float = 500.0
@export var fireball_burn_damage: int = 3
@export var fireball_burn_interval: float = 0.5
@export var fireball_burn_duration: float = 3.0

# =========================================================
# HOW COLD... (skill)
# =========================================================

@export_group("How Cold")
@export var how_cold_hit_frame: int = 5
@export var how_cold_damage: int = 6
# Seconds the players cannot move.
@export var freeze_duration: float = 1.5
# After the freeze they move at this share of their speed (0.5 = half).
@export_range(0.1, 1.0) var slow_multiplier: float = 0.5
@export var slow_duration: float = 4.0
# Players farther away than this are not frozen.
@export var how_cold_range: float = 800.0
# Size of the frost ring that bursts out of her (1.0 = its normal size).
@export var frost_wave_scale: float = 3.0
@export var freeze_ring_color: Color = Color(0.45, 0.8, 1.0, 0.95)
@export var bat_scene: PackedScene
@export var bats_per_cast: int = 2
@export var max_bats: int = 2
@export var bat_spawn_distance: float = 60.0
@export var bats_die_with_queen: bool = true
# Shared by How Cold... and Meteor Shower.
@export var skill_cooldown: float = 14.0

# =========================================================
# METEOR SHOWER (ultimate)
# =========================================================

@export_group("Meteor Shower")
# She unlocks it below this share of her health.
@export_range(0.05, 1.0) var ultimate_health_ratio: float = 0.5
@export var meteor_start_frame: int = 5
@export var meteor_count: int = 9
@export var meteor_interval: float = 0.35
# Red warning circle on the ground before each meteor, so players can dodge.
@export var meteor_warning_time: float = 1.0
@export var meteor_fall_time: float = 0.45
# Where each meteor comes from, relative to where it lands.
@export var meteor_fall_offset: Vector2 = Vector2(-200.0, -200.0)
@export var meteor_radius: float = 70.0
@export var meteor_damage: int = 28
@export var meteor_burn_damage: int = 4
@export var meteor_burn_interval: float = 0.5
@export var meteor_burn_duration: float = 3.0
# Share of meteors that land on or beside a player (the rest land at random).
@export_range(0.0, 1.0) var meteor_aimed_share: float = 0.7
@export var meteor_aim_spread: float = 90.0
@export var burning_ground_duration: float = 5.0
@export var burning_ground_radius: float = 55.0
@export var burning_ground_tick: float = 0.5
@export var burning_ground_damage: int = 3
@export var burning_ground_burn_duration: float = 2.0

# =========================================================
# FLAME BURST (when a player hugs her)
# =========================================================

func _do_flame_burst(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(fireball_animation)

	animated_sprite.speed_scale = flame_burst_cast_speed
	flame_burst_cd_left = _cd(flame_burst_cooldown)

	_log("FLAME BURST")

	# The ring shows exactly where it will hit, and lasts as long as the charge.
	var warning_time: float = float(fireball_hit_frame) / (10.0 * flame_burst_cast_speed)
	_spawn_warning(global_position, flame_burst_radius, warning_time, Color(1.0, 0.45, 0.1))

	await _wait_hit_frame(fireball_hit_frame, id, has_anim)

	animated_sprite.speed_scale = 1.0

	if _aborted(id):
		return

	var blast: AnimatedSprite2D = _spawn_effect(fireball_impact_animation, global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale)

	if blast != null:
		blast.global_scale *= 2.2

	for victim in _hit_circle(global_position, flame_burst_radius, flame_burst_damage):
		StatusEffects.apply_burn(victim, _scaled(flame_burst_burn_damage), fireball_burn_interval, fireball_burn_duration)

	# Now she slips away.
	teleport_cd_left = 0.0

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown * 0.5))

	# Phase two: dodging the burst leaves her overheated.
	if phase_two:
		_expose(phase_two_exposed_after_burst)


func _spawn_warning(world_pos: Vector2, radius: float, duration: float, color: Color) -> void:
	var ring := GroundWarning.new()
	ring.radius = radius
	ring.duration = duration
	ring.color = color

	get_parent().add_child(ring)
	ring.global_position = world_pos


# =========================================================
# READING THE PLAYERS
# =========================================================

# Remembers how fast each player moves and how long they have stood still.
func _update_tracking(delta: float) -> void:
	if delta <= 0.0:
		return

	var seen: Array = []

	for player in _player_targets():
		var key: int = player.get_instance_id()
		seen.append(key)

		if not _track.has(key):
			_track[key] = {"pos": player.global_position, "vel": Vector2.ZERO, "still": 0.0}
			continue

		var entry: Dictionary = _track[key]
		var raw: Vector2 = (player.global_position - entry["pos"]) / delta

		entry["vel"] = (entry["vel"] as Vector2).lerp(raw, 0.2)
		entry["pos"] = player.global_position
		entry["still"] = float(entry["still"]) + delta if (entry["vel"] as Vector2).length() < still_speed else 0.0

	# Forget players that are gone.
	for key in _track.keys():
		if not seen.has(key):
			_track.erase(key)


func _velocity_of(player) -> Vector2:
	if not is_instance_valid(player) or not _track.has(player.get_instance_id()):
		return Vector2.ZERO

	return _track[player.get_instance_id()]["vel"]


func _speed_of(player) -> float:
	return _velocity_of(player).length()


func _still_time_of(player) -> float:
	if not is_instance_valid(player) or not _track.has(player.get_instance_id()):
		return 0.0

	return float(_track[player.get_instance_id()]["still"])


# =========================================================
# EXPOSED (the reward)
# =========================================================

func _expose(duration: float) -> void:
	if dead or duration <= 0.0:
		return

	var was_exposed: bool = exposed_left > 0.0
	exposed_left = maxf(exposed_left, duration)
	_exposed_total = maxf(exposed_left, 0.1)
	_since_exposed = 0.0
	animated_sprite.self_modulate = exposed_tint

	if not was_exposed:
		_log("EXPOSED for %.1fs" % duration)
		_float_text("EXPOSED!", Color(1.0, 0.9, 0.3))


func _tick_exposed(delta: float) -> void:
	if exposed_left <= 0.0:
		return

	exposed_left = maxf(exposed_left - delta, 0.0)

	if exposed_left <= 0.0:
		animated_sprite.self_modulate = Color.WHITE


func _on_bat_died(_bat) -> void:
	if _bat_window_left <= 0.0 or dead:
		return

	for bat in _wave_bats:
		if is_instance_valid(bat) and not bat.get("dead"):
			return

	# Every bat of this summon was killed in time.
	_bat_window_left = 0.0
	_log("BATS SHATTERED")
	_expose(phase_two_exposed_after_bats if phase_two else exposed_after_bats)


# Damage rules: nothing during the cinematic, nothing through the phase-two
# shield, extra while exposed, and the first death is not a real one.
func take_damage(damage: int, do_stagger: bool = false) -> void:
	if dead or cinematic_active or damage <= 0:
		return

	if phase_two and exposed_left <= 0.0:
		_show_immune()
		return

	if exposed_left > 0.0:
		damage = roundi(float(damage) * exposed_damage_multiplier)

	# The killing blow of phase one: she falls, then rises again.
	if phase_two_enabled and not phase_two and damage >= health:
		damage = health - 1

		if damage > 0:
			# The fall must not set off the enrage: it would flash red mid-cinematic.
			var rage: bool = enrage_enabled
			enrage_enabled = false
			super.take_damage(damage, false)
			enrage_enabled = rage

		_begin_false_death()
		return

	super.take_damage(damage, do_stagger)


func _show_immune() -> void:
	_shield_flash = 0.25

	if _immune_cooldown <= 0.0:
		_immune_cooldown = 0.7
		_float_text("SHIELDED", shield_color)


func _float_text(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 16)
	label.position = Vector2(-34.0, -92.0)
	label.z_index = 100
	add_child(label)

	var rise: Tween = label.create_tween()
	rise.set_parallel(true)
	rise.tween_property(label, "position:y", label.position.y - 26.0, 1.4)
	rise.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.7)
	rise.chain().tween_callback(label.queue_free)


# =========================================================
# MUSIC
# =========================================================

func _start_music() -> void:
	_music_started = true

	if boss_music == null:
		return

	var player := BossMusicPlayer.new()
	player.name = "QueenMusic"
	get_tree().root.add_child(player)
	player.setup(boss_music, music_bus, music_volume_db, music_phase_two_start, music_phase_two_loop_end)
	player.loop_phase_one = music_loop_phase_one
	player.loop_crossfade = music_loop_crossfade
	player.start(music_fade_in)
	_music = player

	# Already in phase two (for example after a debug jump): skip to that part.
	if phase_two:
		_music_phase_two()


# The lead-in to phase two: the music dips while she falls.
func _music_duck() -> void:
	if is_instance_valid(_music):
		_music.duck(music_cinematic_duck_db, 0.7)


# Crossfades the song into its second part.
func _music_phase_two() -> void:
	if _music_switched:
		return

	_music_switched = true

	if is_instance_valid(_music):
		_music.go_phase_two(music_switch_fade)


func _music_stop() -> void:
	if is_instance_valid(_music):
		_music.stop(music_fade_out)

	_music = null


# =========================================================
# PHASE TWO + CINEMATIC
# =========================================================

# Waits real seconds, even in slow motion or while the game is paused.
func _real_wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _begin_false_death() -> void:
	if cinematic_active:
		return

	cinematic_active = true

	# Cancels everything she was doing.
	var id: int = _begin_action(null)
	animated_sprite.speed_scale = 1.0
	exposed_left = 0.0
	animated_sprite.self_modulate = Color.WHITE
	_restore_after_teleport()
	_clear_hazards()

	_log("FALSE DEATH")
	false_death.emit()
	_music_duck()

	if cinematic_enabled:
		await _play_cinematic()
	else:
		if _has_animation(death_animation):
			animated_sprite.play(death_animation)
			await animated_sprite.animation_finished

		await _real_wait(0.6)

	if dead or not is_inside_tree():
		return

	_enter_phase_two(id)


# Removes everything she left in the arena, and her bats.
func _clear_hazards() -> void:
	for bat in bats:
		if is_instance_valid(bat) and bat.has_method("die"):
			bat.call("die")

	bats.clear()
	_wave_bats.clear()

	for node in get_parent().get_children():
		if node is Fireball or node is Meteor or node is GroundWarning or node is BurningGround:
			node.queue_free()


func _play_cinematic() -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	var focus: Vector2 = global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale
	var ui: Dictionary = _build_cinematic_ui()
	var layer: CanvasLayer = ui["layer"]
	var old_cam_pos: Vector2 = cam.global_position if cam != null else Vector2.ZERO
	var old_cam_zoom: Vector2 = cam.zoom if cam != null else Vector2.ONE
	var old_process_mode: Node.ProcessMode = process_mode

	# 1) She is struck down: everything goes into slow motion.
	if _has_animation(death_animation):
		animated_sprite.play(death_animation)

	Engine.time_scale = slow_motion_speed
	await _real_wait(0.9)
	Engine.time_scale = 1.0

	if not is_inside_tree():
		layer.queue_free()
		return

	# Let the fall finish.
	if animated_sprite.is_playing() and animated_sprite.animation == death_animation:
		await animated_sprite.animation_finished

	# 2) The world holds its breath.
	process_mode = Node.PROCESS_MODE_ALWAYS

	if pause_game_during_cinematic:
		get_tree().paused = true

	var bars: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	bars.tween_property(ui["top"], "position:y", 0.0, 0.7)
	bars.tween_property(ui["bottom"], "position:y", ui["bottom_y"], 0.7)

	if cam != null:
		bars.tween_property(cam, "global_position", focus, 1.1)
		bars.tween_property(cam, "zoom", old_cam_zoom * cinematic_zoom_factor, 1.1)

	await _real_wait(1.0)

	# 3) Her thoughts.
	for line in caption_lines:
		await _show_caption(ui["caption"], line)

	# 4) She rises: the fall played backwards, with fire and a shaking camera.
	_shake_camera(cam, 5.0, 1.2)
	_music_phase_two()

	if _has_animation(death_animation):
		animated_sprite.play_backwards(death_animation)

	var rise_fx: Node = _spawn_effect(meteor_impact_animation, global_position + Vector2(0.0, -6.0) * animated_sprite.global_scale)

	if rise_fx != null:
		rise_fx.process_mode = Node.PROCESS_MODE_ALWAYS
		rise_fx.global_scale *= 2.2

	var flash_tween: Tween = layer.create_tween()
	flash_tween.tween_property(ui["flash"], "color:a", 0.9, 0.12)
	flash_tween.tween_property(ui["flash"], "color:a", 0.0, 0.5)

	if animated_sprite.is_playing():
		await animated_sprite.animation_finished

	await _real_wait(0.2)

	# 5) The title.
	var title: Label = ui["title"]
	title.text = title_text
	title.pivot_offset = title.size * 0.5
	title.scale = Vector2(1.6, 1.6)

	var title_tween: Tween = layer.create_tween().set_parallel(true)
	title_tween.tween_property(title, "modulate:a", 1.0, 0.4)
	title_tween.tween_property(title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_shake_camera(cam, 3.0, 0.5)
	await _real_wait(1.8)

	var title_out: Tween = layer.create_tween()
	title_out.tween_property(title, "modulate:a", 0.0, 0.5)

	# 6) Back to the fight.
	var outro: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	outro.tween_property(ui["top"], "position:y", -ui["bar_height"], 0.6)
	outro.tween_property(ui["bottom"], "position:y", ui["screen_height"], 0.6)

	if cam != null:
		outro.tween_property(cam, "global_position", old_cam_pos, 0.7)
		outro.tween_property(cam, "zoom", old_cam_zoom, 0.7)

	await _real_wait(0.75)

	if cam != null:
		cam.offset = Vector2.ZERO

	layer.queue_free()
	get_tree().paused = false
	process_mode = old_process_mode


func _build_cinematic_ui() -> Dictionary:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)

	var size: Vector2 = get_viewport().get_visible_rect().size
	var bar_height: float = size.y * 0.14

	var top := ColorRect.new()
	top.color = Color.BLACK
	top.size = Vector2(size.x, bar_height)
	top.position = Vector2(0.0, -bar_height)
	layer.add_child(top)

	var bottom := ColorRect.new()
	bottom.color = Color.BLACK
	bottom.size = Vector2(size.x, bar_height)
	bottom.position = Vector2(0.0, size.y)
	layer.add_child(bottom)

	var flash := ColorRect.new()
	flash.color = Color(1.0, 1.0, 1.0, 0.0)
	flash.size = size
	layer.add_child(flash)

	var caption := Label.new()
	caption.size = Vector2(size.x, 40.0)
	caption.position = Vector2(0.0, size.y - bar_height * 0.72)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_color", Color(0.95, 0.9, 1.0))
	caption.modulate.a = 0.0
	layer.add_child(caption)

	var title := Label.new()
	title.size = Vector2(size.x, 80.0)
	title.position = Vector2(0.0, size.y * 0.2)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", title_color)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 10)
	title.modulate.a = 0.0
	layer.add_child(title)

	return {
		"layer": layer, "top": top, "bottom": bottom, "flash": flash,
		"caption": caption, "title": title,
		"bar_height": bar_height, "screen_height": size.y, "bottom_y": size.y - bar_height
	}


func _show_caption(caption: Label, line: String) -> void:
	caption.text = line

	var fade: Tween = caption.create_tween()
	fade.tween_property(caption, "modulate:a", 1.0, 0.45)
	await _real_wait(1.5)

	var out: Tween = caption.create_tween()
	out.tween_property(caption, "modulate:a", 0.0, 0.4)
	await _real_wait(0.45)


# A rumble on the camera (works while the game is paused).
func _shake_camera(cam: Camera2D, strength: float, duration: float) -> void:
	if cam == null:
		return

	var elapsed: float = 0.0

	while elapsed < duration and is_instance_valid(cam):
		cam.offset = Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
		await _real_wait(0.03)
		elapsed += 0.03

	if is_instance_valid(cam):
		cam.offset = Vector2.ZERO


func _enter_phase_two(id: int) -> void:
	phase_two = true
	cinematic_active = false

	health = maxi(1, int(max_health * phase_two_health_ratio))

	# A fresh start: phase-one rage is gone (it can trigger again), phase tint on.
	if is_instance_valid(_enrage_aura):
		_enrage_aura.queue_free()

	_enrage_aura = null

	if is_instance_valid(_enrage_sprite):
		_enrage_sprite.queue_free()

	if is_enraged:
		is_enraged = false

	base_modulate = phase_two_tint
	_refresh_color()

	_track.clear()
	fireball_cd_left = 2.0
	skill_cd_left = 4.0
	teleport_cd_left = 3.0
	flame_burst_cd_left = 5.0
	_last_skill_was_meteor = false
	_since_exposed = 0.0

	if not is_instance_valid(_indicator):
		var indicator := PhaseIndicator.new()
		indicator.queen = self
		indicator.z_index = 5
		add_child(indicator)
		_indicator = indicator

	_end_action(id, 1.2)
	_play_if_not(idle_animation)

	_music_phase_two()

	_log("PHASE TWO | HP: %d/%d" % [health, max_health])
	phase_two_started.emit()

	# She is open for a moment, so everyone sees how it works.
	_expose(phase_two_intro_window)


func _exit_tree() -> void:
	# Removed mid-fight (room reset, scene change): don't leave the song playing.
	if not dead:
		_music_stop()

	# Never leave the game paused or in slow motion if she disappears mid-scene.
	if cinematic_active:
		Engine.time_scale = 1.0

		if is_inside_tree():
			get_tree().paused = false


# =========================================================
# TELEPORT
# =========================================================

@export_group("Teleport")
# A player closer than this makes her jump away.
@export var teleport_trigger_distance: float = 90.0
@export var teleport_cooldown: float = 7.0
# She also teleports on her own every teleport_cooldown seconds.
@export var teleport_periodically: bool = true
@export var teleport_retry_time: float = 1.0
@export var teleport_min_jump: float = 140.0
@export var teleport_max_jump: float = 340.0
@export var teleport_candidates: int = 16
@export var teleport_safe_distance: float = 110.0
@export var teleport_ideal_distance: float = 260.0
# Frames of the teleport animation: she vanishes, moves, then reappears.
@export var teleport_vanish_frame: int = 3
@export var teleport_move_frame: int = 4
@export var teleport_return_frame: int = 6
@export_group("Adaptive Attacks")
# Standing still this long counts as camping.
@export var camp_time: float = 1.4
# A player faster than this counts as running.
@export var moving_speed: float = 55.0
@export var still_speed: float = 18.0
# How far ahead fireballs and meteors aim at a running player.
# 1.0 = perfect aim, lower is kinder. 0 = never leads.
@export_range(0.0, 1.0) var fireball_lead_strength: float = 0.75
@export_range(0.0, 1.0) var meteor_lead_strength: float = 0.35
@export var fan_count: int = 3
@export var fan_angle: float = 20.0
@export var volley_count: int = 3
@export var volley_gap: float = 0.28
# A player farther than this gets a volley and a sweep.
@export var far_distance: float = 320.0
@export_subgroup("Meteor patterns")
@export var ring_meteor_count: int = 7
@export var ring_radius: float = 150.0
@export var sweep_count: int = 7
@export var sweep_spacing: float = 85.0
@export var sweep_step_delay: float = 0.12

@export_group("Flame Burst")
@export var flame_burst_enabled: bool = true
@export var flame_burst_radius: float = 110.0
@export var flame_burst_damage: int = 18
@export var flame_burst_burn_damage: int = 3
@export var flame_burst_cooldown: float = 8.0
# 0.8 = she charges it a bit slower than a normal cast, so it can be dodged.
@export_range(0.4, 1.0) var flame_burst_cast_speed: float = 0.8

@export_group("Exposed")
# She takes this much more damage while exposed.
@export var exposed_damage_multiplier: float = 1.5
@export var exposed_after_meteor: float = 2.5
@export var exposed_after_bats: float = 3.0
# Kill every bat of one summon within this many seconds to expose her.
@export var bat_reward_window: float = 9.0
@export var exposed_tint: Color = Color(1.0, 0.9, 0.45, 1.0)
@export_group("Phase Two")
@export var phase_two_enabled: bool = true
# Health she comes back with, as a share of her maximum.
@export_range(0.1, 1.0) var phase_two_health_ratio: float = 0.6
# Colour of her sprite in phase two.
@export var phase_two_tint: Color = Color(0.85, 0.7, 1.0, 1.0)
# How long she is exposed right after rising, so everyone learns the rule.
@export var phase_two_intro_window: float = 3.0
# Skill cooldown in phase two (shorter than before: more meteors, more openings).
@export var phase_two_skill_cooldown: float = 10.0
# How long each opening lasts in phase two.
@export var phase_two_exposed_after_meteor: float = 3.5
@export var phase_two_exposed_after_bats: float = 4.0
@export var phase_two_exposed_after_burst: float = 2.0
# If she has not been exposed for this long, she tires and opens up by herself.
@export var guaranteed_window_every: float = 20.0
@export var guaranteed_window_time: float = 2.5
@export var shield_color: Color = Color(0.6, 0.4, 1.0, 1.0)
@export var exposed_indicator_color: Color = Color(1.0, 0.85, 0.3, 1.0)

@export_subgroup("Cinematic")
@export var cinematic_enabled: bool = true
# Freezes the rest of the game while the cinematic plays.
@export var pause_game_during_cinematic: bool = true
# Speed of the slow motion when she falls (0.2 = five times slower).
@export_range(0.05, 1.0) var slow_motion_speed: float = 0.2
# The camera zooms in by this much (1.5 = 50% closer).
@export var cinematic_zoom_factor: float = 1.5
@export var caption_lines: Array[String] = ["The Queen has fallen...", "...but a crown does not stay buried."]
@export var title_text: String = "THE QUEEN RISES"
@export var title_color: Color = Color(1.0, 0.85, 0.35, 1.0)
@export_group("Music")
# Drop ONE mp3/ogg here. Phase one plays from the start up to the split time
# below (and loops back to the start). Phase two starts at the split time
# and repeats between its start and its loop end.
@export var boss_music: AudioStream
# Where phase two begins in the song, in seconds (2:11 = 131).
@export var music_phase_two_start: float = 131.0
# Where phase two jumps back to its start, in seconds (2:23 = 143). 0 = the end of the song.
@export var music_phase_two_loop_end: float = 143.0
@export_range(-40.0, 6.0) var music_volume_db: float = -6.0
@export var music_bus: StringName = &"Master"
@export var music_fade_in: float = 1.5
@export var music_fade_out: float = 2.5
# Every loop point crossfades over this many seconds, so there is no click or gap.
@export var music_loop_crossfade: float = 0.8
# The jump to phase two is a crossfade of this length.
@export var music_switch_fade: float = 1.2
# How much quieter the music gets during the cinematic (in dB, negative).
@export_range(-60.0, 0.0) var music_cinematic_duck_db: float = -22.0
# Off: the music starts when she first sees a player. On: as soon as she exists.
@export var music_start_on_ready: bool = false
# Phase one repeats from the start if the fight lasts longer than its part of the song.
@export var music_loop_phase_one: bool = true
@export_group("")

var phase_two: bool = false
var _music = null
var _music_started: bool = false
var _music_switched: bool = false
var cinematic_active: bool = false
var flame_burst_cd_left: float = 0.0
var _since_exposed: float = 0.0
var _immune_cooldown: float = 0.0
var _shield_flash: float = 0.0
var _exposed_total: float = 1.0
var _indicator = null
var exposed_left: float = 0.0
var _bat_window_left: float = 0.0
var _wave_bats: Array = []
var _track: Dictionary = {}          # instance id -> {pos, vel, still}
var fireball_cd_left: float = 0.0
var skill_cd_left: float = 0.0
var teleport_cd_left: float = 0.0

var teleporting: bool = false
var bats: Array = []                 # untyped: members can be freed
var _last_skill_was_meteor: bool = true   # so the first skill is How Cold...
var _enrage_sprite = null


# =========================================================
# INNER CLASSES
# =========================================================

class Fireball extends Node2D:
	var queen = null
	var direction: Vector2 = Vector2.RIGHT
	var speed: float = 230.0
	var hit_radius: float = 14.0
	var max_range: float = 650.0
	var _travelled: float = 0.0

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(queen) or queen.dead:
			queue_free()
			return

		var step: Vector2 = direction * speed * delta
		var next_pos: Vector2 = global_position + step

		if queen._wall_between(global_position, next_pos):
			_explode(null)
			return

		global_position = next_pos
		_travelled += step.length()

		for candidate in queen._all_targets():
			if global_position.distance_to(candidate.global_position) <= hit_radius + queen.target_hit_slack:
				_explode(candidate)
				return

		if _travelled >= max_range:
			_explode(null)

	func _explode(victim) -> void:
		set_physics_process(false)

		if is_instance_valid(queen):
			queen._fireball_landed(global_position, victim)

		queue_free()


class PhaseIndicator extends Node2D:
	var queen = null

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(queen) or queen.dead or not queen.phase_two or queen.cinematic_active:
			return

		var t: float = Time.get_ticks_msec() / 1000.0
		var center := Vector2(0.0, -14.0)

		if queen.exposed_left > 0.0:
			# EXPOSED: a gold ring, a bobbing arrow and a timer bar. Hit her now.
			var gold: Color = queen.exposed_indicator_color
			var pulse: float = 0.5 + 0.5 * sin(t * 10.0)
			draw_arc(center, 19.0 + pulse * 2.0, 0.0, TAU, 32, Color(gold.r, gold.g, gold.b, 0.5 + 0.4 * pulse), 1.5)

			var tip := Vector2(0.0, -37.0 + sin(t * 8.0) * 2.0)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-6.0, -9.0), tip + Vector2(6.0, -9.0), tip]), gold)
			draw_rect(Rect2(tip + Vector2(-2.0, -17.0), Vector2(4.0, 8.0)), gold)

			var ratio: float = clampf(queen.exposed_left / maxf(queen._exposed_total, 0.1), 0.0, 1.0)
			draw_rect(Rect2(Vector2(-14.0, -58.0), Vector2(28.0, 3.0)), Color(0.0, 0.0, 0.0, 0.6))
			draw_rect(Rect2(Vector2(-14.0, -58.0), Vector2(28.0 * ratio, 3.0)), gold)
		else:
			# SHIELDED: a violet bubble. Nothing gets through.
			var violet: Color = queen.shield_color
			var flash: float = clampf(queen._shield_flash / 0.25, 0.0, 1.0)
			draw_circle(center, 21.0, Color(violet.r, violet.g, violet.b, 0.10 + 0.25 * flash))

			for i in 5:
				var start: float = t * 1.4 + TAU * float(i) / 5.0
				draw_arc(center, 21.0, start, start + 0.7, 8, Color(violet.r, violet.g, violet.b, 0.55 + 0.4 * flash), 1.5)


class GroundWarning extends Node2D:
	var radius: float = 100.0
	var duration: float = 0.6
	var color: Color = Color(1.0, 0.4, 0.1)
	var _time: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

		if _time >= duration:
			queue_free()

	func _draw() -> void:
		var progress: float = clampf(_time / maxf(duration, 0.05), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_time * 16.0)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, radius * progress, Color(color.r, color.g, color.b, 0.14 + 0.2 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.6 + 0.4 * pulse), 3.0)


class Meteor extends Node2D:
	var queen = null
	var warning_time: float = 1.0
	var fall_time: float = 0.45
	var fall_offset: Vector2 = Vector2(-200.0, -200.0)
	var radius: float = 70.0
	var _time: float = 0.0
	var _landed: bool = false
	var _rock: AnimatedSprite2D = null

	func _ready() -> void:
		z_index = -1
		_rock = queen._make_fx_sprite(queen.meteor_projectile_animation, true)

		if _rock != null:
			_rock.z_index = 60
			_rock.visible = false
			add_child(_rock)
			_rock.global_scale = queen.animated_sprite.global_scale
			_rock.position = fall_offset

	func _process(delta: float) -> void:
		if not is_instance_valid(queen):
			queue_free()
			return

		_time += delta
		queue_redraw()

		if _time < warning_time or _landed:
			return

		var k: float = clampf((_time - warning_time) / maxf(fall_time, 0.05), 0.0, 1.0)

		if _rock != null:
			_rock.visible = true
			_rock.position = fall_offset * (1.0 - k * k)

		if k >= 1.0:
			_landed = true
			queen._meteor_landed(global_position)
			queue_free()

	func _draw() -> void:
		var progress: float = clampf(_time / maxf(warning_time, 0.05), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)

		# A red circle on the ground that fills in as the meteor gets closer.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, radius * progress, Color(1.0, 0.25, 0.1, 0.12 + 0.18 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 0.3, 0.15, 0.55 + 0.4 * pulse), 2.5)


class BurningGround extends Node2D:
	var queen = null
	var radius: float = 55.0
	var duration: float = 5.0
	var tick: float = 0.5
	var damage: int = 3
	var burn_duration: float = 2.0
	var _time: float = 0.0
	var _tick_left: float = 0.0
	var _fire: AnimatedSprite2D = null

	func _ready() -> void:
		z_index = -1

		if is_instance_valid(queen):
			_fire = queen._make_fx_sprite(queen.burning_ground_animation, true)

			if _fire != null:
				add_child(_fire)
				_fire.global_scale = queen.animated_sprite.global_scale

	func _physics_process(delta: float) -> void:
		_time += delta

		if _time >= duration:
			queue_free()
			return

		# Fade away during the last second.
		modulate.a = clampf((duration - _time) / 1.0, 0.0, 1.0)

		_tick_left -= delta

		if _tick_left > 0.0:
			return

		_tick_left = tick

		for player in get_tree().get_nodes_in_group("players"):
			if not is_instance_valid(player) or player.get("dead") == true:
				continue

			if global_position.distance_to(player.global_position) > radius:
				continue

			# Standing in the fire keeps the burn going.
			StatusEffects.apply_burn(player, damage, tick, burn_duration)


# =========================================================
# HOOKS
# =========================================================

func _on_ready() -> void:
	super._on_ready()

	# She never walks.
	move_speed = 0.0

	var frames: SpriteFrames = animated_sprite.sprite_frames

	for anim_name in [teleport_animation, fireball_animation, how_cold_animation, meteor_animation,
			fireball_impact_animation, frost_wave_animation, frost_impact_animation,
			meteor_impact_animation, teleport_particles_animation]:
		if frames.has_animation(anim_name):
			frames.set_animation_loop(anim_name, false)

	for anim_name in [fireball_projectile_animation, meteor_projectile_animation,
			burning_ground_animation, enraged_aura_animation]:
		if frames.has_animation(anim_name):
			frames.set_animation_loop(anim_name, true)

	if bat_scene == null:
		push_warning("[Queen] bat_scene is empty: How Cold... will summon no bats.")


func _on_interrupted() -> void:
	animated_sprite.speed_scale = 1.0
	_restore_after_teleport()


func _on_death() -> void:
	super._on_death()
	_music_stop()
	exposed_left = 0.0
	animated_sprite.self_modulate = Color.WHITE
	animated_sprite.speed_scale = 1.0

	if is_instance_valid(_indicator):
		_indicator.queue_free()

	if is_instance_valid(_enrage_sprite):
		_enrage_sprite.queue_free()

	if bats_die_with_queen:
		for bat in bats:
			if is_instance_valid(bat) and bat.has_method("die"):
				bat.call("die")


# Every cooldown goes through here, so the enrage shortens all of them.
func _cd(seconds: float) -> float:
	return seconds * cooldown_multiplier * _enrage_cd_scale()


func _on_enrage() -> void:
	fireball_cd_left *= enrage_cooldown_multiplier
	skill_cd_left *= enrage_cooldown_multiplier
	teleport_cd_left *= enrage_cooldown_multiplier
	flame_burst_cd_left *= enrage_cooldown_multiplier

	# The aura animation from her sprite sheet, on top of the usual red glow.
	var aura: AnimatedSprite2D = _make_fx_sprite(enraged_aura_animation, true)

	if aura != null:
		aura.position = Vector2(0.0, -14.0)
		aura.z_index = -1
		add_child(aura)
		_enrage_sprite = aura


func _scaled(amount: int) -> int:
	return maxi(1, roundi(float(amount) * damage_multiplier))


# =========================================================
# MAIN LOOP
# =========================================================

func _physics_process(delta: float) -> void:
	_update_freeze(delta)

	# The boss theme starts when she first notices a player.
	if not _music_started and not dead and boss_music != null:
		if music_start_on_ready or find_nearest_target() != null:
			_start_music()

	attack_cd_left = maxf(attack_cd_left - delta, 0.0)
	fireball_cd_left = maxf(fireball_cd_left - delta, 0.0)
	skill_cd_left = maxf(skill_cd_left - delta, 0.0)
	teleport_cd_left = maxf(teleport_cd_left - delta, 0.0)
	flame_burst_cd_left = maxf(flame_burst_cd_left - delta, 0.0)
	_bat_window_left = maxf(_bat_window_left - delta, 0.0)

	_update_tracking(delta)
	_tick_exposed(delta)
	_immune_cooldown = maxf(_immune_cooldown - delta, 0.0)
	_shield_flash = maxf(_shield_flash - delta, 0.0)

	# Phase two: if she has stayed shielded too long, she tires and opens up.
	if phase_two and not cinematic_active and exposed_left <= 0.0 and not attacking:
		_since_exposed += delta

		if _since_exposed >= guaranteed_window_every:
			_expose(guaranteed_window_time)

	velocity = Vector2.ZERO

	if dead:
		return

	if frozen or attacking or hurt:
		return

	var target: Node2D = find_nearest_target()

	if target == null:
		_play_if_not(idle_animation)
		return

	_face(target.global_position.x)

	var distance: float = global_position.distance_to(target.global_position)

	# Exhausted: she just stands there, open to attack.
	if exposed_left > 0.0:
		_play_if_not(idle_animation)
		return

	# 1) A player too close: a burst with a warning ring, then she teleports away.
	if distance <= teleport_trigger_distance:
		if flame_burst_enabled and flame_burst_cd_left <= 0.0 and attack_cd_left <= 0.0 and _has_animation(fireball_animation):
			_do_flame_burst(target)
			return

		if teleport_cd_left <= 0.0:
			_do_teleport(target)
			return

	if attack_cd_left <= 0.0:
		# 2) The skill: How Cold... or, below half health, Meteor Shower.
		if skill_cd_left <= 0.0:
			var meteor_unlocked: bool = (
				(phase_two or health <= int(max_health * ultimate_health_ratio))
				and _has_animation(meteor_animation)
			)

			if meteor_unlocked and not _last_skill_was_meteor:
				_do_meteor_shower(target)
				return

			if _has_animation(how_cold_animation):
				_do_how_cold(target)
				return

			if meteor_unlocked:
				_do_meteor_shower(target)
				return

		# 3) Fireball.
		if fireball_cd_left <= 0.0 and distance <= cast_range:
			_do_fireball(target)
			return

	# 4) Now and then she repositions on her own.
	if teleport_periodically and teleport_cd_left <= 0.0:
		_do_teleport(target)
		return

	_play_if_not(idle_animation)


# =========================================================
# FIREBALL
# =========================================================

func _do_fireball(target) -> void:
	var mode: String = _pick_fireball_mode(target)
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(fireball_animation)

	fireball_cd_left = _cd(fireball_cooldown)

	_log("FIREBALL (%s)" % mode)

	await _wait_hit_frame(fireball_hit_frame, id, has_anim)

	if _aborted(id):
		return

	if _is_valid_target(target):
		match mode:
			"lead":
				_launch_fireball(_lead_point(target, fireball_lead_strength))
			"fan":
				var middle: float = float(fan_count - 1) * 0.5

				for i in fan_count:
					_launch_fireball(target.global_position, (float(i) - middle) * fan_angle)
			_:
				_launch_fireball(target.global_position)

	# A volley sends the extra fireballs one after another.
	if mode == "volley":
		for i in range(1, volley_count):
			await get_tree().create_timer(volley_gap).timeout

			if _aborted(id):
				return

			if _is_valid_target(target):
				_launch_fireball(target.global_position)

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


# Chooses the fireball by how the player is acting.
func _pick_fireball_mode(target) -> String:
	if _still_time_of(target) >= camp_time:
		return "fan"

	if _speed_of(target) >= moving_speed:
		return "lead"

	if global_position.distance_to(target.global_position) >= far_distance:
		return "volley"

	return "single"


# Where a running player will be when the fireball arrives (strength 1 = exact).
func _lead_point(target, strength: float) -> Vector2:
	var muzzle := Vector2(fireball_muzzle.x * _facing_x(), fireball_muzzle.y) * animated_sprite.global_scale
	var origin: Vector2 = global_position + muzzle
	var velocity_now: Vector2 = _velocity_of(target)
	var flight: float = origin.distance_to(target.global_position) / maxf(fireball_speed, 1.0)
	var predicted: Vector2 = target.global_position + velocity_now * flight * strength

	# One more pass with the better guess.
	flight = origin.distance_to(predicted) / maxf(fireball_speed, 1.0)
	predicted = target.global_position + velocity_now * minf(flight, 1.2) * strength

	return _clamp_to_arena(predicted, 20.0)


func _launch_fireball(aim_at: Vector2, angle_offset_degrees: float = 0.0) -> void:
	var muzzle := Vector2(fireball_muzzle.x * _facing_x(), fireball_muzzle.y) * animated_sprite.global_scale
	var origin: Vector2 = global_position + muzzle
	var direction: Vector2 = origin.direction_to(aim_at).rotated(deg_to_rad(angle_offset_degrees))

	if direction == Vector2.ZERO:
		direction = Vector2(_facing_x(), 0.0)

	var ball := Fireball.new()
	ball.queen = self
	ball.direction = direction
	ball.speed = fireball_speed
	ball.hit_radius = fireball_hit_radius
	ball.max_range = fireball_max_range
	ball.z_index = animated_sprite.z_index + 1

	var parent_node: Node = get_parent()
	parent_node.add_child(ball)
	ball.global_position = origin

	var sprite: AnimatedSprite2D = _make_fx_sprite(fireball_projectile_animation, true)

	if sprite != null:
		ball.add_child(sprite)
		sprite.global_scale = animated_sprite.global_scale
		sprite.rotation = direction.angle()


# Called by the fireball when it hits someone or a wall.
func _fireball_landed(world_pos: Vector2, victim) -> void:
	_spawn_effect(fireball_impact_animation, world_pos)

	if victim != null and _is_valid_target(victim):
		_hurt(victim, fireball_damage)
		StatusEffects.apply_burn(victim, _scaled(fireball_burn_damage), fireball_burn_interval, fireball_burn_duration)


# =========================================================
# SKILL: HOW COLD...
# =========================================================

func _do_how_cold(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(how_cold_animation)

	skill_cd_left = _cd(_skill_cooldown())
	_last_skill_was_meteor = false

	_log("HOW COLD...")

	await _wait_hit_frame(how_cold_hit_frame, id, has_anim)

	if _aborted(id):
		return

	_freeze_everyone()
	_summon_bats()

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))


func _freeze_everyone() -> void:
	var wave: AnimatedSprite2D = _spawn_effect(frost_wave_animation, global_position + Vector2(0.0, -12.0) * animated_sprite.global_scale)

	if wave != null:
		wave.global_scale *= frost_wave_scale

	for victim in _all_targets():
		if global_position.distance_to(victim.global_position) > how_cold_range:
			continue

		_hurt(victim, how_cold_damage)
		_spawn_effect(frost_impact_animation, victim.global_position + Vector2(0.0, -12.0))

		# Frozen in place first, slowed afterwards.
		StatusEffects.apply_root(victim, freeze_duration, freeze_ring_color)
		_slow_after_freeze(victim)


func _slow_after_freeze(victim) -> void:
	await get_tree().create_timer(freeze_duration + 0.05).timeout

	if is_instance_valid(victim):
		StatusEffects.apply_slow(victim, slow_multiplier, slow_duration)


func _summon_bats() -> void:
	if bat_scene == null:
		return

	_prune_bats()

	var spawned: int = 0
	_wave_bats.clear()

	for i in bats_per_cast:
		if bats.size() >= max_bats:
			break

		var bat = bat_scene.instantiate()
		var side: float = -1.0 if i % 2 == 0 else 1.0

		get_parent().add_child(bat)
		bat.global_position = _clamp_to_arena(global_position + Vector2(side * bat_spawn_distance, -24.0))
		_spawn_effect(teleport_particles_animation, bat.global_position)

		bats.append(bat)
		_wave_bats.append(bat)
		spawned += 1

		if bat.has_signal("died"):
			bat.died.connect(_on_bat_died)

	_bat_window_left = bat_reward_window

	_log("BATS SUMMONED: %d" % spawned)
	bats_summoned.emit(spawned)


func _prune_bats() -> void:
	var alive: Array = []

	for bat in bats:
		if is_instance_valid(bat) and not bat.get("dead"):
			alive.append(bat)

	bats = alive


# =========================================================
# ULTIMATE: METEOR SHOWER
# =========================================================

func _do_meteor_shower(target) -> void:
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(meteor_animation)
	var pattern: String = _pick_meteor_pattern(target)

	skill_cd_left = _cd(_skill_cooldown())
	_last_skill_was_meteor = true

	_log("METEOR SHOWER (%s)" % pattern)
	meteor_shower_started.emit()

	await _wait_hit_frame(meteor_start_frame, id, has_anim)

	if _aborted(id):
		return

	match pattern:
		"ring":
			await _meteor_ring(id, target)
		"sweep":
			await _meteor_sweep(id, target)
		_:
			await _meteor_aimed(id)

	if _aborted(id):
		return

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown))

	# The reward for surviving it: she is worn out for a moment.
	_expose(phase_two_exposed_after_meteor if phase_two else exposed_after_meteor)


func _skill_cooldown() -> float:
	return phase_two_skill_cooldown if phase_two else skill_cooldown


# Picks the meteor pattern by how the player is acting.
func _pick_meteor_pattern(target) -> String:
	if _still_time_of(target) >= camp_time:
		return "ring"

	if global_position.distance_to(target.global_position) >= far_distance and randf() < 0.7:
		return "sweep"

	return "aimed"


# Meteors on the players and around them (a little ahead of anyone running).
func _meteor_aimed(id: int) -> void:
	for i in meteor_count:
		if _aborted(id):
			return

		_launch_meteor(_pick_meteor_spot(i))
		await get_tree().create_timer(meteor_interval).timeout


# For a player standing still: a ring of meteors with ONE gap, then one in the
# middle. Leave through the gap.
func _meteor_ring(id: int, target) -> void:
	var center: Vector2 = target.global_position if _is_valid_target(target) else global_position
	var count: int = maxi(ring_meteor_count, 3)
	var gap: int = randi() % count
	var offset: float = randf() * TAU

	for k in count:
		if k == gap:
			continue

		_launch_meteor(_clamp_to_arena(center + Vector2.from_angle(offset + TAU * float(k) / float(count)) * ring_radius, 30.0))

		await get_tree().create_timer(0.06).timeout

		if _aborted(id):
			return

	await get_tree().create_timer(0.55).timeout

	if _aborted(id):
		return

	# The middle: whoever stays gets crushed. Other players still get aimed meteors.
	_launch_meteor(_clamp_to_arena(center, 30.0))

	for player in _player_targets():
		if player != target:
			_launch_meteor(_clamp_to_arena(player.global_position, 30.0))

	await get_tree().create_timer(meteor_interval * 2.0).timeout


# For a player far away: a line of meteors marching from her towards them.
# Step sideways.
func _meteor_sweep(id: int, target) -> void:
	var direction: Vector2 = global_position.direction_to(target.global_position) if _is_valid_target(target) else Vector2(_facing_x(), 0.0)

	for i in sweep_count:
		if _aborted(id):
			return

		_launch_meteor(_clamp_to_arena(global_position + direction * sweep_spacing * float(i + 1), 30.0))
		await get_tree().create_timer(sweep_step_delay).timeout

	# Plus a couple on the players so staying put is never safe.
	for player in _player_targets():
		if _aborted(id):
			return

		_launch_meteor(_clamp_to_arena(player.global_position + _velocity_of(player) * (meteor_warning_time + meteor_fall_time) * meteor_lead_strength, 30.0))

	await get_tree().create_timer(meteor_interval).timeout


func _player_targets() -> Array:
	var result: Array = []

	for candidate in _all_targets():
		if candidate.is_in_group("players"):
			result.append(candidate)

	return result


# The first meteors go on the players, then a mix of beside-them and random.
func _pick_meteor_spot(index: int) -> Vector2:
	var players: Array = _player_targets()
	var spot: Vector2 = global_position

	if not players.is_empty() and (index < players.size() or randf() < meteor_aimed_share):
		var chosen: Node2D = players[index % players.size()] if index < players.size() else players.pick_random()
		spot = chosen.global_position

		# A running player gets the meteor a little ahead of them.
		spot += _velocity_of(chosen) * (meteor_warning_time + meteor_fall_time) * meteor_lead_strength

		if index >= players.size():
			spot += Vector2.from_angle(randf() * TAU) * randf_range(0.0, meteor_aim_spread)
	else:
		var bounds: Rect2 = _allowed_bounds()

		if bounds.size != Vector2.ZERO:
			spot = Vector2(
				randf_range(bounds.position.x, bounds.end.x),
				randf_range(bounds.position.y, bounds.end.y)
			)
		else:
			spot = global_position + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 320.0)

	return _clamp_to_arena(spot, 30.0)


func _launch_meteor(world_pos: Vector2) -> void:
	var meteor := Meteor.new()
	meteor.queen = self
	meteor.warning_time = meteor_warning_time
	meteor.fall_time = meteor_fall_time
	meteor.fall_offset = meteor_fall_offset
	meteor.radius = meteor_radius

	get_parent().add_child(meteor)
	meteor.global_position = world_pos


# Called by a meteor when it lands.
func _meteor_landed(world_pos: Vector2) -> void:
	_spawn_effect(meteor_impact_animation, world_pos)

	for victim in _hit_circle(world_pos, meteor_radius, meteor_damage):
		StatusEffects.apply_burn(victim, _scaled(meteor_burn_damage), meteor_burn_interval, meteor_burn_duration)

	var fire := BurningGround.new()
	fire.queen = self
	fire.radius = burning_ground_radius
	fire.duration = burning_ground_duration
	fire.tick = burning_ground_tick
	fire.damage = _scaled(burning_ground_damage)
	fire.burn_duration = burning_ground_burn_duration

	get_parent().add_child(fire)
	fire.global_position = world_pos


# =========================================================
# TELEPORT
# =========================================================

func _do_teleport(target) -> void:
	var destination = _find_teleport_spot()

	if destination == null:
		teleport_cd_left = _cd(teleport_retry_time)
		return

	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(teleport_animation)

	teleport_cd_left = _cd(teleport_cooldown)

	_log("TELEPORT")

	await _wait_hit_frame(teleport_vanish_frame, id, has_anim)

	if _aborted(id):
		_restore_after_teleport()
		return

	_set_vanished(true)
	_spawn_effect(teleport_particles_animation, global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale)

	await _wait_hit_frame(teleport_move_frame, id, has_anim)

	if _aborted(id):
		_restore_after_teleport()
		return

	global_position = destination
	_spawn_effect(teleport_particles_animation, global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale)

	if _is_valid_target(target):
		_face(target.global_position.x)

	await _wait_hit_frame(teleport_return_frame, id, has_anim)

	_restore_after_teleport()

	if _aborted(id):
		return

	await _wait_anim_end(has_anim)

	if _aborted(id):
		return

	_end_action(id, _cd(action_cooldown * 0.5))


# While vanished she cannot be hit, targeted or bumped.
func _set_vanished(vanished: bool) -> void:
	teleporting = vanished
	collision_shape.set_deferred("disabled", vanished)

	if vanished:
		remove_from_group("enemies")
	elif not dead:
		add_to_group("enemies")


func _restore_after_teleport() -> void:
	if teleporting and not dead:
		_set_vanished(false)
	else:
		teleporting = false


# A spot inside the arena, away from walls and from the players, as close as
# possible to teleport_ideal_distance from the nearest player.
func _find_teleport_spot():
	var targets: Array = _all_targets()

	if targets.is_empty():
		return null

	var best = null
	var best_score: float = INF
	var bounds: Rect2 = _allowed_bounds()
	var start_angle: float = randf() * TAU
	var count: int = maxi(teleport_candidates, 1)

	for i in count:
		var angle: float = start_angle + TAU * float(i) / float(count)
		var jump: float = randf_range(teleport_min_jump, maxf(teleport_max_jump, teleport_min_jump))
		var spot: Vector2 = global_position + Vector2.from_angle(angle) * jump

		if bounds.size != Vector2.ZERO and not bounds.grow(-24.0).has_point(spot):
			continue

		if test_move(Transform2D(0.0, spot), Vector2.ZERO):
			continue

		if _wall_between(global_position, spot):
			continue

		var nearest: float = INF

		for candidate in targets:
			nearest = minf(nearest, spot.distance_to(candidate.global_position))

		if nearest < teleport_safe_distance:
			continue

		var score: float = absf(nearest - teleport_ideal_distance)

		if score < best_score:
			best_score = score
			best = spot

	return best


# =========================================================
# HELPERS
# =========================================================

# arena_bounds if you set it, otherwise the BattleRoom she is standing in.
func _allowed_bounds() -> Rect2:
	if arena_bounds.size != Vector2.ZERO:
		return arena_bounds

	for room in get_tree().get_nodes_in_group("battle_rooms"):
		if room.has_method("get_global_rect"):
			var rect: Rect2 = room.get_global_rect()

			if rect.has_point(global_position):
				return rect

	return Rect2()


func _clamp_to_arena(point: Vector2, margin: float = 24.0) -> Vector2:
	var bounds: Rect2 = _allowed_bounds()

	if bounds.size == Vector2.ZERO:
		return point

	var inner: Rect2 = bounds.grow(-margin)

	return Vector2(
		clampf(point.x, inner.position.x, inner.end.x),
		clampf(point.y, inner.position.y, inner.end.y)
	)


# true if a wall (map boundary or room wall) is between the two points. The
# players' own bodies are ignored.
func _wall_between(from: Vector2, to: Vector2) -> bool:
	var exclude: Array[RID] = [get_rid()]

	for player in get_tree().get_nodes_in_group("players"):
		if player is CollisionObject2D:
			exclude.append(player.get_rid())

	var query := PhysicsRayQueryParameters2D.create(from, to, 17)
	query.exclude = exclude

	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# A new AnimatedSprite2D playing one of the Queen's effect animations.
func _make_fx_sprite(anim_name: StringName, looping: bool) -> AnimatedSprite2D:
	if not _has_animation(anim_name):
		return null

	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = animated_sprite.sprite_frames
	sprite.animation = anim_name
	sprite.play(anim_name)

	return sprite
