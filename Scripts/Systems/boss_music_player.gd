class_name BossMusicPlayer
extends Node

# Plays boss themes with crossfades between tracks or song segments:
#   - the start of the fight fades in
#   - each part loops by crossfading into its own beginning (no click, no gap)
#   - the jump to phase two is a crossfade, not a cut
#   - the music can be ducked (quieter) during a cinematic and brought back
#   - stopping fades out, then removes itself
#
# It lives in the scene root, so it survives the boss dying and the game being
# paused. All fades use real time, so slow motion does not stretch them.
#
# The bosses create it for you. Usage from code:
#   var music := BossMusicPlayer.new()
#   get_tree().root.add_child(music)
#   music.setup(stream, &"Master", -6.0, 105.0)
#   music.start(1.5)
#   music.go_phase_two(1.2)
#   music.stop(2.5)

const SILENT_DB: float = -60.0

var stream: AudioStream
var volume_db: float = -6.0
# Where phase one ends and phase two begins in the song (seconds).
var phase_two_start: float = 0.0
# Where phase two jumps back to its start (seconds). 0 = the end of the song.
var phase_two_end: float = 0.0
# Phase one repeats when it reaches the split. Off: it fades out there instead.
var loop_phase_one: bool = true
# How long the crossfade at every loop point is.
var loop_crossfade: float = 0.8

var _players: Array[AudioStreamPlayer] = []
var _current: int = 0
var _levels: Array[float] = [SILENT_DB, SILENT_DB]
var _ramps: Array = [{}, {}]
var _duck_db: float = 0.0
var _duck_ramp: Dictionary = {}
var _segment_start: float = 0.0
var _segment_end: float = 0.0
var _phase: int = 1
var _stopping: bool = false
var _free_left: float = 0.0
var _last_ms: int = 0
var _loop_cooldown: float = 0.0


static func start_intro(room: Node, song: AudioStream) -> BossMusicPlayer:
	var music := BossMusicPlayer.new()
	room.add_child(music)
	music.setup(song, &"Master", -6.0, 0.0)
	music.start()
	return music


# Keep the active channel and playhead while transferring room music to the boss.
func continue_into_combat(bus: StringName, volume: float, crossfade: float, split: float, loop_intro: bool) -> void:
	reparent(get_tree().root)
	volume_db = volume
	loop_crossfade = crossfade
	phase_two_start = split
	_segment_end = split
	loop_phase_one = loop_intro
	for channel in _players:
		channel.bus = bus


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_ms = Time.get_ticks_msec()


func setup(song: AudioStream, bus: StringName, volume: float, split_time: float, loop_end: float = 0.0) -> void:
	stream = song
	volume_db = volume
	phase_two_start = split_time
	phase_two_end = loop_end

	var length: float = stream.get_length() if stream != null else 0.0

	if length > 0.0:
		if phase_two_start >= length - 1.0:
			push_warning("[BossMusic] phase two start (%.1f s) is past the end of the song (%.1f s)." % [phase_two_start, length])
			phase_two_start = maxf(length - 1.0, 0.0)

		if phase_two_end > length:
			phase_two_end = 0.0

	for i in 2:
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = bus
		player.volume_db = SILENT_DB
		add_child(player)
		player.finished.connect(_on_player_finished.bind(i))
		_players.append(player)


# Starts phase one from the beginning.
func start(fade_in: float = 1.5) -> void:
	if _players.is_empty() or stream == null:
		return

	_phase = 1
	_segment_start = 0.0
	_segment_end = phase_two_start
	_current = 0
	_levels = [SILENT_DB, SILENT_DB]
	_play_on(0, 0.0)
	_fade(0, 0.0, fade_in)


# Crossfades into the second part of the song.
func go_phase_two(fade_seconds: float = 1.2) -> void:
	if _players.is_empty() or _phase == 2 or _stopping:
		return

	_phase = 2
	_crossfade_to(phase_two_start, phase_two_end, fade_seconds)
	unduck(fade_seconds)


# Switch to a full-length track and loop it from the beginning.
func change_track(song: AudioStream, fade_seconds: float) -> void:
	if song == null or song == stream or _players.is_empty() or _stopping:
		return

	stream = song
	_phase = 2
	_crossfade_to(0.0, 0.0, fade_seconds)
	unduck(fade_seconds)


