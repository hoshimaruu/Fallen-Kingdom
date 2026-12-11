class_name Queen
extends Boss

const PhaseFrame = preload("res://Scripts/Systems/boss_phase_frame.gd")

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
signal final_stand_started
signal final_stand_ended
# Emitted at the peak of the final warm-white flash, not on false death.
signal curse_release_peak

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
# Red warning circles are drawn squashed by this much. 1.0 = a true circle, which
# is exactly the area that hurts. Lower it (0.6) for the old "ground" look, but then
# the real hit area is taller than the drawing.
@export_range(0.3, 1.0) var warning_squash: float = 1.0

# =========================================================
# FIREBALL (basic attack)
# =========================================================

@export_group("Fireball")
## Fireball hit frame (zero-based animation index).
@export var fireball_hit_frame: int = 5
## Fireball damage in hit points.
@export var fireball_damage: int = 16
## Fireball speed in pixels per second.
@export var fireball_speed: float = 230.0
## Fireball hit radius in pixels.
@export var fireball_hit_radius: float = 14.0
## Fireball max range in pixels.
@export var fireball_max_range: float = 650.0
# Where the fireball leaves the staff (facing right, before scaling).
@export var fireball_muzzle: Vector2 = Vector2(16.0, -26.0)
## Fireball cooldown in seconds.
@export var fireball_cooldown: float = 3.5
# She only casts when a player is closer than this.
@export var cast_range: float = 500.0
## Fireball burn damage in hit points.
@export var fireball_burn_damage: int = 2
## Fireball burn interval in seconds.
@export var fireball_burn_interval: float = 0.5
## Fireball burn duration in seconds.
@export var fireball_burn_duration: float = 3.0

# =========================================================
# HOW COLD... (skill)
# =========================================================

@export_group("How Cold")
## How cold hit frame (zero-based animation index).
@export var how_cold_hit_frame: int = 5
## How cold damage in hit points.
@export var how_cold_damage: int = 6
# Seconds the players cannot move.
@export var freeze_duration: float = 1.5
# After the freeze they move at this share of their speed (0.5 = half).
@export_range(0.1, 1.0) var slow_multiplier: float = 0.5
## Slow duration in seconds.
@export var slow_duration: float = 4.0
# Players farther away than this are not frozen.
@export var how_cold_range: float = 800.0
# Size of the frost ring that bursts out of her (1.0 = its normal size).
@export var frost_wave_scale: float = 3.0
@export var freeze_ring_color: Color = Color(0.45, 0.8, 1.0, 0.95)
@export var bat_scene: PackedScene
## Bats per cast per activation.
@export var bats_per_cast: int = 2
## Maximum live bats from one Queen.
@export var max_bats: int = 2
## Bat spawn distance in pixels.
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
## Meteor start frame (zero-based animation index).
@export var meteor_start_frame: int = 5
## Meteor count per activation.
@export var meteor_count: int = 9
## Meteor interval in seconds.
@export var meteor_interval: float = 0.35
# Red warning circle on the ground before each meteor, so players can dodge.
@export var meteor_warning_time: float = 1.0
## Meteor fall time in seconds.
@export var meteor_fall_time: float = 0.45
# Where each meteor comes from, relative to where it lands.
@export var meteor_fall_offset: Vector2 = Vector2(-200.0, -200.0)
## Meteor radius in pixels.
@export var meteor_radius: float = 70.0
## Meteor damage in hit points.
@export var meteor_damage: int = 22
## Meteor burn damage in hit points.
@export var meteor_burn_damage: int = 3
## Meteor burn interval in seconds.
@export var meteor_burn_interval: float = 0.5
## Meteor burn duration in seconds.
@export var meteor_burn_duration: float = 3.0
# Share of meteors that land on or beside a player (the rest land at random).
@export_range(0.0, 1.0) var meteor_aimed_share: float = 0.7
## Meteor aim spread in pixels.
@export var meteor_aim_spread: float = 90.0
## Burning ground duration in seconds.
@export var burning_ground_duration: float = 5.0
## Burning ground radius in pixels.
@export var burning_ground_radius: float = 55.0
## Burning ground tick in seconds.
@export var burning_ground_tick: float = 0.5
## Burning ground damage in hit points.
@export var burning_ground_damage: int = 2
## Burning ground burn duration in seconds.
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

	Sfx.play(Sfx.FIRE_BURST)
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
	ring.squash = warning_squash
	ring.slack = target_hit_slack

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
	if dead or cinematic_active or final_stand or duration <= 0.0:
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
	if final_stand:
		_show_immune()
		return

	if phase_two and not _last_stand_survived and exposed_left <= 0.0:
		_show_immune()
		return

	if exposed_left > 0.0:
		damage = roundi(float(damage) * exposed_damage_multiplier)
	if phase_two and final_stand_enabled and not _last_stand_survived and damage >= health:
		health = 1
		_begin_final_stand()
		return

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

		if final_stand:
			_float_text("INVULNERABLE", final_stand_shield_color)
		else:
			_float_text("SHIELDED", shield_color)


# The font for every piece of text she shows.
func _ui_font() -> Font:
	if ui_font != null:
		return ui_font

	if not _ui_font_tried:
		_ui_font_tried = true

		if ui_font_path != "" and ResourceLoader.exists(ui_font_path):
			var loaded = load(ui_font_path)

			if loaded is Font:
				_ui_font_cache = loaded

	return _ui_font_cache


func _style_label(label: Label) -> void:
	var font: Font = _ui_font()

	if font != null:
		label.add_theme_font_override("font", font)


func _float_text(text: String, color: Color, start_y: float = -92.0) -> void:
	var label := Label.new()
	_style_label(label)
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 16)
	label.position = Vector2(-34.0, start_y)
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

func _start_music(intro: BossMusicPlayer = null) -> void:
	if _music_started:
		return
	_music_started = true
	if is_instance_valid(intro) and intro.stream == boss_music:
		intro.continue_into_combat(music_bus, music_volume_db, music_loop_crossfade, 0.0, music_loop_phase_one)
		_music = intro
		return
	if is_instance_valid(intro):
		intro.stop(0.2)

	if boss_music == null:
		return

	var player := BossMusicPlayer.new()
	player.name = "QueenMusic"
	get_tree().root.add_child(player)
	player.setup(boss_music, music_bus, music_volume_db, 0.0)
	player.loop_phase_one = music_loop_phase_one
	player.loop_crossfade = music_loop_crossfade
	player.start(music_fade_in)
	_music = player

	if (final_stand or _last_stand_survived) and final_stand_music != null:
		_music.change_track(final_stand_music, music_switch_fade)
	elif phase_two:
		_music_phase_two()


# The lead-in to phase two: the music dips while she falls.
func _music_duck() -> void:
	if is_instance_valid(_music):
		_music.duck(music_cinematic_duck_db, 0.7)


func _music_phase_two() -> void:
	if is_instance_valid(_music) and phase_two_music != null:
		_music.change_track(phase_two_music, music_switch_fade)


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

	PhaseFrame.finish_accent(self)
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


const FINAL_POOLS: Array = [
	["big_meteor", "spiral", "fire_nova", "blink"],
	["big_meteor", "spiral", "fire_nova", "blink", "meteor_ring", "frost_wail"],
	["twin_meteor", "spiral", "fire_nova", "blink", "meteor_ring", "meteor_sweep", "meteor_rain", "frost_wail"],
	["triple_meteor", "spiral_storm", "double_nova", "blink", "meteor_ring", "meteor_rain", "doom"],
]


# =========================================================
# LAST STAND (phase three)
# =========================================================
#
# Her last blow while she is exposed does not kill her. She drops to 1 HP, the
# fight "ends", and the heroes lower their weapons and WALK AWAY. Then she rises
# with nothing left to lose: for final_stand_duration seconds (150 = 2:30) she
# cannot be hurt and the players only have to SURVIVE. A timer counts down at the
# top of the screen. The longer it runs, the more desperate her moves get:
#
#   Tier 1 (first third)   ARMAGEDDON (one giant meteor), Fire Storm, Fire Nova,
#                          Shadow Step
#   Tier 2 (second third)  + Twin Meteors, Judgment (meteor ring), Meteor Road,
#                            How Cold... (slow + bats)
#   Tier 3 (last third)    + Heavens Fall (three giant meteors), Meteor Rain,
#                            Twin Nova, Fire Tempest (three-armed storm)
#
# Every move is telegraphed and she rests between moves, so it is hard but fair.
# Tune it with final_stand_intensity and final_stand_damage_scale.
# When the timer ends she collapses, her fire dies out and she is EXPOSED with a
# sliver of health: finish her.

func _begin_final_stand() -> void:
	if cinematic_active or final_stand:
		return

	PhaseFrame.finish_accent(self)
	cinematic_active = true
	_final_token += 1

	var id: int = _begin_action(null)
	animated_sprite.speed_scale = 1.0
	exposed_left = 0.0
	animated_sprite.self_modulate = Color.WHITE
	_restore_after_teleport()
	_clear_hazards()

	_log("LAST STAND")
	_music_duck()

	if cinematic_enabled:
		await _play_last_stand_cinematic()
	else:
		if _has_animation(death_animation):
			animated_sprite.play(death_animation)

		await _real_wait(1.2)

	if dead or not is_inside_tree():
		return

	_start_last_stand(id)


func _start_last_stand(id: int) -> void:
	final_stand = true
	cinematic_active = false
	health = 1
	final_stand_time_left = final_stand_duration

	_final_busy = false
	_final_rest_left = 1.6 / maxf(final_stand_intensity, 0.1)
	_final_since_big = 0
	_final_since_teleport = 0
	_final_stage = 0
	_final_last_move = ""
	_final_move_count = 0
	_final_extra_rest = 0.0

	# She burns with a red glow and her aura sprite.
	base_modulate = final_stand_tint
	_refresh_color()
	_add_final_aura()

	_end_action(id, 1.0)
	_play_if_not(idle_animation)

	if is_instance_valid(_music):
		if final_stand_music != null:
			_music.change_track(final_stand_music, music_switch_fade)
		else:
			_music.unduck(0.6)

	_create_final_stand_timer()
	_announce_final_move("SURVIVE!")

	_log("FINAL BATTLE | SURVIVE FOR %.0f SECONDS" % final_stand_duration)
	Sfx.play(Sfx.WARNING, 0.7)
	final_stand_started.emit()


func _add_final_aura() -> void:
	if is_instance_valid(_final_aura):
		return

	var aura: AnimatedSprite2D = _make_fx_sprite(enraged_aura_animation, true)

	if aura != null:
		aura.position = Vector2(0.0, -14.0)
		aura.z_index = -1
		aura.modulate = Color(1.0, 0.45, 0.35, 0.9)
		add_child(aura)
		_final_aura = aura


