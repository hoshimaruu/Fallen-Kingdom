extends CharacterBody2D

# Emitted for HUDs, cameras and score keeping.
signal health_changed(current: int, maximum: int)
signal died(character)
# War Cry (attack3): for HUDs, sound and effects.
signal buff_started(duration: float)
signal buff_ended

# --- Movement ---
@export var speed: float = 180.0

# --- Health ---
@export var max_health: int = 240
## Respawn time in seconds.
@export var respawn_time: float = 3.0

# --- Attack damage ---
@export var attack1_damage: int = 30
# Animation frame where the sword connects, and how long the hit stays active.
@export var attack1_hit_frame: int = 2
## Attack1 hit window in seconds.
@export var attack1_hit_window: float = 0.2
# Sword reach box in front of the knight (pixels). Bigger = easier to hit.
@export var attack1_reach: float = 70.0
## Attack1 height in pixels.
@export var attack1_height: float = 70.0
## Attack1 behind in pixels.
@export var attack1_behind: float = 10.0
## Seconds between piercing slash waves.
@export var slash_cooldown: float = 3.0
var slash_cd_left: float = 0.0
## Horizontal spawn distance of a slash wave from the Knight, in pixels.
@export var slash_spawn_offset: float = 35.0
## Direct hit damage before the War Cry multiplier.
@export var attack2_damage: int = 45

# --- Knight slash (attack2 projectile) ---
@export var slash_scene: PackedScene
## Slash release frame (zero-based animation index).
@export var slash_release_frame: int = 8

# --- War Cry (attack3): a self buff ---
# Press attack3 to roar: for a few seconds he hits harder, moves and swings
# faster, takes less damage and cannot be staggered. Then it has a cooldown.
# Frame of the attack3 animation where the buff starts.
@export var buff_cast_frame: int = 2
## Buff duration in seconds.
@export var buff_duration: float = 8.0
# Counted from the moment the buff starts (so it includes the buff itself).
@export var buff_cooldown: float = 16.0
# Melee and the slash projectile: 1.5 = 50% more damage.
@export var buff_damage_multiplier: float = 1.5
## Buff speed multiplier. A value of 1 uses the base value.
@export var buff_speed_multiplier: float = 1.3
# Speed of all his animations while buffed (also makes the swings quicker).
@export var buff_animation_speed: float = 1.25
# 0.25 = takes 25% less damage while buffed.
@export_range(0.0, 1.0) var buff_damage_reduction: float = 0.25
# While buffed, enemy attacks cannot stagger him.
@export var buff_stagger_immune: bool = true
# The glow around him while the buff lasts (uses the Barrier sprite).
@export var buff_aura_color: Color = Color(1.0, 0.8, 0.3, 0.9)
@export var buff_text: String = "WAR CRY!"
# Only for the code-drawn glow (when the scene has no Barrier node):
# size and height of the ring around him.
@export var aura_radius: float = 34.0
## Aura height in pixels.
@export var aura_height: float = 18.0

# --- Attack area ---
@export var attack_area_distance: float = 35.0

# --- Hit flash ---
@export var hit_flash_color: Color = Color(1.0, 0.25, 0.25, 1.0)
## Hit flash time in seconds.
@export var hit_flash_time: float = 0.25

# --- Stagger ---
# Damage never interrupts movement or attacks. Only stagger() does
# (an enemy attack asks for it with take_damage(amount, true)).
# Turn this on for a character that should ignore stagger completely.
@export var stagger_immune: bool = false

# Overlapping bodies push each other apart, and players that spawn on the same
# spot can get shoved away fast. With this on, players walk through each other.
@export var players_ignore_each_other: bool = true

