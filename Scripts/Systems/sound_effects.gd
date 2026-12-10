extends Node

const SLASH = preload("res://Assets/Audio/SFX/slash.wav")
const ARROW = preload("res://Assets/Audio/SFX/arrow.wav")
const DASH = preload("res://Assets/Audio/SFX/dash.wav")
const FIRE = preload("res://Assets/Audio/SFX/fire.wav")
const ICE = preload("res://Assets/Audio/SFX/ice.wav")
const IMPACT = preload("res://Assets/Audio/SFX/impact.wav")
const HIT = preload("res://Assets/Audio/SFX/hit.wav")
const HEAL = preload("res://Assets/Audio/SFX/heal.wav")
const MAGIC = preload("res://Assets/Audio/SFX/magic.wav")
const SWITCH = preload("res://Assets/Audio/SFX/switch.wav")
const DOWN = preload("res://Assets/Audio/SFX/down.wav")
const WARNING = preload("res://Assets/Audio/SFX/warning.wav")
const CLEAR = preload("res://Assets/Audio/SFX/clear.wav")
const VOICE = preload("res://Assets/Audio/SFX/voice.wav")
const CLICK = preload("res://Assets/Audio/SFX/click.wav")

const FOOTSTEP = preload("res://Assets/Audio/SFX/footstep.wav")
const BLADE_WAVE = preload("res://Assets/Audio/SFX/blade_wave.wav")
const HEAVY_BOW = preload("res://Assets/Audio/SFX/heavy_bow.wav")
const WAR_CRY = preload("res://Assets/Audio/SFX/war_cry.wav")
const SUMMON_CHORD = preload("res://Assets/Audio/SFX/summon_chord.wav")
const ARROW_STRIKE = preload("res://Assets/Audio/SFX/arrow_strike.wav")
const ICE_SHATTER = preload("res://Assets/Audio/SFX/ice_shatter.wav")
const FIRE_BURST = preload("res://Assets/Audio/SFX/fire_burst.wav")
const HOLY_STRIKE = preload("res://Assets/Audio/SFX/holy_strike.wav")
const SHIELD = preload("res://Assets/Audio/SFX/shield.wav")
const CLAW = preload("res://Assets/Audio/SFX/claw.wav")
const LANCE = preload("res://Assets/Audio/SFX/lance.wav")
const BLINK = preload("res://Assets/Audio/SFX/blink.wav")
const CHANT = preload("res://Assets/Audio/SFX/chant.wav")
const SHADOW_ORBS = preload("res://Assets/Audio/SFX/shadow_orbs.wav")
const BOLT = preload("res://Assets/Audio/SFX/bolt.wav")
const ROCKFALL = preload("res://Assets/Audio/SFX/rockfall.wav")
const METEOR_FALL = preload("res://Assets/Audio/SFX/meteor_fall.wav")
const FROST_WAIL = preload("res://Assets/Audio/SFX/frost_wail.wav")
const NOVA = preload("res://Assets/Audio/SFX/nova.wav")
const BAT_SWARM = preload("res://Assets/Audio/SFX/bat_swarm.wav")

const VOICE_LIMIT := 12
var voices: Array[AudioStreamPlayer] = []
var last_played: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index in range(VOICE_LIMIT):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)

func play(sound: AudioStream, pitch: float = 1.0, volume_db: float = -12.0) -> void:
	# A single area attack can hit an entire wave on the same tick.
	var now := Time.get_ticks_msec()
	if now - int(last_played.get(sound, -1000)) < 35:
		return
	var selected: AudioStreamPlayer
	for voice in voices:
		if not voice.playing:
			selected = voice
			break
		if voice.volume_db < volume_db and (selected == null or voice.volume_db < selected.volume_db):
			selected = voice
	if selected != null:
		selected.stream = sound
		selected.pitch_scale = pitch
		selected.volume_db = volume_db
		selected.play()
		last_played[sound] = now

func connect_footsteps(sprite: AnimatedSprite2D, walk: StringName, sound: AudioStream = FOOTSTEP) -> void:
	sprite.frame_changed.connect(_on_walk_frame.bind(sprite, walk, sound))

func _on_walk_frame(sprite: AnimatedSprite2D, walk: StringName, sound: AudioStream = FOOTSTEP) -> void:
	if sprite.animation != walk or not sprite.is_visible_in_tree():
		return
	if not sprite.get_viewport_rect().has_point(sprite.get_global_transform_with_canvas().origin):
		return
	var frame_count := sprite.sprite_frames.get_frame_count(walk)
	if sprite.frame == 0 or sprite.frame == floori(frame_count * 0.5):
		play(sound, 1.0, -27.0)