func _remove_final_aura() -> void:
	if is_instance_valid(_final_aura):
		_final_aura.queue_free()

	_final_aura = null


# ---------------------------------------------------------
# The cinematic: she falls, the heroes walk away, she rises.
# ---------------------------------------------------------

func _play_last_stand_cinematic() -> void:
	var focus: Vector2 = global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale
	var ui: Dictionary = _build_cinematic_ui()
	var layer: CanvasLayer = ui["layer"]
	var cam := PhaseFrame.make_shot(layer)
	var old_cam_pos: Vector2 = cam.global_position if cam != null else Vector2.ZERO
	var old_cam_zoom: Vector2 = cam.zoom if cam != null else Vector2.ONE
	var old_process_mode: Node.ProcessMode = process_mode
	var lines: Array[String] = final_stand_caption_lines
	var walkers: Array = []

	_cinematic_layer = layer

	# 1) The last blow: slow motion, she collapses and stays on the ground.
	if _has_animation(death_animation):
		animated_sprite.play(death_animation)

	Engine.time_scale = slow_motion_speed
	await _real_wait(0.9)
	Engine.time_scale = 1.0

	if not is_inside_tree():
		layer.queue_free()
		return

	if animated_sprite.is_playing() and animated_sprite.animation == death_animation:
		await animated_sprite.animation_finished

	# 2) The world holds its breath. Bars slide in, the camera finds her.
	process_mode = Node.PROCESS_MODE_ALWAYS

	if pause_game_during_cinematic:
		get_tree().paused = true

	var bars: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	bars.tween_property(ui["frame"], "modulate:a", 1.0, 0.7)

	if cam != null:
		bars.tween_property(cam, "global_position", focus, 1.1)
		bars.tween_property(cam, "zoom", old_cam_zoom * cinematic_zoom_factor, 1.1)

	await _real_wait(1.0)

	if lines.size() > 0:
		await _show_caption(ui["caption"], lines[0], 1.1)

	# 3) It is over. The heroes lower their weapons and walk AWAY from her.
	walkers = _begin_walk_away()

	var walk: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var middle: Vector2 = focus

	for walker in walkers:
		walk.tween_property(walker["node"], "global_position", walker["dest"], final_stand_walk_time)
		middle += walker["dest"]

	middle /= float(walkers.size() + 1)

	if cam != null:
		walk.tween_property(cam, "global_position", middle, final_stand_walk_time)
		walk.tween_property(cam, "zoom", old_cam_zoom, final_stand_walk_time)

	if lines.size() > 1:
		var spent: float = await _caption_and_measure(ui["caption"], lines[1], 1.5)
		await _real_wait(maxf(final_stand_walk_time - spent, 0.0))
	else:
		await _real_wait(final_stand_walk_time)

	_players_idle(walkers)

	# 4) Silence. The music dies. Something moves... a heartbeat, then another.
	if is_instance_valid(_music):
		_music.duck(-48.0, 0.8)

	if cam != null:
		var push: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		push.tween_property(cam, "global_position", focus, 2.2)
		push.tween_property(cam, "zoom", old_cam_zoom * cinematic_zoom_factor * 1.15, 2.2)

	await _real_wait(0.9)

	_heartbeat(ui, 0.30, 1.5)
	_delayed_heartbeat(ui, 1.2, 0.55, 3.0)

	if lines.size() > 2:
		await _show_caption(ui["caption"], lines[2], 1.2)
	else:
		await _real_wait(2.0)

	# 5) She rises: the fall played backwards, a shockwave, fire, a shaking camera.
	_shake_camera(cam, 7.0, 1.4)

	if is_instance_valid(_music):
		_music.unduck(0.3)

	if _has_animation(death_animation):
		animated_sprite.play_backwards(death_animation)

	var rise_fx: Node = _spawn_effect(meteor_impact_animation, global_position + Vector2(0.0, -6.0) * animated_sprite.global_scale)

	if rise_fx != null:
		rise_fx.process_mode = Node.PROCESS_MODE_ALWAYS
		rise_fx.global_scale *= 2.8

	_spawn_shockwave(global_position, final_stand_shield_color, 640.0, 1.2)
	_players_face(walkers, focus)

	var flash: ColorRect = ui["flash"]
	flash.color = Color(1.0, 0.8, 0.65, 0.0)
	var flash_tween: Tween = layer.create_tween()
	flash_tween.tween_property(flash, "color:a", 0.46, 0.16)
	flash_tween.tween_property(flash, "color:a", 0.0, 0.7)

	if lines.size() > 3:
		_show_caption(ui["caption"], lines[3], 1.0)

	if animated_sprite.is_playing():
		await animated_sprite.animation_finished

	await _real_wait(0.3)

	# 6) The title.
	var title: Label = ui["title"]
	title.text = final_stand_title
	title.pivot_offset = title.size * 0.5
	title.scale = Vector2(1.7, 1.7)

	var title_tween: Tween = layer.create_tween().set_parallel(true)
	title_tween.tween_property(title, "modulate:a", 1.0, 0.4)
	title_tween.tween_property(title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_shake_camera(cam, 4.0, 0.5)
	await _real_wait(1.0)

	var seconds: int = roundi(final_stand_duration)
	_show_caption(ui["caption"], "SURVIVE  %d:%02d" % [seconds / 60, seconds % 60], 0.8)
	await _real_wait(1.7)

	var title_out: Tween = layer.create_tween()
	title_out.tween_property(title, "modulate:a", 0.0, 0.5)

	# 7) Back to the fight.
	var outro: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	outro.tween_property(ui["frame"], "modulate:a", 0.0, 0.6)

	if cam != null:
		outro.tween_property(cam, "global_position", old_cam_pos, 0.7)
		outro.tween_property(cam, "zoom", old_cam_zoom, 0.7)

	await _real_wait(0.75)

	if cam != null:
		cam.offset = Vector2.ZERO

	_restore_walkers(walkers)
	layer.queue_free()
	_cinematic_layer = null
	get_tree().paused = false
	process_mode = old_process_mode


# Shows a caption and returns how many real seconds it took.
func _caption_and_measure(caption: Label, line: String, hold: float) -> float:
	var started: int = Time.get_ticks_msec()
	await _show_caption(caption, line, hold)
	return float(Time.get_ticks_msec() - started) / 1000.0


func _delayed_heartbeat(ui: Dictionary, delay: float, alpha: float, shake: float) -> void:
	await _real_wait(delay)
	_heartbeat(ui, alpha, shake)


# A red pulse over the whole screen, like a heartbeat, plus a little shake.
func _heartbeat(ui: Dictionary, alpha: float, shake: float) -> void:
	var flash: ColorRect = ui["flash"]
	var layer: CanvasLayer = ui["layer"]

	if not is_instance_valid(flash) or not is_instance_valid(layer):
		return

	flash.color = Color(0.75, 0.04, 0.04, 0.0)

	var pulse: Tween = layer.create_tween()
	pulse.tween_property(flash, "color:a", alpha, 0.08)
	pulse.tween_property(flash, "color:a", 0.0, 0.45)

	_shake_camera(get_viewport().get_camera_2d(), shake, 0.25)


# The players turn their backs on her and walk off (works while the game is
# paused: only their sprites keep animating, their scripts stay frozen).
func _begin_walk_away() -> Array:
	var result: Array = []

	for player in _player_targets():
		var sprite: AnimatedSprite2D = _player_sprite(player)
		var away: Vector2 = global_position.direction_to(player.global_position)

		if away == Vector2.ZERO:
			away = Vector2.RIGHT

		var destination: Vector2 = _walk_destination(player.global_position, away)
		var entry: Dictionary = {"node": player, "dest": destination, "sprite": sprite, "mode": Node.PROCESS_MODE_INHERIT}

		if sprite != null:
			entry["mode"] = sprite.process_mode
			sprite.process_mode = Node.PROCESS_MODE_ALWAYS

			if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"walk"):
				sprite.play(&"walk")

			sprite.flip_h = destination.x < player.global_position.x

		result.append(entry)

	return result


func _player_sprite(player) -> AnimatedSprite2D:
	var sprite = player.get("animated_sprite")

	if sprite is AnimatedSprite2D:
		return sprite

	return player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D


# As far as final_stand_walk_distance allows without crossing a wall.
func _walk_destination(from: Vector2, direction: Vector2) -> Vector2:
	var distance: float = final_stand_walk_distance

	while distance > 24.0:
		var spot: Vector2 = _clamp_to_arena(from + direction * distance, 40.0)

		if not _wall_between(from, spot):
			return spot

		distance -= 40.0

	return from


func _players_idle(walkers: Array) -> void:
	for entry in walkers:
		var sprite = entry["sprite"]

		if is_instance_valid(sprite) and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"idle"):
			sprite.play(&"idle")


func _players_face(walkers: Array, point: Vector2) -> void:
	for entry in walkers:
		var sprite = entry["sprite"]
		var player = entry["node"]

		if is_instance_valid(sprite) and is_instance_valid(player):
			sprite.flip_h = point.x < player.global_position.x


func _restore_walkers(walkers: Array) -> void:
	for entry in walkers:
		var sprite = entry["sprite"]

		if is_instance_valid(sprite):
			sprite.process_mode = entry["mode"]


func _spawn_shockwave(world_pos: Vector2, color: Color, max_radius: float, duration: float) -> void:
	var wave := Shockwave.new()
	wave.color = color
	wave.max_radius = max_radius
	wave.duration = duration

	get_parent().add_child(wave)
	wave.global_position = world_pos


# ---------------------------------------------------------
# The fight: a director that picks her next move.
# ---------------------------------------------------------

func _final_stand_tick(delta: float) -> void:
	final_stand_time_left = maxf(0.0, final_stand_time_left - delta)
	_final_rest_left = maxf(_final_rest_left - delta, 0.0)
	_update_final_stand_timer_visual()
	_update_final_desperation()

	if final_stand_time_left <= 0.0:
		_finish_final_stand()


# She glows redder, her aura swells, and at 25 / 50 / 75% she snaps a little more.
func _update_final_desperation() -> void:
	var progress: float = _final_progress()

	base_modulate = final_stand_tint.lerp(final_stand_end_tint, progress)
	_refresh_color()

	if is_instance_valid(_final_aura):
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * lerpf(3.0, 9.0, progress))
		_final_aura.scale = Vector2.ONE * (lerpf(1.0, 1.7, progress) + 0.08 * pulse)

	var stage: int = _final_tier()

	if stage > _final_stage:
		_final_stage = stage
		_final_stage_up(stage)