# --- State ---
var player_id: int = 0
# False when no player is controlling this character (see CharacterSwitcher).
var controlled: bool = true
var health: int
var dead: bool = false
# Read-only HUD observation of the original respawn timer.
var _hud_respawn_timer: SceneTreeTimer
var _hud_respawn_duration: float = 0.0
# A Map 1 boss wipe can hold automatic respawn until the retry is accepted.
var _retry_respawn_held: bool = false
var _death_ticket: int = 0
var hurt: bool = false
var hurt_id: int = 0
var attacking: bool = false
# No longer used (attack3 is a buff now). Kept so other scripts do not break.
var blocking: bool = false
var buffed: bool = false
var buff_time_left: float = 0.0
var buff_cd_left: float = 0.0
var current_attack: String = ""
var attack_id: int = 0
var hit_targets: Array = []

var base_modulate: Color = Color.WHITE
var flash_tween: Tween

# --- Input action names (filled in by _setup_actions) ---
var act_up: String
var act_down: String
var act_left: String
var act_right: String
var act_attack1: String
var act_attack2: String
var act_attack3: String

# --- Nodes ---
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_area: Area2D = $AttackArea
# The War Cry glow. Uses a "Barrier" AnimatedSprite2D child if the scene has one;
# otherwise a ring is drawn by code, so no extra node is needed.
var barrier: Node2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var healthbar: Node = get_node_or_null("Healthbar")  # optional


# =========================================================
# READY
# =========================================================

func _ready() -> void:
	Sfx.connect_footsteps(animated_sprite, &"walk")
	add_to_group("players")
	call_deferred("_ignore_other_players")

	# Top-down game: Floating stops bodies being carried along like moving platforms
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	player_id = _detect_player_id()

	_setup_actions()

	if not InputMap.has_action(act_up):
		push_warning("Input action '%s' doesn't exist. Add the PlayerInput autoload (player_input.gd) or create the actions in the Input Map." % act_up)

	health = max_health
	dead = false
	hurt = false
	attacking = false
	blocking = false

	barrier = get_node_or_null("Barrier") as Node2D

	if barrier == null:
		barrier = WarCryAura.new()
		barrier.name = "WarCryAura"
		barrier.position = Vector2(0.0, -aura_height)
		barrier.z_index = -1
		add_child(barrier)

	if healthbar != null:
		healthbar.init_health(health)

	base_modulate = animated_sprite.modulate

	attack_area.monitoring = false
	barrier.visible = false
	collision_shape.set_deferred("disabled", false)

	# The aura repeats for as long as the buff lasts.
	if barrier is AnimatedSprite2D:
		var aura_sprite := barrier as AnimatedSprite2D

		if aura_sprite.sprite_frames != null and aura_sprite.sprite_frames.has_animation(aura_sprite.animation):
			aura_sprite.sprite_frames.set_animation_loop(aura_sprite.animation, true)

	update_attack_area_direction()

	print("KNIGHT READY | PLAYER ID: ", player_id, " | HP: ", health)
	print("ANIMATIONS: ", animated_sprite.sprite_frames.get_animation_names())


func _detect_player_id() -> int:
	# Reads the number from the parent node name: Player1, Player2, Player3 or Player4
	var parent_name: String = String(get_parent().name)

	if parent_name.begins_with("Player") and parent_name.substr(6).is_valid_int():
		return clampi(parent_name.substr(6).to_int(), 1, 4)

	push_warning("%s is not under Player1 - Player4 (parent: %s), using Player 1 controls." % [name, parent_name])
	return 0


# Called by CharacterSwitcher. 1-4 = controlled by that player's input.
# 0 = nobody controls this character: it just stands there.
func set_controller(new_id: int) -> void:
	player_id = new_id
	controlled = new_id >= 1
	_setup_actions()


func _setup_actions() -> void:
	var prefix: String = "p%d_" % maxi(player_id, 1)

	act_up = prefix + "up"
	act_down = prefix + "down"
	act_left = prefix + "left"
	act_right = prefix + "right"
	act_attack1 = prefix + "attack1"
	act_attack2 = prefix + "attack2"
	act_attack3 = prefix + "attack3"