# Makes the music quieter (db is relative to the normal volume, e.g. -24).
func duck(db: float, seconds: float = 0.7) -> void:
	_duck_ramp = {"from": _duck_db, "to": db, "total": maxf(seconds, 0.01), "left": maxf(seconds, 0.01)}


func unduck(seconds: float = 1.0) -> void:
	duck(0.0, seconds)


# Fades out, then removes itself.
func stop(fade_out: float = 2.5) -> void:
	if _stopping:
		return

	_stopping = true
	_free_left = maxf(fade_out, 0.01)

	for i in 2:
		_fade(i, SILENT_DB, fade_out)


func is_phase_two() -> bool:
	return _phase == 2


# --- internals ---

func _play_on(index: int, from_seconds: float) -> void:
	_players[index].stream = stream
	_players[index].play(from_seconds)


# Brings the idle player in at 'from' while the current one fades away.
func _crossfade_to(from_seconds: float, to_seconds: float, fade_seconds: float) -> void:
	var old: int = _current
	var new_index: int = 1 - old
	var fade: float = maxf(fade_seconds, 0.02)

	_segment_start = from_seconds
	_segment_end = to_seconds
	_current = new_index
	_loop_cooldown = fade + 0.2

	_levels[new_index] = SILENT_DB
	_play_on(new_index, from_seconds)
	_fade(new_index, 0.0, fade)

	if _players[old].playing:
		_fade(old, SILENT_DB, fade, true)


func _fade(index: int, to_db: float, seconds: float, stop_when_done: bool = false) -> void:
	_ramps[index] = {
		"from": _levels[index], "to": to_db,
		"total": maxf(seconds, 0.01), "left": maxf(seconds, 0.01),
		"stop": stop_when_done
	}


func _segment_length_end() -> float:
	if _segment_end > _segment_start:
		return _segment_end

	return stream.get_length() if stream != null else 0.0


func _on_player_finished(index: int) -> void:
	# The stream ran out (no end point set): loop the part.
	if _stopping or index != _current:
		return

	_loop_part()


func _loop_part() -> void:
	if _phase == 1 and not loop_phase_one:
		stop(loop_crossfade)
		return

	_crossfade_to(_segment_start, _segment_end, loop_crossfade)


func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var dt: float = float(now - _last_ms) / 1000.0
	_last_ms = now

	if _players.is_empty():
		return

	# Fades (one per player).
	for i in 2:
		var ramp: Dictionary = _ramps[i]

		if ramp.is_empty():
			continue

		ramp["left"] = maxf(float(ramp["left"]) - dt, 0.0)
		var t: float = 1.0 - float(ramp["left"]) / float(ramp["total"])
		_levels[i] = lerpf(float(ramp["from"]), float(ramp["to"]), _smooth(t))

		if float(ramp["left"]) <= 0.0:
			if ramp["stop"]:
				_players[i].stop()

			_ramps[i] = {}

	# Duck.
	if not _duck_ramp.is_empty():
		_duck_ramp["left"] = maxf(float(_duck_ramp["left"]) - dt, 0.0)
		var k: float = 1.0 - float(_duck_ramp["left"]) / float(_duck_ramp["total"])
		_duck_db = lerpf(float(_duck_ramp["from"]), float(_duck_ramp["to"]), _smooth(k))

		if float(_duck_ramp["left"]) <= 0.0:
			_duck_ramp = {}

	for i in 2:
		_players[i].volume_db = maxf(volume_db + _levels[i] + _duck_db, SILENT_DB)

	if _stopping:
		_free_left -= dt

		if _free_left <= 0.0:
			queue_free()

		return

	# Loop point: start the crossfade a little before the part ends.
	_loop_cooldown = maxf(_loop_cooldown - dt, 0.0)
	var current: AudioStreamPlayer = _players[_current]

	if _loop_cooldown <= 0.0 and current.playing:
		var end: float = _segment_length_end()

		if end > 0.0:
			var fade: float = minf(loop_crossfade, maxf((end - _segment_start) * 0.5, 0.05))
			var position: float = current.get_playback_position() + AudioServer.get_time_since_last_mix()

			if position >= end - fade:
				_loop_part()