func _final_stage_up(stage: int) -> void:
	var line: String = ""

	_log("LAST STAND STAGE %d | %.0fs left" % [stage + 1, final_stand_time_left])

	if stage - 1 < final_stand_stage_lines.size():
		line = final_stand_stage_lines[stage - 1]

	if line != "":
		_float_text(line, Color(1.0, 0.35, 0.25), -128.0)
		_announce_final_move(line)

	_spawn_shockwave(global_position, final_stand_shield_color, 480.0 + 60.0 * float(stage), 0.9)
	_shake_camera(get_viewport().get_camera_2d(), 3.0 + float(stage), 0.5)

	# A short breath so the shout never lands in the middle of a move.
	_final_rest_left += 0.6

	if is_instance_valid(_final_heading_label):
		_final_heading_label.text = "DESPERATION  " + ["I", "II", "III", "IV"][clampi(stage, 0, 3)]

	if _final_panel_box != null:
		_final_panel_box.border_color = Color(1.0, maxf(0.3 - 0.07 * float(stage), 0.05), 0.2, 1.0)
		_final_panel_box.set_border_width_all(2 + stage)


# 0.0 when the Last Stand starts, 1.0 when the timer runs out.
func _final_progress() -> float:
	return clampf(1.0 - final_stand_time_left / maxf(final_stand_duration, 1.0), 0.0, 1.0)


# Four stages of desperation, a quarter of the timer each (0, 1, 2, 3).
func _final_tier() -> int:
	var progress: float = _final_progress()

	if progress < 0.25:
		return 0

	if progress < 0.5:
		return 1

	return 2 if progress < 0.75 else 3


# How fast her casts are right now.
func _final_cast_speed() -> float:
	return lerpf(1.0, final_stand_desperation_speedup, _final_progress())


func _final_meteor_warning() -> float:
	return final_stand_meteor_warning * lerpf(1.0, 0.75, _final_progress())


func _final_alive(token: int) -> bool:
	return final_stand and not dead and token == _final_token and is_inside_tree()


func _final_rest_time() -> float:
	var progress: float = 1.0 - final_stand_time_left / maxf(final_stand_duration, 1.0)
	return lerpf(final_stand_rest_start, final_stand_rest_end, clampf(progress, 0.0, 1.0)) / maxf(final_stand_intensity, 0.1)


func _pick_final_move(target) -> String:
	var distance: float = global_position.distance_to(target.global_position)

	# Someone hugging her: a burst with a warning ring, then she slips away.
	if distance <= teleport_trigger_distance:
		if flame_burst_enabled and flame_burst_cd_left <= 0.0 and _has_animation(fireball_animation):
			return "burst"

		if teleport_cd_left <= 0.0:
			return "teleport"

	# Now and then she repositions so the fight does not stay in one corner.
	if _final_since_teleport >= 4 and teleport_cd_left <= 0.0:
		return "teleport"

	var tier: int = _final_tier()

	# Her big meteor is the signature move: never too long without it.
	if _final_since_big >= 3 and _final_last_move.find("meteor") == -1:
		return ["big_meteor", "big_meteor", "twin_meteor", "triple_meteor"][tier]

	var pool: Array = FINAL_POOLS[tier].duplicate()
	pool.erase(_final_last_move)

	return pool.pick_random()


func _run_final_move(target) -> void:
	var move: String = _pick_final_move(target)
	var token: int = _final_token

	_final_busy = true
	_final_last_move = move
	_final_move_count += 1
	_final_since_teleport += 1
	_final_since_big += 1
	_final_extra_rest = 0.0

	_log("LAST STAND MOVE: %s (tier %d)" % [move, _final_tier() + 1])

	match move:
		"burst":
			_announce_final_move("TOO CLOSE!")
			await _do_flame_burst(target)
			_final_since_teleport = 99
		"teleport":
			_final_since_teleport = 0
			await _do_teleport(target)
		"big_meteor":
			_final_since_big = 0
			await _final_big_meteor(token, 1 if _final_progress() < 0.5 else 2)
		"twin_meteor":
			_final_since_big = 0
			await _final_big_meteor(token, 2 if _final_progress() < 0.8 else 3)
		"triple_meteor":
			_final_since_big = 0
			await _final_big_meteor(token, 3 if _final_progress() < 0.9 else 4)
		"spiral":
			await _final_spiral(token, 2 if _final_progress() < 0.55 else 3, 3.0 + _final_progress(), "FIRE STORM")
		"spiral_storm":
			await _final_spiral(token, 3 if _final_progress() < 0.85 else 4, 4.0 + _final_progress(), "FIRE TEMPEST")
		"fire_nova":
			await _final_fire_nova(token, 1 if _final_progress() < 0.6 else 2, "FIRE NOVA")
		"double_nova":
			await _final_fire_nova(token, 2 if _final_progress() < 0.85 else 3, "TWIN NOVA")
		"blink":
			_final_since_teleport = 0
			await _final_blink(token, 2 + int(_final_progress() * 2.5))
		"doom":
			# Her most desperate move: a storm, straight into falling stars.
			await _final_spiral(token, 2, 2.2, "DESPERATE BARRAGE")

			if _final_alive(token):
				_final_since_big = 0
				await _final_big_meteor(token, 2)
		"meteor_ring":
			await _final_meteor_pattern(token, "ring", "JUDGMENT")
		"meteor_sweep":
			await _final_meteor_pattern(token, "sweep", "METEOR ROAD")
		"meteor_rain":
			await _final_meteor_pattern(token, "rain", "METEOR RAIN")
		"frost_wail":
			await _final_frost_wail(token)

	if not _final_alive(token):
		return

	_final_busy = false
	_final_rest_left = _final_rest_time() + _final_extra_rest


func _announce_final_move(text: String) -> void:
	if not is_instance_valid(_final_move_label):
		return

	_final_move_label.text = text
	_final_move_label.modulate = Color(1.0, 1.0, 1.0, 1.0)

	var fade: Tween = _final_move_label.create_tween()
	fade.tween_interval(1.4)
	fade.tween_property(_final_move_label, "modulate:a", 0.0, 0.8)