# =========================================================
# HELPERS
# =========================================================

func _restart_animation(anim_name: String) -> void:
	animated_sprite.stop()
	animated_sprite.animation = anim_name
	animated_sprite.frame = 0
	animated_sprite.play()


func _clear_combat_state() -> void:
	attack_id += 1
	attacking = false
	blocking = false
	current_attack = ""
	velocity = Vector2.ZERO
	attack_area.monitoring = false


func update_attack_area_direction() -> void:
	attack_area.position.x = -abs(attack_area_distance) if animated_sprite.flip_h else abs(attack_area_distance)


# Runs deferred, so every character in the scene is already in the "players"
# group no matter which one is ready first.
func _ignore_other_players() -> void:
	if not players_ignore_each_other:
		return

	for other in get_tree().get_nodes_in_group("players"):
		if other == self or not other is PhysicsBody2D:
			continue

		add_collision_exception_with(other)
		other.add_collision_exception_with(self)


func flash_red() -> void:
	if flash_tween:
		flash_tween.kill()

	animated_sprite.modulate = hit_flash_color

	flash_tween = create_tween()
	flash_tween.tween_property(animated_sprite, "modulate", base_modulate, hit_flash_time)


# =========================================================
# PHYSICS
# =========================================================

func _physics_process(delta: float) -> void:
	slash_cd_left = maxf(0.0, slash_cd_left - delta)
	_update_buff(delta)

	if dead or hurt:
		velocity = Vector2.ZERO
		return

	if attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Nobody controls this character right now.
	if not controlled:
		velocity = Vector2.ZERO
		if animated_sprite.animation != "idle":
			animated_sprite.play("idle")
		return

	var direction := Input.get_vector(act_left, act_right, act_up, act_down)

	velocity = direction * speed * (buff_speed_multiplier if buffed else 1.0)
	move_and_slide()

	if direction.x != 0:
		animated_sprite.flip_h = direction.x < 0
		update_attack_area_direction()

	var wanted_anim := "walk" if direction != Vector2.ZERO else "idle"
	if animated_sprite.animation != wanted_anim:
		animated_sprite.play(wanted_anim)

	if Input.is_action_just_pressed(act_attack1):
		start_attack("attack1")
	elif Input.is_action_just_pressed(act_attack2):
		start_attack("attack2")
	elif Input.is_action_just_pressed(act_attack3):
		start_buff()


# =========================================================
# ATTACKS
# =========================================================

func _attack_alive(id: int) -> bool:
	return is_inside_tree() and not dead and not hurt and id == attack_id


func start_attack(attack_name: String) -> void:
	if attacking or hurt or dead:
		return
	if attack_name == "attack2":
		if slash_cd_left > 0.0:
			return
		slash_cd_left = slash_cooldown

	GameStats.record_skill(player_id)
	attack_id += 1
	var my_id: int = attack_id

	hit_targets.clear()
	attacking = true
	current_attack = attack_name
	velocity = Vector2.ZERO

	update_attack_area_direction()
	attack_area.monitoring = false

	_restart_animation(attack_name)

	if attack_name == "attack1":
		attack_area.monitoring = true

	await get_tree().physics_frame

	if not _attack_alive(my_id):
		return

	if attack_name == "attack1":
		await _melee_window(my_id)

		if not _attack_alive(my_id):
			return
	elif attack_name == "attack2":
		await wait_for_slash_frame(my_id)

		if not _attack_alive(my_id):
			return

		fire_slash()

	await animated_sprite.animation_finished

	if not _attack_alive(my_id):
		return

	attacking = false
	current_attack = ""
	attack_area.monitoring = false
	animated_sprite.play("idle")