# ARMAGEDDON: a huge warning circle on a player, then a huge meteor.
func _final_big_meteor(token: int, count: int, shout: String = "") -> void:
	if shout == "":
		shout = ["ARMAGEDDON!", "TWIN METEORS!", "THE HEAVENS FALL!", "THE SKY BURNS!"][clampi(count - 1, 0, 3)]

	var target = find_nearest_target()
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(meteor_animation)
	animated_sprite.speed_scale = _final_cast_speed()

	_announce_final_move(shout)
	meteor_shower_started.emit()

	await _wait_hit_frame(meteor_start_frame, id, has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	var players: Array = _player_targets()
	var hold: float = _final_meteor_warning() + final_stand_meteor_fall

	for i in count:
		var spot: Vector2 = _pick_meteor_spot(0)

		if not players.is_empty():
			var chosen = target if count == 1 else players[i % players.size()]

			if is_instance_valid(chosen):
				# A little ahead of anyone running, so standing still or running
				# straight are both wrong.
				spot = chosen.global_position + _velocity_of(chosen) * hold * 0.4

		_launch_big_meteor(_clamp_to_arena(spot, 40.0))

		if i < count - 1:
			await get_tree().create_timer(final_stand_meteor_gap * lerpf(1.0, 0.65, _final_progress())).timeout

			if _aborted(id) or not _final_alive(token):
				return

	await _wait_anim_end(has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	_end_action(id, 0.0)

	# Let them land before the next move starts.
	await get_tree().create_timer(hold * 0.6).timeout


func _launch_big_meteor(world_pos: Vector2) -> void:
	var meteor := Meteor.new()
	meteor.queen = self
	meteor.warning_time = _final_meteor_warning()
	meteor.fall_time = final_stand_meteor_fall
	meteor.fall_offset = meteor_fall_offset * 1.8
	meteor.radius = final_stand_meteor_radius
	meteor.damage = roundi(float(final_stand_meteor_damage) * final_stand_damage_scale)
	meteor.rock_scale = 2.6
	meteor.fire_radius = burning_ground_radius * 2.4
	meteor.fire_duration = final_stand_big_fire_time
	meteor.impact_scale = final_stand_meteor_impact_scale
	meteor.shake = 5.0
	meteor.squash = warning_squash

	get_parent().add_child(meteor)
	meteor.global_position = world_pos


# FIRE STORM: a rotating spiral of slow fireballs. Weave between the arms.
func _final_spiral(token: int, arms: int, seconds: float, shout: String) -> void:
	var target = find_nearest_target()
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(fireball_animation)
	animated_sprite.speed_scale = _final_cast_speed()

	_announce_final_move(shout)

	await _wait_hit_frame(fireball_hit_frame, id, has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	var muzzle := Vector2(fireball_muzzle.x * _facing_x(), fireball_muzzle.y) * animated_sprite.global_scale
	var origin: Vector2 = global_position + muzzle
	var interval: float = lerpf(0.14, 0.11, _final_progress())
	var spiral_speed: float = final_stand_spiral_speed * lerpf(1.0, 1.3, _final_progress())
	var steps: int = int(seconds / interval)
	var angle: float = randf() * TAU
	var turn: float = 0.42 * (1.0 if randf() < 0.5 else -1.0)

	for step in steps:
		if _aborted(id) or not _final_alive(token):
			return

		for arm in arms:
			var direction: Vector2 = Vector2.from_angle(angle + TAU * float(arm) / float(arms))
			_launch_fireball(origin + direction * 100.0, 0.0, spiral_speed, final_stand_spiral_damage * final_stand_damage_scale)

		angle += turn

		# The desperate version changes direction halfway through.
		if arms >= 3 and step == steps / 2:
			turn = -turn

		await get_tree().create_timer(interval).timeout

	await _wait_anim_end(has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	_end_action(id, 0.0)

	# Let the last fireballs clear.
	await get_tree().create_timer(0.9).timeout


# FIRE NOVA: a ring of fire spreads from her. Two safe lanes are shown first.
func _final_fire_nova(token: int, rings: int, shout: String) -> void:
	var target = find_nearest_target()
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(how_cold_animation if _has_animation(how_cold_animation) else fireball_animation)
	animated_sprite.speed_scale = _final_cast_speed()

	_announce_final_move(shout)

	await _wait_hit_frame(how_cold_hit_frame, id, has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	var base: float = global_position.angle_to_point(target.global_position) if is_instance_valid(target) else randf() * TAU
	var side: float = 1.0 if randf() < 0.5 else -1.0

	for ring in rings:
		# The nearest player is never standing in the lane: they have to move.
		var first: float = base + side * deg_to_rad(55.0) + deg_to_rad(90.0) * float(ring)

		Sfx.play(Sfx.NOVA)
		var nova := FireNova.new()
		nova.queen = self
		nova.gap_angles = [first, first + PI]
		nova.gap_half = deg_to_rad(final_stand_nova_gap_degrees * lerpf(0.5, 0.42, _final_progress()))
		nova.speed = final_stand_nova_speed * lerpf(1.0, 1.25, _final_progress())
		nova.damage = roundi(float(final_stand_nova_damage) * final_stand_damage_scale)
		nova.telegraph = final_stand_nova_warning * lerpf(1.0, 0.8, _final_progress())
		nova.slack = target_hit_slack

		get_parent().add_child(nova)
		nova.global_position = global_position

		if ring < rings - 1:
			await get_tree().create_timer(final_stand_nova_warning * 0.9).timeout

			if _aborted(id) or not _final_alive(token):
				return

	await _wait_anim_end(has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	_end_action(id, 0.0)
	await get_tree().create_timer(final_stand_nova_warning + 1.0).timeout


# SHADOW STEP: teleports and fires, teleports and fires.
func _final_blink(token: int, hops: int) -> void:
	_announce_final_move("SHADOW STEP")

	for i in hops:
		var target = find_nearest_target()

		if target == null or not _final_alive(token):
			return

		teleport_cd_left = 0.0
		await _do_teleport(target)

		if not _final_alive(token):
			return

		target = find_nearest_target()

		if target == null:
			return

		await _do_fireball(target)

		if not _final_alive(token):
			return

		await get_tree().create_timer(0.3).timeout


# JUDGMENT (ring), METEOR ROAD (sweep) and METEOR RAIN (aimed).
func _final_meteor_pattern(token: int, pattern: String, shout: String) -> void:
	var target = find_nearest_target()
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(meteor_animation)
	animated_sprite.speed_scale = _final_cast_speed()

	_announce_final_move(shout)

	await _wait_hit_frame(meteor_start_frame, id, has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	match pattern:
		"ring":
			await _meteor_ring(id, target)
		"sweep":
			await _meteor_sweep(id, target)
		_:
			await _meteor_aimed(id, roundi(float(final_stand_rain_count) * lerpf(0.7, 1.4, _final_progress())))

	if _aborted(id) or not _final_alive(token):
		return

	await _wait_anim_end(has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	_end_action(id, 0.0)
	await get_tree().create_timer(meteor_warning_time + meteor_fall_time).timeout


# HOW COLD...: no freezing now, but everyone is slowed and bats join in.
func _final_frost_wail(token: int) -> void:
	var target = find_nearest_target()
	var id: int = _begin_action(target)
	var has_anim: bool = _start_anim(how_cold_animation if _has_animation(how_cold_animation) else fireball_animation)
	animated_sprite.speed_scale = _final_cast_speed()

	_announce_final_move("HOW COLD...")

	await _wait_hit_frame(how_cold_hit_frame, id, has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	Sfx.play(Sfx.FROST_WAIL)
	var wave: AnimatedSprite2D = _spawn_effect(frost_wave_animation, global_position + Vector2(0.0, -12.0) * animated_sprite.global_scale)

	if wave != null:
		wave.global_scale *= frost_wave_scale

	for victim in _all_targets():
		if global_position.distance_to(victim.global_position) > how_cold_range:
			continue

		_hurt(victim, how_cold_damage)
		_spawn_effect(frost_impact_animation, victim.global_position + Vector2(0.0, -12.0))
		StatusEffects.apply_slow(victim, final_stand_wail_slow, final_stand_wail_slow_time)

	_summon_bats()

	await _wait_anim_end(has_anim)

	if _aborted(id) or not _final_alive(token):
		return

	_end_action(id, 0.0)

	# Wait for the slow to wear off before the next big move.
	_final_extra_rest = final_stand_wail_slow_time * 0.6


# ---------------------------------------------------------
# The end of the timer.
# ---------------------------------------------------------

func _finish_final_stand() -> void:
	if not final_stand:
		return

	final_stand = false
	_last_stand_survived = true
	_final_token += 1
	_final_busy = false

	var id: int = _begin_action(null)
	animated_sprite.speed_scale = 1.0
	_restore_after_teleport()
	_clear_hazards()
	_remove_final_stand_timer()
	_remove_final_aura()

	base_modulate = phase_two_tint
	_refresh_color()

	health = maxi(1, roundi(float(max_health) * final_stand_end_health_ratio))
	_since_exposed = 0.0

	# She is spent: nothing happens for a few seconds and every hit counts extra.
	var quiet: float = final_stand_finish_window + 1.0
	attack_cd_left = quiet
	fireball_cd_left = quiet
	flame_burst_cd_left = quiet
	skill_cd_left = quiet + 2.0
	teleport_cd_left = quiet + 2.0

	_end_action(id, quiet)

	_spawn_shockwave(global_position, Color(0.7, 0.85, 1.0), 520.0, 1.0)
	_shake_camera(get_viewport().get_camera_2d(), 5.0, 0.6)
	_float_text("THE LAST STAND ENDS", Color.GOLD, -122.0)
	_expose(final_stand_finish_window)

	if is_instance_valid(_music):
		_music.unduck(0.5)

	_log("LAST STAND SURVIVED | HP: %d/%d" % [health, max_health])
	final_stand_ended.emit()


func _show_end_title() -> void:
	if final_stand_end_title.is_empty() or not _last_stand_survived or _end_title_shown:
		return

	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)

	var size: Vector2 = get_viewport().get_visible_rect().size
	var label := Label.new()
	_style_label(label)
	label.text = final_stand_end_title
	label.size = Vector2(size.x, 80.0)
	label.position = Vector2(0.0, size.y * 0.3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 46)
	label.add_theme_color_override("font_color", title_color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 10)
	label.modulate.a = 0.0
	layer.add_child(label)

	var fade: Tween = layer.create_tween()
	fade.tween_property(label, "modulate:a", 1.0, 0.7)
	fade.tween_interval(2.4)
	fade.tween_property(label, "modulate:a", 0.0, 1.0)
	fade.tween_callback(layer.queue_free)


# ---------------------------------------------------------
# The timer at the top of the screen.
# ---------------------------------------------------------

func _create_final_stand_timer() -> void:
	_remove_final_stand_timer()

	var width: float = 380.0
	var screen: Vector2 = get_viewport().get_visible_rect().size

	_final_timer_layer = CanvasLayer.new()
	_final_timer_layer.name = "QueenFinalStandTimer"
	_final_timer_layer.layer = 40
	_final_timer_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_final_timer_layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(screen.x * 0.5 - width * 0.5, 14.0)
	panel.custom_minimum_size = Vector2(width, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.1, 0.02, 0.03, 0.8)
	box.border_color = Color(1.0, 0.3, 0.2, 0.9)
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", box)
	_final_panel_box = box
	_final_timer_layer.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 2)
	panel.add_child(layout)

	var heading := Label.new()
	_style_label(heading)
	heading.text = "HER LAST STAND  -  SURVIVE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 13)
	_final_heading_label = heading
	heading.add_theme_color_override("font_color", Color(1.0, 0.65, 0.5))
	layout.add_child(heading)

	_final_timer_label = Label.new()
	_style_label(_final_timer_label)
	_final_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_timer_label.add_theme_font_size_override("font_size", 34)
	_final_timer_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_final_timer_label.add_theme_constant_override("outline_size", 6)
	layout.add_child(_final_timer_label)

	_final_timer_bar = ProgressBar.new()
	_final_timer_bar.custom_minimum_size = Vector2(width - 28.0, 10.0)
	_final_timer_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.35, 0.2)
	fill.set_corner_radius_all(3)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	back.set_corner_radius_all(3)
	_final_timer_bar.add_theme_stylebox_override("fill", fill)
	_final_timer_bar.add_theme_stylebox_override("background", back)
	layout.add_child(_final_timer_bar)

	_final_move_label = Label.new()
	_style_label(_final_move_label)
	_final_move_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_move_label.add_theme_font_size_override("font_size", 20)
	_final_move_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	_final_move_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_final_move_label.add_theme_constant_override("outline_size", 6)
	_final_move_label.modulate.a = 0.0
	_final_move_label.custom_minimum_size = Vector2(0.0, 26.0)
	layout.add_child(_final_move_label)

	_update_final_stand_timer_visual()


func _update_final_stand_timer_visual() -> void:
	if not is_instance_valid(_final_timer_layer):
		return

	var seconds_left: int = ceili(final_stand_time_left)
	_final_timer_label.text = "%d:%02d" % [seconds_left / 60, seconds_left % 60]
	_final_timer_bar.max_value = final_stand_duration
	_final_timer_bar.value = final_stand_time_left

	# The last twenty seconds pulse red.
	if final_stand_time_left <= 20.0:
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 8.0)
		_final_timer_label.add_theme_color_override("font_color", Color(1.0, 0.3 + 0.4 * pulse, 0.25))
	else:
		_final_timer_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))


func _remove_final_stand_timer() -> void:
	if is_instance_valid(_final_timer_layer):
		_final_timer_layer.queue_free()

	_final_timer_layer = null
	_final_timer_label = null
	_final_timer_bar = null
	_final_move_label = null
	_final_heading_label = null
	_final_panel_box = null


# Removes everything she left in the arena, and her bats.
func _clear_hazards() -> void:
	# Clearing the bats is not a reward: do not count it as killing them.
	_bat_window_left = 0.0

	for bat in bats:
		if is_instance_valid(bat) and bat.has_method("die"):
			bat.call("die")

	bats.clear()
	_wave_bats.clear()

	for node in get_parent().get_children():
		if node is Fireball or node is Meteor or node is GroundWarning or node is BurningGround or node is FireNova:
			node.queue_free()
		# Her one-shot effects (frost, impacts) use her own sprite sheet.
		elif node is AnimatedSprite2D and node != animated_sprite and node.sprite_frames != null and node.sprite_frames.has_animation(frost_wave_animation):
			node.queue_free()


func _play_cinematic(lines: Array[String] = [], cinematic_title: String = "") -> void:
	var focus: Vector2 = global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale
	var ui: Dictionary = _build_cinematic_ui()
	var layer: CanvasLayer = ui["layer"]
	var cam := PhaseFrame.make_shot(layer)
	var old_cam_pos: Vector2 = cam.global_position if cam != null else Vector2.ZERO
	var old_cam_zoom: Vector2 = cam.zoom if cam != null else Vector2.ONE
	var old_process_mode: Node.ProcessMode = process_mode

	_cinematic_layer = layer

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
	bars.tween_property(ui["frame"], "modulate:a", 1.0, 0.7)

	if cam != null:
		bars.tween_property(cam, "global_position", focus, 1.1)
		bars.tween_property(cam, "zoom", old_cam_zoom * cinematic_zoom_factor, 1.1)

	await _real_wait(1.0)

	# 3) Her thoughts.
	var cinematic_lines: Array[String] = lines if not lines.is_empty() else caption_lines
	for line in cinematic_lines:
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
	flash_tween.tween_property(ui["flash"], "color:a", 0.42, 0.16)
	flash_tween.tween_property(ui["flash"], "color:a", 0.0, 0.5)

	if animated_sprite.is_playing():
		await animated_sprite.animation_finished

	await _real_wait(0.2)

	# 5) The title.
	var title: Label = ui["title"]
	title.text = cinematic_title if not cinematic_title.is_empty() else title_text
	title.pivot_offset = title.size * 0.5
	title.scale = Vector2(1.12, 1.12)

	var title_tween: Tween = layer.create_tween().set_parallel(true)
	title_tween.tween_property(title, "modulate:a", 1.0, 0.4)
	title_tween.tween_property(title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_shake_camera(cam, 3.0, 0.5)
	await _real_wait(1.8)

	var title_out: Tween = layer.create_tween()
	title_out.tween_property(title, "modulate:a", 0.0, 0.5)

	# 6) Back to the fight.
	var outro: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	outro.tween_property(ui["frame"], "modulate:a", 0.0, 0.6)

	if cam != null:
		outro.tween_property(cam, "global_position", old_cam_pos, 0.7)
		outro.tween_property(cam, "zoom", old_cam_zoom, 0.7)

	await _real_wait(0.75)

	if cam != null:
		cam.offset = Vector2.ZERO

	layer.queue_free()
	_cinematic_layer = null
	get_tree().paused = false
	process_mode = old_process_mode


func _build_cinematic_ui() -> Dictionary:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)

	var size: Vector2 = get_viewport().get_visible_rect().size
	var bar_height: float = size.y * 0.10

	var frame := PhaseFrame.mount(layer, final_stand_shield_color if final_stand or phase_two else shield_color)

	var flash := ColorRect.new()
	flash.color = Color(1.0, 1.0, 1.0, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.size = size
	layer.add_child(flash)

	var caption := Label.new()
	_style_label(caption)
	caption.size = Vector2(size.x, 40.0)
	caption.position = Vector2(0.0, size.y - bar_height * 0.72)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_color", Color(0.95, 0.9, 1.0))
	caption.modulate.a = 0.0
	layer.add_child(caption)

	var title := Label.new()
	_style_label(title)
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
		"layer": layer, "frame": frame, "flash": flash,
		"caption": caption, "title": title
	}


func _show_caption(caption: Label, line: String, hold: float = 1.5) -> void:
	caption.text = line

	var fade: Tween = caption.create_tween()
	fade.tween_property(caption, "modulate:a", 1.0, 0.45)
	await _real_wait(hold)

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
	fireball_cd_left = phase_two_initial_fireball_delay
	skill_cd_left = phase_two_initial_skill_delay
	teleport_cd_left = phase_two_initial_teleport_delay
	flame_burst_cd_left = phase_two_initial_flame_burst_delay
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
	Sfx.play(Sfx.WARNING, 0.8)
	phase_two_started.emit()

	# She is open for a moment, so everyone sees how it works.
	_expose(phase_two_intro_window)


func _exit_tree() -> void:
	# Removed mid-fight (room reset, scene change): don't leave the song playing.
	if not dead or cinematic_active:
		_music_stop()

	_remove_final_stand_timer()

	if is_instance_valid(_cinematic_layer):
		_cinematic_layer.queue_free()

	for drift in _death_drifts:
		if is_instance_valid(drift):
			drift.queue_free()

	_death_drifts.clear()

	# Never leave the game paused or in slow motion if she disappears mid-scene.
	if cinematic_active:
		Engine.time_scale = 1.0

		if dead:
			_restore_final_shot()
			return
		Engine.time_scale = 1.0

		if is_inside_tree():
			get_tree().paused = false


# =========================================================
# TELEPORT
# =========================================================

@export_group("Teleport")
# A player closer than this makes her jump away.
@export var teleport_trigger_distance: float = 90.0
## Teleport cooldown in seconds.
@export var teleport_cooldown: float = 7.0
# She also teleports on her own every teleport_cooldown seconds.
@export var teleport_periodically: bool = true
## Teleport retry time in seconds.
@export var teleport_retry_time: float = 1.0
## Teleport min jump in pixels.
@export var teleport_min_jump: float = 140.0
## Teleport max jump in pixels.
@export var teleport_max_jump: float = 340.0
## Number of candidate destinations checked per teleport.
@export var teleport_candidates: int = 16
## Teleport safe distance in pixels.
@export var teleport_safe_distance: float = 110.0
## Teleport ideal distance in pixels.
@export var teleport_ideal_distance: float = 260.0
# Frames of the teleport animation: she vanishes, moves, then reappears.
@export var teleport_vanish_frame: int = 3
## Teleport move frame (zero-based animation index).
@export var teleport_move_frame: int = 4
## Teleport return frame (zero-based animation index).
@export var teleport_return_frame: int = 6
@export_group("Adaptive Attacks")
# Standing still this long counts as camping.
@export var camp_time: float = 1.4
# A player faster than this counts as running.
@export var moving_speed: float = 55.0
## Maximum target speed in pixels per second that counts as standing still.
@export var still_speed: float = 18.0
# How far ahead fireballs and meteors aim at a running player.
# 1.0 = perfect aim, lower is kinder. 0 = never leads.
@export_range(0.0, 1.0) var fireball_lead_strength: float = 0.75
## Fraction of predicted target movement used when aiming a meteor.
@export_range(0.0, 1.0) var meteor_lead_strength: float = 0.35
## Fan count per activation.
@export var fan_count: int = 3
## Fan angle in degrees.
@export var fan_angle: float = 20.0
## Volley count per activation.
@export var volley_count: int = 3
## Volley gap in seconds.
@export var volley_gap: float = 0.28
# A player farther than this gets a volley and a sweep.
@export var far_distance: float = 320.0
@export_subgroup("Meteor patterns")
## Ring meteor count per activation.
@export var ring_meteor_count: int = 7
## Ring radius in pixels.
@export var ring_radius: float = 150.0
## Sweep count per activation.
@export var sweep_count: int = 7
## Sweep spacing in pixels.
@export var sweep_spacing: float = 85.0
## Sweep step delay in seconds.
@export var sweep_step_delay: float = 0.12

@export_group("Flame Burst")
@export var flame_burst_enabled: bool = true
## Flame burst radius in pixels.
@export var flame_burst_radius: float = 110.0
## Flame burst damage in hit points.
@export var flame_burst_damage: int = 14
## Flame burst burn damage in hit points.
@export var flame_burst_burn_damage: int = 2
## Flame burst cooldown in seconds.
@export var flame_burst_cooldown: float = 8.0
# 0.8 = she charges it a bit slower than a normal cast, so it can be dodged.
@export_range(0.4, 1.0) var flame_burst_cast_speed: float = 0.8

@export_group("Exposed")
# She takes this much more damage while exposed.
@export var exposed_damage_multiplier: float = 1.5
## Exposed after meteor in seconds.
@export var exposed_after_meteor: float = 2.5
## Exposed after bats in seconds.
@export var exposed_after_bats: float = 3.0
# Kill every bat of one summon within this many seconds to expose her.
@export var bat_reward_window: float = 9.0
@export var exposed_tint: Color = Color(1.0, 0.9, 0.45, 1.0)
@export_group("Phase Two")
@export var phase_two_enabled: bool = true
# Health she comes back with, as a share of her maximum.
@export_range(0.1, 1.0) var phase_two_health_ratio: float = 0.5
# Colour of her sprite in phase two.
@export var phase_two_tint: Color = Color(0.85, 0.7, 1.0, 1.0)
# How long she is exposed right after rising, so everyone learns the rule.
@export var phase_two_intro_window: float = 3.0
## Seconds before the first phase-two fireball becomes available.
@export var phase_two_initial_fireball_delay: float = 2.0
## Seconds before the first phase-two skill becomes available.
@export var phase_two_initial_skill_delay: float = 4.0
## Seconds before the first phase-two teleport becomes available.
@export var phase_two_initial_teleport_delay: float = 3.0
## Seconds before the first phase-two flame burst becomes available.
@export var phase_two_initial_flame_burst_delay: float = 5.0
## Seconds between phase-two skills. Shorter intervals create more openings.
@export var phase_two_skill_cooldown: float = 10.0
# How long each opening lasts in phase two.
@export var phase_two_exposed_after_meteor: float = 3.5
## Phase two exposed after bats in seconds.
@export var phase_two_exposed_after_bats: float = 4.0
## Phase two exposed after burst in seconds.
@export var phase_two_exposed_after_burst: float = 2.0
@export_group("Font")
# A pixel font for all her text (timer, captions, titles). Drop a Minecraft-style
# .ttf (for example Monocraft) into res://Assets/Fonts/Monocraft.ttf and it is used
# automatically, or drag any font into ui_font. Empty = the default font.
@export var ui_font: Font
@export_file("*.ttf", "*.otf", "*.woff2") var ui_font_path: String = "res://Assets/Fonts/Monocraft.ttf"
@export_group("Last Stand")
# Turn it off and her last blow simply kills her.
@export var final_stand_enabled: bool = true
# Seconds the players must survive. 90 = 1:30.
@export_range(10.0, 600.0, 1.0) var final_stand_duration: float = 60.0
# 1.0 = as designed. Lower = longer rests between moves (easier), higher = shorter (harder).
@export_range(0.4, 2.5) var final_stand_intensity: float = 1.0
# Multiplies the damage of every Last Stand move (not her old attacks).
@export_range(0.1, 3.0) var final_stand_damage_scale: float = 0.75
# Pause between moves: at the start of the timer, and at the very end of it.
@export var final_stand_rest_start: float = 2.2
## Final stand rest end in seconds.
@export var final_stand_rest_end: float = 0.8
# She gets more desperate every few seconds: her casting speeds up to this much
# (1.0 = never), she glows redder, and each stage adds bigger versions of her moves.
@export_range(1.0, 2.0) var final_stand_desperation_speedup: float = 1.3
@export var final_stand_end_tint: Color = Color(1.0, 0.3, 0.25, 1.0)
# Shouted when she reaches stage 2, 3 and 4 (at 25%, 50% and 75% of the timer).
@export var final_stand_stage_lines: Array[String] = ["SHE GROWS DESPERATE...", "SHE IS LOSING CONTROL!", "FINAL DESPERATION!"]
# Her health after the timer ends (share of max). The players then finish her.
@export_range(0.02, 1.0) var final_stand_end_health_ratio: float = 0.12
# How long she is EXPOSED (extra damage, indicator) once the timer ends.
@export var final_stand_finish_window: float = 8.0
@export var final_stand_tint: Color = Color(1.0, 0.62, 0.55, 1.0)
@export var final_stand_shield_color: Color = Color(1.0, 0.3, 0.22, 1.0)
@export var final_stand_title: String = "HER LAST STAND"
@export var final_stand_end_title: String = "THE QUEEN IS DEFEATED"
# Shown one by one: when she falls / while the heroes walk away / in the silence / when she rises.
@export var final_stand_caption_lines: Array[String] = [
	"The Queen has fallen.",
	"The fight is over. The heroes turn and walk away...",
	"But a crown does not stay buried.",
	"With nothing left to lose, the Queen rises for her LAST STAND!"
]
@export_subgroup("Last Stand Cinematic")
# How far the heroes walk away from her, and for how long.
@export var final_stand_walk_distance: float = 230.0
## Final stand walk time in seconds.
@export var final_stand_walk_time: float = 3.0
@export_subgroup("Last Stand Moves")
# ARMAGEDDON: her big meteor.
@export var final_stand_meteor_radius: float = 190.0
## Final stand meteor damage in hit points.
@export var final_stand_meteor_damage: int = 36
## Final stand meteor warning in seconds.
@export var final_stand_meteor_warning: float = 2.0
## Final stand meteor fall in seconds.
@export var final_stand_meteor_fall: float = 0.7
## Final stand meteor gap in seconds.
@export var final_stand_meteor_gap: float = 0.9
## Final stand meteor impact scale relative to the base size or rate.
@export var final_stand_meteor_impact_scale: float = 1.8
## Final stand big fire time in seconds.
@export var final_stand_big_fire_time: float = 4.0
# FIRE NOVA: a ring of fire with two safe lanes.
@export var final_stand_nova_damage: int = 20
## Final stand nova speed in pixels per second.
@export var final_stand_nova_speed: float = 175.0
## Final stand nova warning in seconds.
@export var final_stand_nova_warning: float = 1.3
## Final stand nova gap degrees in degrees.
@export var final_stand_nova_gap_degrees: float = 64.0
# FIRE STORM / TEMPEST: slow spiral fireballs (shares of the normal fireball).
@export var final_stand_spiral_speed: float = 0.62
## Fraction of normal fireball damage applied to each spiral projectile.
@export var final_stand_spiral_damage: float = 0.6
# METEOR RAIN: meteors in the aimed pattern.
@export var final_stand_rain_count: int = 12
# HOW COLD...: slow only (no freeze).
@export_range(0.2, 1.0) var final_stand_wail_slow: float = 0.6
## Final stand wail slow time in seconds.
@export var final_stand_wail_slow_time: float = 2.5
@export_subgroup("")
# If she has not been exposed for this long, she tires and opens up by herself.
@export var guaranteed_window_every: float = 12.0
## Guaranteed window time in seconds.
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
@export var cinematic_zoom_factor: float = 1.72
@export var caption_lines: Array[String] = ["The Queen has fallen...", "...but a crown does not stay buried."]
@export var final_words: Array[String] = [
	"I had the south field planted with apple trees.",
	"Come autumn, every child could pick one on the way home.",
	"The curse took the trees in blossom. Then it took me.",
	"If any roots are still alive... water them for me.",
]
# How long each line stays on screen: seconds per letter (at least 1.6 s).
@export var death_words_seconds_per_char: float = 0.038
# Slow motion on the killing blow.
@export_range(0.05, 1.0) var death_slow_motion_speed: float = 0.2
## Death slow motion time in seconds.
@export var death_slow_motion_time: float = 1.1
# Falling blossoms over her last words (the apple trees she remembers).
@export var death_blossoms: bool = true
# After she falls her body turns to golden light (off = the body stays).
@export var death_dissolve: bool = true
@export var title_text: String = "THE QUEEN RISES"
@export var title_color: Color = Color(1.0, 0.85, 0.35, 1.0)
@export_group("Music")
@export var boss_music: AudioStream
@export var phase_two_music: AudioStream
@export var final_stand_music: AudioStream
@export var victory_music: AudioStream
## Music volume db in decibels.
@export_range(-40.0, 6.0) var music_volume_db: float = -6.0
@export var music_bus: StringName = &"Master"
## Music fade in in seconds.
@export var music_fade_in: float = 1.5
## Music fade out in seconds.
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
var final_stand: bool = false
var _last_stand_survived: bool = false
var final_stand_time_left: float = 0.0
var _final_token: int = 0
var _final_busy: bool = false
var _final_rest_left: float = 0.0
var _final_extra_rest: float = 0.0
var _final_since_big: int = 0
var _final_since_teleport: int = 0
var _final_last_move: String = ""
var _final_move_count: int = 0
var _final_aura = null
var _cinematic_layer = null
var _gameplay_camera: Camera2D
var _paused_for_final_shot: bool = false
var _final_timer_label: Label
var _final_timer_bar: ProgressBar
var _final_timer_layer: CanvasLayer
var _final_move_label: Label
var _final_heading_label: Label
var _final_panel_box: StyleBoxFlat
var _final_stage: int = 0
var _end_title_shown: bool = false
var _death_drifts: Array = []
var _ui_font_cache: Font = null
var _ui_font_tried: bool = false
var _music = null
var _music_started: bool = false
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
	var damage_scale: float = 1.0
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
			queen._fireball_landed(global_position, victim, damage_scale)

		queue_free()


class PhaseIndicator extends Node2D:
	var queen = null

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(queen) or queen.dead or not queen.phase_two or queen.cinematic_active:
			return

		# After the Last Stand she is open: no bubble unless she is exposed.
		if queen._last_stand_survived and not queen.final_stand and queen.exposed_left <= 0.0:
			return

		var t: float = Time.get_ticks_msec() / 1000.0
		var center := Vector2(0.0, -14.0)

		if queen.final_stand:
			# LAST STAND: a red bubble that cannot be broken, and a ring that empties with the timer.
			var red: Color = queen.final_stand_shield_color
			var hit: float = clampf(queen._shield_flash / 0.25, 0.0, 1.0)
			draw_circle(center, 22.0, Color(red.r, red.g, red.b, 0.12 + 0.28 * hit))

			for i in 7:
				var start: float = t * 2.6 + TAU * float(i) / 7.0
				draw_arc(center, 22.0, start, start + 0.55, 8, Color(red.r, red.g, red.b, 0.6 + 0.4 * hit), 2.0)

			var ratio: float = clampf(queen.final_stand_time_left / maxf(queen.final_stand_duration, 1.0), 0.0, 1.0)
			draw_arc(center, 27.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 48, Color(1.0, 0.85, 0.35, 0.9), 2.0)
			return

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
	var squash: float = 1.0
	var slack: float = 0.0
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

		# Drawn at the real hit size (radius + the targets' slack).
		var reach: float = radius + slack
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, squash))
		draw_circle(Vector2.ZERO, reach * progress, Color(color.r, color.g, color.b, 0.14 + 0.2 * pulse))
		draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.6 + 0.4 * pulse), 3.0)


class Meteor extends Node2D:
	var queen = null
	var warning_time: float = 1.0
	var fall_time: float = 0.45
	var fall_offset: Vector2 = Vector2(-200.0, -200.0)
	var radius: float = 70.0
	var damage: int = 28
	# Extras for the giant Last Stand meteor (the defaults keep the normal one).
	var rock_scale: float = 1.0
	var fire_radius: float = -1.0
	var fire_duration: float = -1.0
	var impact_scale: float = 1.0
	var shake: float = 0.0
	var squash: float = 1.0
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
			_rock.global_scale = queen.animated_sprite.global_scale * rock_scale
			_rock.position = fall_offset

	func _process(delta: float) -> void:
		if not is_instance_valid(queen):
			queue_free()
			return

		_time += delta
		queue_redraw()

		if _time < warning_time or _landed:
			return

		if _time - delta < warning_time:
			Sfx.play(Sfx.METEOR_FALL, 0.65 if rock_scale > 1.0 else 1.0, -18.0)

		var k: float = clampf((_time - warning_time) / maxf(fall_time, 0.05), 0.0, 1.0)

		if _rock != null:
			_rock.visible = true
			_rock.position = fall_offset * (1.0 - k * k)

		if k >= 1.0:
			_landed = true
			queen._meteor_landed(global_position, radius, damage, fire_radius, fire_duration, impact_scale, shake)
			queue_free()

	func _draw() -> void:
		var progress: float = clampf(_time / maxf(warning_time, 0.05), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)

		# A red circle on the ground that fills in as the meteor gets closer.
		# Drawn at the real hit size (radius + the targets' slack).
		var reach: float = radius + (queen.target_hit_slack if is_instance_valid(queen) else 0.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, squash))
		draw_circle(Vector2.ZERO, reach * progress, Color(1.0, 0.25, 0.1, 0.12 + 0.18 * pulse))
		draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, Color(1.0, 0.3, 0.15, 0.55 + 0.4 * pulse), 2.5)

		if reach > 120.0:
			# A giant meteor: an inner ring that closes in as it gets closer.
			draw_arc(Vector2.ZERO, reach * (1.0 - progress * 0.85), 0.0, TAU, 40, Color(1.0, 0.8, 0.4, 0.35 + 0.3 * pulse), 2.0)