# Checks the sword area over several physics frames. Area2D overlaps only
# update after a physics step, so a single check right after enabling the
# area can miss enemies that are standing inside it.
func _melee_window(id: int) -> void:
	var last_frame: int = animated_sprite.sprite_frames.get_frame_count("attack1") - 1
	var target_frame: int = mini(attack1_hit_frame, last_frame)

	while animated_sprite.frame < target_frame:
		await animated_sprite.frame_changed

		if not _attack_alive(id):
			return

	Sfx.play(Sfx.SLASH)
	var time_left: float = attack1_hit_window

	while time_left > 0.0:
		do_melee_damage()
		await get_tree().physics_frame

		if not _attack_alive(id):
			return

		time_left -= get_physics_process_delta_time()


func do_melee_damage() -> void:
	# Two ways to find targets, so a swing does not depend on collision timing:
	# the AttackArea overlaps, plus a simple box test in front of the knight
	# against every enemy.
	var candidates: Array = attack_area.get_overlapping_bodies()

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not candidates.has(enemy) and _in_melee_box(enemy):
			candidates.append(enemy)

	for body in candidates:
		if body == self:
			continue
		if not body.is_in_group("enemies"):
			continue
		if "dead" in body and body.dead:
			continue
		if body in hit_targets:
			continue
		if not body.has_method("take_damage"):
			continue

		hit_targets.append(body)
		GameStats.hit(body, roundi(float(attack1_damage) * _damage_multiplier()), player_id)


func _in_melee_box(enemy) -> bool:
	if not is_instance_valid(enemy) or not (enemy is Node2D):
		return false

	var offset: Vector2 = enemy.global_position - global_position
	var facing: float = -1.0 if animated_sprite.flip_h else 1.0
	var forward: float = offset.x * facing

	return forward >= -attack1_behind and forward <= attack1_reach and absf(offset.y) <= attack1_height * 0.5


func wait_for_slash_frame(id: int) -> void:
	# Never wait for a frame the animation doesn't have
	var last_frame: int = animated_sprite.sprite_frames.get_frame_count("attack2") - 1
	var target_frame: int = mini(slash_release_frame, last_frame)

	while animated_sprite.frame < target_frame:
		await animated_sprite.frame_changed

		if not _attack_alive(id):
			return


func fire_slash() -> void:
	if slash_scene == null:
		print("ERROR: SLASH SCENE IS NOT ASSIGNED")
		return

	var slash = slash_scene.instantiate()
	GameStats.tag_source(slash, player_id)
	var container: Node = get_parent().get_parent()

	if container == null:
		container = get_tree().current_scene

	container.add_child(slash)
	Sfx.play(Sfx.BLADE_WAVE)

	var facing_direction := -1.0 if animated_sprite.flip_h else 1.0

	slash.global_position = global_position + Vector2(facing_direction * slash_spawn_offset, 0)
	slash.direction = Vector2(facing_direction, 0)

	if "damage" in slash:
		slash.damage = roundi(float(attack2_damage) * _damage_multiplier())

	if facing_direction < 0:
		slash.scale.x = -1


# =========================================================
# WAR CRY (attack3): a self buff
# =========================================================

func start_buff() -> void:
	if attacking or hurt or dead or buffed or buff_cd_left > 0.0:
		return

	GameStats.record_skill(player_id)
	attack_id += 1
	var my_id: int = attack_id

	attacking = true
	current_attack = "attack3"
	velocity = Vector2.ZERO
	attack_area.monitoring = false

	_restart_animation("attack3")

	# The buff starts on the cast frame of the animation.
	var last_frame: int = animated_sprite.sprite_frames.get_frame_count("attack3") - 1
	var target_frame: int = mini(buff_cast_frame, last_frame)

	while animated_sprite.frame < target_frame:
		await animated_sprite.frame_changed

		if not _attack_alive(my_id):
			return

	_begin_buff()

	await animated_sprite.animation_finished

	if not _attack_alive(my_id):
		return

	attacking = false
	current_attack = ""
	animated_sprite.play("idle")