# Drifting pixel specks: blossoms falling, curse smoke rising, golden light.
class Drift extends Node2D:
	var colors: Array = [Color.WHITE]
	var rate: float = 20.0
	var emitting: bool = false
	var area: Rect2 = Rect2(-100.0, -100.0, 200.0, 200.0)
	var velocity: Vector2 = Vector2(0.0, 40.0)
	var sway: float = 20.0
	var life: float = 4.0
	var speck: float = 5.0
	var _items: Array = []
	var _accum: float = 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		if emitting:
			_accum += rate * delta

			while _accum >= 1.0:
				_accum -= 1.0
				_items.append({
					"pos": area.position + Vector2(randf() * area.size.x, randf() * area.size.y),
					"vel": velocity * randf_range(0.7, 1.3),
					"age": 0.0,
					"life": life * randf_range(0.7, 1.2),
					"phase": randf() * TAU,
					"color": colors[randi() % colors.size()],
					"size": speck * randf_range(0.6, 1.4)
				})

		for item in _items:
			item["age"] += delta
			item["pos"] += item["vel"] * delta + Vector2(sin(item["age"] * 2.2 + item["phase"]) * sway * delta, 0.0)

		_items = _items.filter(func(item) -> bool: return item["age"] < item["life"])
		queue_redraw()

	func _draw() -> void:
		for item in _items:
			var k: float = item["age"] / item["life"]
			var fade: float = minf(k * 6.0, 1.0) * minf((1.0 - k) * 2.5, 1.0)
			var color: Color = item["color"]
			var size: float = item["size"]
			draw_rect(Rect2(item["pos"] - Vector2(size, size) * 0.5, Vector2(size, size)), Color(color.r, color.g, color.b, color.a * fade))