func _begin_buff() -> void:
	buffed = true
	buff_time_left = buff_duration
	buff_cd_left = buff_cooldown
	animated_sprite.speed_scale = buff_animation_speed

	barrier.visible = true
	barrier.modulate = buff_aura_color

	if barrier is AnimatedSprite2D:
		(barrier as AnimatedSprite2D).play()

	if buff_text != "":
		_float_text(buff_text, buff_aura_color)

	print("KNIGHT WAR CRY | %.1fs | DAMAGE x%.2f | SPEED x%.2f" % [buff_duration, buff_damage_multiplier, buff_speed_multiplier])
	Sfx.play(Sfx.WAR_CRY)
	buff_started.emit(buff_duration)


func _end_buff() -> void:
	if not buffed:
		return

	buffed = false
	buff_time_left = 0.0
	animated_sprite.speed_scale = 1.0

	barrier.visible = false

	if barrier is AnimatedSprite2D:
		(barrier as AnimatedSprite2D).stop()

	print("KNIGHT WAR CRY ENDED")
	buff_ended.emit()


func _update_buff(delta: float) -> void:
	buff_cd_left = maxf(buff_cd_left - delta, 0.0)

	if not buffed:
		return

	buff_time_left -= delta

	if buff_time_left <= 0.0:
		_end_buff()
		return

	# The aura blinks during the last 2 seconds as a warning.
	if buff_time_left < 2.0:
		barrier.modulate.a = buff_aura_color.a * (0.45 + 0.55 * absf(sin(buff_time_left * 10.0)))
	else:
		barrier.modulate.a = buff_aura_color.a


func _damage_multiplier() -> float:
	return buff_damage_multiplier if buffed else 1.0


# For HUDs: is the buff on, for how long, and when can it be used again.
func get_buff_status() -> Dictionary:
	return {
		"active": buffed,
		"remaining": buff_time_left,
		"duration": buff_duration,
		"cooldown_left": buff_cd_left,
		"cooldown": buff_cooldown,
		"ready": not buffed and buff_cd_left <= 0.0
	}


func _float_text(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 14)
	label.position = Vector2(-34.0, -46.0)
	label.z_index = 100
	add_child(label)

	var rise: Tween = label.create_tween()
	rise.set_parallel(true)
	rise.tween_property(label, "position:y", label.position.y - 22.0, 1.2)
	rise.tween_property(label, "modulate:a", 0.0, 0.6).set_delay(0.6)
	rise.chain().tween_callback(label.queue_free)


# =========================================================
# DAMAGE / DEATH / RESPAWN
# =========================================================

func _update_healthbar() -> void:
	health_changed.emit(health, max_health)

	if healthbar != null:
		healthbar.health = health


# Public: heal effects and any future healing source should call this, so the
# health bar and signals stay in sync. Returns how much was really healed.
func heal(amount: int) -> int:
	if dead or amount <= 0:
		return 0

	var old_health: int = health
	health = mini(health + amount, max_health)
	_update_healthbar()

	return health - old_health


# Damage never interrupts movement or attacks. Pass do_stagger = true (or call
# stagger()) for enemy attacks that should.
func take_damage(damage: int, do_stagger: bool = false) -> void:
	if dead:
		return

	var stats_raw_damage := maxi(damage, 0)
	var stats_hp_before := health
	if buffed:
		damage = roundi(float(damage) * (1.0 - buff_damage_reduction))

	GameStats.record_block(player_id, mini(stats_raw_damage, stats_hp_before) - mini(maxi(damage, 0), stats_hp_before))
	health = max(health - damage, 0)
	GameStats.record_received(player_id, stats_hp_before - health)
	if health > 0:
		Sfx.play(Sfx.HIT)
	print("KNIGHT HP: ", health, "/", max_health)
	_update_healthbar()

	# Red flash, even while attacking
	if damage > 0:
		flash_red()

	if health <= 0:
		die()
		return

	if do_stagger:
		stagger()


func stagger(duration: float = 0.0) -> void:
	# The War Cry makes him unstoppable while it lasts.
	if dead or stagger_immune or (buffed and buff_stagger_immune):
		return

	hurt = true
	hurt_id += 1
	var my_hurt: int = hurt_id

	_clear_combat_state()
	_restart_animation("hurt")

	if duration > 0.0:
		await get_tree().create_timer(duration).timeout
	else:
		await animated_sprite.animation_finished

	if dead or my_hurt != hurt_id:
		return

	hurt = false
	animated_sprite.play("idle")


func die() -> void:
	if dead:
		return
	_hud_respawn_timer = null

	dead = true
	GameStats.record_death(player_id)
	Sfx.play(Sfx.DOWN)
	_death_ticket += 1
	var death_ticket: int = _death_ticket
	hurt = false
	hurt_id += 1
	_clear_combat_state()
	_end_buff()

	collision_shape.set_deferred("disabled", true)
	_restart_animation("death")

	print("KNIGHT DIED")
	died.emit(self)
	if _retry_respawn_held or death_ticket != _death_ticket:
		return

	await animated_sprite.animation_finished
	if not is_inside_tree() or _retry_respawn_held or death_ticket != _death_ticket:
		return
	var respawn_timer: SceneTreeTimer = get_tree().create_timer(respawn_time)
	_hud_respawn_timer = respawn_timer
	_hud_respawn_duration = respawn_time
	await respawn_timer.timeout
	if _hud_respawn_timer == respawn_timer:
		_hud_respawn_timer = null
	if not is_inside_tree() or _retry_respawn_held or death_ticket != _death_ticket:
		return
	respawn()


func hold_respawn_for_stage_retry() -> void:
	_hud_respawn_timer = null
	_retry_respawn_held = true
	_death_ticket += 1


func respawn_after_stage_retry() -> void:
	_death_ticket += 1
	_retry_respawn_held = false
	respawn()


func respawn() -> void:
	_hud_respawn_timer = null
	if _retry_respawn_held:
		return
	health = max_health
	_update_healthbar()
	dead = false
	Sfx.play(Sfx.HEAL, 0.85)
	hurt = false
	hurt_id += 1
	_clear_combat_state()
	_end_buff()
	buff_cd_left = 0.0

	if flash_tween:
		flash_tween.kill()
	animated_sprite.modulate = base_modulate

	collision_shape.set_deferred("disabled", false)
	animated_sprite.play("idle")

	print("KNIGHT RESPAWNED | PLAYER ID: ", player_id, " | HP: ", health)


func get_respawn_hud_status() -> Dictionary:
	var counting: bool = dead and not _retry_respawn_held and _hud_respawn_timer != null and _hud_respawn_timer.time_left > 0.0
	return {"dead": dead, "counting": counting, "remaining": _hud_respawn_timer.time_left if counting else 0.0, "duration": _hud_respawn_duration if counting else 0.0}


# =========================================================
# GLOW (used when the Knight scene has no Barrier sprite)
# =========================================================

class WarCryAura extends Node2D:
	func _ready() -> void:
		visible = false

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var knight = get_parent()
		var radius: float = knight.aura_radius if knight != null and "aura_radius" in knight else 34.0
		var t: float = Time.get_ticks_msec() / 1000.0
		var pulse: float = 0.5 + 0.5 * sin(t * 6.0)

		draw_circle(Vector2.ZERO, radius, Color(1.0, 1.0, 1.0, 0.10 + 0.08 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.8), 2.0)
		draw_arc(Vector2.ZERO, radius * (0.7 + 0.15 * pulse), 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.45), 1.5)

		for i in 6:
			var angle: float = t * 2.0 + TAU * float(i) / 6.0
			draw_line(Vector2.from_angle(angle) * radius * 0.8, Vector2.from_angle(angle) * radius * 1.15, Color(1.0, 1.0, 1.0, 0.7), 2.0)