class Shockwave extends Node2D:
	var color: Color = Color(1.0, 0.4, 0.2)
	var max_radius: float = 600.0
	var duration: float = 1.0
	var _time: float = 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		z_index = 50

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

		if _time >= duration:
			queue_free()

	func _draw() -> void:
		var k: float = clampf(_time / maxf(duration, 0.05), 0.0, 1.0)
		var radius: float = max_radius * (1.0 - pow(1.0 - k, 3.0))
		var fade: float = 1.0 - k

		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, Color(color.r, color.g, color.b, 0.9 * fade), 3.0 + 12.0 * fade)
		draw_arc(Vector2.ZERO, radius * 0.86, 0.0, TAU, 72, Color(1.0, 0.95, 0.85, 0.5 * fade), 2.0 + 4.0 * fade)


# A ring of fire that spreads from her. It has safe lanes (gaps), shown before
# it starts to move.
class FireNova extends Node2D:
	var queen = null
	var gap_angles: Array = []
	var gap_half: float = 0.55
	var speed: float = 175.0
	var thickness: float = 22.0
	var max_radius: float = 800.0
	var damage: int = 20
	var telegraph: float = 1.3
	var slack: float = 16.0
	var _time: float = 0.0
	var _radius: float = 30.0
	var _hit: Dictionary = {}

	func _ready() -> void:
		z_index = -1

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(queen) or queen.dead:
			queue_free()
			return

		_time += delta
		queue_redraw()

		if _time < telegraph:
			return

		_radius += speed * delta

		if _radius > max_radius:
			queue_free()
			return

		for victim in queen._all_targets():
			var key: int = victim.get_instance_id()

			if _hit.has(key):
				continue

			var offset: Vector2 = victim.global_position - global_position

			if absf(offset.length() - _radius) > thickness * 0.5 + slack * 0.5:
				continue

			if _in_gap(offset.angle()):
				continue

			_hit[key] = true
			queen._hurt(victim, damage)
			StatusEffects.apply_burn(victim, queen._scaled(queen.fireball_burn_damage), queen.fireball_burn_interval, queen.fireball_burn_duration)

	func _in_gap(angle: float) -> bool:
		for gap in gap_angles:
			if absf(angle_difference(angle, float(gap))) <= gap_half:
				return true

		return false

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)

		if _time < telegraph:
			# The safe lanes, glowing, before the ring starts.
			var k: float = _time / maxf(telegraph, 0.05)
			var length: float = 520.0 * minf(k * 2.0, 1.0)

			for gap in gap_angles:
				var a: float = float(gap)
				var wedge := PackedVector2Array([
					Vector2.ZERO,
					Vector2.from_angle(a - gap_half) * length,
					Vector2.from_angle(a - gap_half * 0.5) * length,
					Vector2.from_angle(a) * length,
					Vector2.from_angle(a + gap_half * 0.5) * length,
					Vector2.from_angle(a + gap_half) * length,
				])
				draw_colored_polygon(wedge, Color(0.45, 1.0, 0.6, 0.10 + 0.10 * pulse))
				draw_line(Vector2.ZERO, Vector2.from_angle(a - gap_half) * length, Color(0.5, 1.0, 0.65, 0.7), 2.0)
				draw_line(Vector2.ZERO, Vector2.from_angle(a + gap_half) * length, Color(0.5, 1.0, 0.65, 0.7), 2.0)

			draw_arc(Vector2.ZERO, 34.0 + 10.0 * pulse, 0.0, TAU, 32, Color(1.0, 0.45, 0.15, 0.8), 3.0)
			return

		# The ring, split by the gaps.
		var sorted: Array = []

		for gap in gap_angles:
			sorted.append(wrapf(float(gap), 0.0, TAU))

		sorted.sort()

		for i in sorted.size():
			var from_angle: float = float(sorted[i]) + gap_half
			var to_angle: float = float(sorted[(i + 1) % sorted.size()]) - gap_half

			if to_angle <= from_angle:
				to_angle += TAU

			draw_arc(Vector2.ZERO, _radius, from_angle, to_angle, 72, Color(1.0, 0.35, 0.1, 0.55 + 0.25 * pulse), thickness)
			draw_arc(Vector2.ZERO, _radius, from_angle, to_angle, 72, Color(1.0, 0.85, 0.4, 0.9), thickness * 0.4)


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
				_fire.global_scale = queen.animated_sprite.global_scale * (radius / maxf(queen.burning_ground_radius, 1.0))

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

# Balance: multiplies the Inspector values when the boss spawns.
@export_range(0.1, 2.0) var boss_hp_scale: float = 0.8


func _on_ready() -> void:
	super._on_ready()
	max_health = maxi(1, roundi(float(max_health) * boss_hp_scale))
	health = max_health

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


# Her death (about 18 seconds): the blow in slow motion, the curse leaving her,
# her last words over falling blossoms, the fall, and she turns to golden light.
func _play_death_cinematic() -> bool:
	if not cinematic_enabled:
		return false

	PhaseFrame.finish_accent(self)
	cinematic_active = true
	_end_title_shown = false
	_music_duck()
	exposed_left = 0.0

	if is_instance_valid(_indicator):
		_indicator.hide()
	if is_instance_valid(_enrage_sprite):
		_enrage_sprite.hide()
	if is_instance_valid(_enrage_aura):
		_enrage_aura.hide()

	# Her bats fall apart while everything else is paused: let them finish falling.
	for bat in bats:
		if is_instance_valid(bat):
			bat.process_mode = Node.PROCESS_MODE_ALWAYS

	# Whatever she left burning in the arena goes out.
	_clear_hazards()

	var ui: Dictionary = _build_cinematic_ui()
	var layer: CanvasLayer = ui["layer"]
	var flash: ColorRect = ui["flash"]
	_cinematic_layer = layer
	var old_mode: Node.ProcessMode = animated_sprite.process_mode
	animated_sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	animated_sprite.speed_scale = 1.0
	_play_if_not(idle_animation)

	var focus: Vector2 = global_position + Vector2(0.0, -14.0) * animated_sprite.global_scale
	var screen: Vector2 = get_viewport().get_visible_rect().size

	_gameplay_camera = get_viewport().get_camera_2d()
	var shot: Camera2D
	if _gameplay_camera != null:
		var center: Vector2 = _gameplay_camera.get_screen_center_position()
		shot = Camera2D.new()
		shot.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(shot)
		shot.global_position = center
		shot.zoom = _gameplay_camera.zoom
		shot.make_current()

	var base_zoom: Vector2 = shot.zoom if shot != null else Vector2.ONE

	# 1) THE BLOW: a white flash, slow motion, everything leans in.
	Engine.time_scale = death_slow_motion_speed
	flash.color = Color(1.0, 1.0, 1.0, 0.0)

	var hit: Tween = layer.create_tween().set_ignore_time_scale(true)
	hit.tween_property(flash, "color:a", 0.9, 0.05)
	hit.tween_property(flash, "color:a", 0.0, 0.9)

	animated_sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)

	if shot != null:
		var lean: Tween = layer.create_tween().set_parallel(true).set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		lean.tween_property(shot, "global_position", focus, death_slow_motion_time)
		lean.tween_property(shot, "zoom", base_zoom * cinematic_zoom_factor, death_slow_motion_time)

	_shake_camera(shot, 9.0, 0.7)
	_spawn_shockwave(global_position, Color(1.0, 0.92, 0.75), 560.0, 1.0)
	await _real_wait(0.25)
	_spawn_shockwave(global_position, Color(1.0, 0.45, 0.3), 420.0, 0.9)
	await _real_wait(maxf(death_slow_motion_time - 0.25, 0.1))

	Engine.time_scale = 1.0

	if not is_inside_tree():
		layer.queue_free()
		return false

	# 2) SILENCE: the game stops, the bars close in, the curse leaves her.
	_paused_for_final_shot = pause_game_during_cinematic and not get_tree().paused
	if _paused_for_final_shot:
		get_tree().paused = true

	var enter: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	enter.tween_property(ui["frame"], "modulate:a", 1.0, 0.7)

	if is_instance_valid(_music):
		_music.duck(-36.0, 0.8)

	var curse := Drift.new()
	curse.colors = [Color(0.85, 0.12, 0.15, 0.9), Color(0.45, 0.1, 0.35, 0.9), Color(0.15, 0.05, 0.15, 0.9)]
	curse.area = Rect2(focus.x - 40.0, focus.y - 40.0, 80.0, 110.0)
	curse.velocity = Vector2(0.0, -55.0)
	curse.rate = 48.0
	curse.life = 3.0
	curse.speck = 6.0
	curse.emitting = true
	curse.z_index = 60
	get_parent().add_child(curse)
	_death_drifts.append(curse)

	# The red curse drains out of her colour.
	_reset_color()
	var release: Tween = layer.create_tween().set_parallel(true)
	release.tween_property(animated_sprite, "modulate", Color.WHITE, 2.6)
	release.tween_property(animated_sprite, "self_modulate", Color.WHITE, 2.6)

	_shake_camera(shot, 2.0, 1.4)
	await _real_wait(1.0)

	# 3) HER LAST WORDS, over blossoms that start to fall.
	var petals := Drift.new()
	petals.colors = [Color(1.0, 0.86, 0.9, 1.0), Color(1.0, 0.72, 0.82, 1.0), Color(1.0, 0.95, 0.95, 1.0)]
	petals.area = Rect2(-40.0, -20.0, screen.x + 80.0, 10.0)
	petals.velocity = Vector2(18.0, 62.0)
	petals.rate = 16.0
	petals.life = 11.0
	petals.speck = 6.0
	petals.z_index = 0
	layer.add_child(petals)
	layer.move_child(petals, 0)

	var total: float = 0.0
	for line in final_words:
		total += maxf(1.6, line.length() * death_words_seconds_per_char) + 0.45

	if shot != null:
		var push: Tween = layer.create_tween()
		push.tween_property(shot, "zoom", base_zoom * cinematic_zoom_factor * 1.12, total).set_trans(Tween.TRANS_SINE)

	var bloom_from: int = final_words.size() / 2

	for i in final_words.size():
		if i == 1:
			curse.emitting = false

		if i == bloom_from and death_blossoms:
			petals.emitting = true

		await _show_caption(ui["caption"], final_words[i], maxf(1.6, final_words[i].length() * death_words_seconds_per_char))

	curse.emitting = false

	# 4) THE FALL, and a held moment.
	var played_fall: bool = _has_animation(death_animation)
	if played_fall:
		_restart_animation(death_animation)
		await animated_sprite.animation_finished

	_shake_camera(shot, 3.5, 0.4)
	await _real_wait(0.9)

	# 5) INTO LIGHT: she glows, rises as golden specks, and is gone.
	if death_dissolve:
		# Keep all release effects on the ALWAYS-processing cinematic layer:
		# the tree may still be paused during this final shot.
		var release_audio := AudioStreamPlayer.new()
		release_audio.stream = preload("res://Assets/Audio/VFX/tomyris_curse_release.wav")
		release_audio.volume_db = -10.0
		layer.add_child(release_audio)
		release_audio.play()
		if is_instance_valid(shot):
			var shake := layer.create_tween().set_ignore_time_scale(true)
			shake.tween_method(_curse_release_shake.bind(shot, shot.offset), 0.0, 3.0, 3.0)
		var light := Drift.new()
		light.colors = [Color(1.0, 0.9, 0.5, 1.0), Color(1.0, 1.0, 0.85, 1.0), Color(1.0, 0.75, 0.35, 1.0)]
		light.area = Rect2(focus.x - 45.0, focus.y - 10.0, 90.0, 80.0)
		light.velocity = Vector2(0.0, -85.0)
		light.rate = 70.0
		light.life = 2.6
		light.speck = 5.0
		light.emitting = true
		light.z_index = 60
		get_parent().add_child(light)
		_death_drifts.append(light)

		var vanish: Tween = layer.create_tween()
		vanish.tween_property(animated_sprite, "modulate", Color(2.2, 1.9, 1.4, 1.0), 1.0)
		vanish.tween_property(animated_sprite, "modulate", Color(2.2, 1.9, 1.4, 0.0), 1.5)

		await _real_wait(0.8)
		_spawn_shockwave(global_position, Color(0.72, 0.36, 0.95), 520.0, 1.2)
		await _real_wait(1.0)
		light.emitting = false

		_spawn_shockwave(global_position, Color(1.0, 0.9, 0.55), 640.0, 1.4)
		flash.color = Color(1.0, 0.97, 0.88, 0.0)
		var pulse: Tween = layer.create_tween().set_ignore_time_scale(true)
		pulse.tween_property(flash, "color:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
		# Restore the original map synchronously while the flash covers it.
		pulse.tween_callback(func(): curse_release_peak.emit())
		pulse.tween_property(flash, "color:a", 0.0, 1.04).set_trans(Tween.TRANS_SINE)
		await pulse.finished
	else:
		await _real_wait(1.0)

	# 6) THE TITLE.
	if not final_stand_end_title.is_empty():
		_end_title_shown = true
		var title: Label = ui["title"]
		title.text = final_stand_end_title
		title.pivot_offset = title.size * 0.5
		title.scale = Vector2(1.5, 1.5)

		var title_in: Tween = layer.create_tween().set_parallel(true)
		title_in.tween_property(title, "modulate:a", 1.0, 0.6)
		title_in.tween_property(title, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await _real_wait(2.2)

		var title_out: Tween = layer.create_tween()
		title_out.tween_property(title, "modulate:a", 0.0, 0.6)
		await _real_wait(0.6)

	petals.emitting = false

	# 7) BACK TO THE GAME.
	if is_instance_valid(_music):
		_music.unduck(1.0)

	var leave: Tween = layer.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	leave.tween_property(ui["frame"], "modulate:a", 0.0, 0.7)
	if shot != null and is_instance_valid(_gameplay_camera):
		leave.tween_property(shot, "global_position", _gameplay_camera.get_screen_center_position(), 0.7)
		leave.tween_property(shot, "zoom", _gameplay_camera.zoom, 0.7)
	await leave.finished

	_restore_final_shot()
	if shot != null:
		shot.queue_free()
	layer.queue_free()
	_cinematic_layer = null

	for drift in _death_drifts:
		if is_instance_valid(drift):
			drift.queue_free()

	_death_drifts.clear()
	animated_sprite.process_mode = old_mode
	cinematic_active = false
	return played_fall


# Continuous, zoom-corrected rumble. No random frame-to-frame jumps.
func _curse_release_shake(elapsed: float, shot: Camera2D, base: Vector2) -> void:
	if not is_instance_valid(shot):
		return
	var build := smoothstep(0.0, 0.65, elapsed)
	var release := 1.0 - smoothstep(1.8, 3.0, elapsed)
	var amplitude := 5.0 * build * release
	var wave := Vector2(sin(TAU * 7.0 * elapsed), 0.65 * sin(TAU * 9.0 * elapsed + 0.6))
	var zoom := shot.zoom
	wave /= Vector2(maxf(absf(zoom.x), 0.01), maxf(absf(zoom.y), 0.01))
	shot.offset = base + wave * amplitude
	shot.force_update_scroll()


func _restore_final_shot() -> void:
	if is_instance_valid(_gameplay_camera) and _gameplay_camera.is_inside_tree():
		_gameplay_camera.make_current()
	_gameplay_camera = null
	if _paused_for_final_shot:
		get_tree().paused = false
		_paused_for_final_shot = false


func _on_death() -> void:
	super._on_death()
	_music_stop()
	if _last_stand_survived and victory_music != null:
		var victory_player := AudioStreamPlayer.new()
		victory_player.stream = victory_music
		victory_player.bus = music_bus
		victory_player.volume_db = music_volume_db
		# On the root, so it keeps playing if the room is removed.
		get_tree().root.add_child(victory_player)
		victory_player.finished.connect(victory_player.queue_free)
		victory_player.play()

	_remove_final_stand_timer()
	_remove_final_aura()
	_show_end_title()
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
	if cinematic_enabled and not cinematic_active:
		PhaseFrame.accent_move(self, global_position, enrage_aura_color)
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

	# Phase two's guard timer is wall-clock combat time. Keep it advancing during
	# attacks so long casts cannot leave her shielded indefinitely.
	if phase_two and not final_stand and not cinematic_active and exposed_left <= 0.0:
		_since_exposed += delta

		if _since_exposed >= guaranteed_window_every:
			_expose(guaranteed_window_time)

	velocity = Vector2.ZERO

	if dead:
		return

	if final_stand:
		_final_stand_tick(delta)

	if frozen or attacking or hurt:
		return

	var target: Node2D = find_nearest_target()

	if target == null:
		_play_if_not(idle_animation)
		return

	_face(target.global_position.x)
	# Last Stand: the director picks her next move (see LAST STAND above).
	if final_stand:
		if not _final_busy and _final_rest_left <= 0.0:
			_run_final_move(target)
		return

	var distance: float = global_position.distance_to(target.global_position)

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


func _launch_fireball(aim_at: Vector2, angle_offset_degrees: float = 0.0, speed_scale: float = 1.0, damage_scale: float = 1.0) -> void:
	var muzzle := Vector2(fireball_muzzle.x * _facing_x(), fireball_muzzle.y) * animated_sprite.global_scale
	var origin: Vector2 = global_position + muzzle
	var direction: Vector2 = origin.direction_to(aim_at).rotated(deg_to_rad(angle_offset_degrees))

	if direction == Vector2.ZERO:
		direction = Vector2(_facing_x(), 0.0)

	Sfx.play(Sfx.FIRE, 0.9, -16.0)
	var ball := Fireball.new()
	ball.queen = self
	ball.direction = direction
	ball.speed = fireball_speed * speed_scale
	ball.damage_scale = damage_scale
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
func _fireball_landed(world_pos: Vector2, victim, damage_scale: float = 1.0) -> void:
	Sfx.play(Sfx.FIRE_BURST, 1.1, -18.0)
	_spawn_effect(fireball_impact_animation, world_pos)

	if victim != null and _is_valid_target(victim):
		_hurt(victim, maxi(1, roundi(float(fireball_damage) * damage_scale)))
		StatusEffects.apply_burn(victim, maxi(1, roundi(float(_scaled(fireball_burn_damage)) * damage_scale)), fireball_burn_interval, fireball_burn_duration)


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
	Sfx.play(Sfx.FROST_WAIL)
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
	if spawned > 0:
		Sfx.play(Sfx.BAT_SWARM)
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
func _meteor_aimed(id: int, count: int = -1) -> void:
	for i in (meteor_count if count < 0 else count):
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
	_launch_meteor_with_size(world_pos, meteor_radius, meteor_damage)


func _launch_meteor_with_size(world_pos: Vector2, impact_radius: float, impact_damage: int) -> void:
	var meteor := Meteor.new()
	meteor.queen = self
	meteor.warning_time = meteor_warning_time
	meteor.fall_time = meteor_fall_time
	meteor.fall_offset = meteor_fall_offset
	meteor.radius = impact_radius
	meteor.damage = impact_damage
	meteor.squash = warning_squash

	get_parent().add_child(meteor)
	meteor.global_position = world_pos


# Called by a meteor when it lands.
func _meteor_landed(world_pos: Vector2, impact_radius: float = -1.0, impact_damage: int = -1, fire_radius: float = -1.0, fire_duration: float = -1.0, fx_scale: float = 1.0, shake_strength: float = 0.0) -> void:
	Sfx.play(Sfx.ROCKFALL, 0.85)
	var impact_fx: AnimatedSprite2D = _spawn_effect(meteor_impact_animation, world_pos)

	if impact_fx != null and fx_scale != 1.0:
		impact_fx.global_scale *= fx_scale

	if shake_strength > 0.0:
		_shake_camera(get_viewport().get_camera_2d(), shake_strength, 0.35)

	if impact_radius < 0.0:
		impact_radius = meteor_radius
	if impact_damage < 0:
		impact_damage = meteor_damage

	for victim in _hit_circle(world_pos, impact_radius, impact_damage):
		StatusEffects.apply_burn(victim, _scaled(meteor_burn_damage), meteor_burn_interval, meteor_burn_duration)

	var fire := BurningGround.new()
	fire.queen = self
	fire.radius = burning_ground_radius if fire_radius < 0.0 else fire_radius
	fire.duration = burning_ground_duration if fire_duration < 0.0 else fire_duration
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

	Sfx.play(Sfx.BLINK)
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
