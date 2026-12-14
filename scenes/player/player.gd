class_name Player
extends CharacterBody2D
## Knight (Stage 1). Movement, jump (coyote, buffer, variable height) and
## auto-attack while standing still ("stand = attack, move = dodge").

signal hp_changed(hp: float, max_hp: float)

@export var class_data: ClassData

var stats: StatBlock
var hp: float = 0.0
var controls: TouchControls
var spawn_position: Vector2
var visual: KnightVisual

var _facing: float = 1.0
var _coyote: float = 0.0
var _buffer: float = 0.0
var _buffer_strength: float = 1.0
var _still_time: float = 0.0
var _attack_cd: float = 0.0
var _hitstop: float = 0.0
var _iframes: float = 0.0
var _was_on_floor: bool = true
var _rising_from_jump: bool = false
var _applied_damage_mult: float = 1.0


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 12.0
	stats = class_data.build_stats()
	hp = stats.get_value(Stats.MAX_HP)
	spawn_position = global_position
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = class_data.body_size
	shape.shape = rect
	add_child(shape)
	visual = class_data.visual_scene.instantiate() as KnightVisual
	visual.name = "Visual"
	add_child(visual)


func bind_controls(c: TouchControls) -> void:
	controls = c
	controls.jump_requested.connect(_on_jump_requested)
	controls.jump_released.connect(_on_jump_released)


func _on_jump_requested(strength: float) -> void:
	_buffer = GameState.controls.jump_buffer_time
	_buffer_strength = strength


func _on_jump_released() -> void:
	if _rising_from_jump and velocity.y < 0.0:
		velocity.y *= GameState.controls.jump_cut_multiplier
	_rising_from_jump = false


func _physics_process(delta: float) -> void:
	if _iframes > 0.0:
		_iframes = maxf(_iframes - delta, 0.0)
		visual.modulate.a = 0.35 if int(_iframes * 20.0) % 2 == 0 and _iframes > 0.0 else 1.0
	if _hitstop > 0.0:
		_hitstop -= delta
		return
	var cfg: ControlsConfig = GameState.controls
	var axis: float = controls.get_axis() if controls else 0.0
	var on_floor: bool = is_on_floor()

	# Horizontal
	var target_speed: float = axis * stats.get_value(Stats.MOVE_SPEED)
	var accel: float = class_data.ground_accel if on_floor else class_data.air_accel
	if axis == 0.0 and on_floor:
		accel = class_data.ground_decel
	velocity.x = move_toward(velocity.x, target_speed, accel * delta)
	if axis != 0.0:
		_facing = signf(axis)

	# Vertical
	velocity.y = minf(velocity.y + class_data.gravity * delta, class_data.max_fall_speed)
	_coyote = cfg.coyote_time if on_floor else _coyote - delta
	if _buffer > 0.0:
		_buffer -= delta
		if _coyote > 0.0:
			_jump(_buffer_strength)

	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		visual.squash(GameState.feel.squash_amount, GameState.feel.squash_time)
	_was_on_floor = is_on_floor()

	# Auto-attack when standing still
	if axis == 0.0 and absf(velocity.x) < 1.0:
		_still_time += delta
	else:
		_still_time = 0.0
	_attack_cd -= delta
	if _still_time >= cfg.still_time_for_attack and _attack_cd <= 0.0:
		_try_attack()
	visual.set_facing(_facing)


func _jump(strength: float) -> void:
	velocity.y = -stats.get_value(Stats.JUMP_POWER) * strength
	_coyote = 0.0
	_buffer = 0.0
	_rising_from_jump = true
	visual.squash(-GameState.feel.squash_amount, GameState.feel.squash_time)
	AudioManager.play(&"jump")


func _try_attack() -> void:
	var target: Enemy = _nearest_enemy(class_data.attack_range * stats.get_value(Stats.AREA))
	if target == null:
		return
	var dx: float = target.global_position.x - global_position.x
	if absf(dx) > 1.0:
		_facing = signf(dx)
	_attack_cd = 1.0 / maxf(stats.get_value(Stats.ATTACK_SPEED), 0.01)
	_sync_debug_overrides()
	var reach: float = class_data.attack_range * stats.get_value(Stats.AREA)
	visual.set_facing(_facing)
	visual.play_attack(reach)
	AudioManager.play(&"swing")
	var stop_ms: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive() or not _in_swing(e, reach):
			continue
		var result: DamageResult = DamageCalculator.compute(stats, e.data.armor, GameState.crit, GameState.run_rng)
		e.take_hit(result, global_position.x, stats.get_value(Stats.KNOCKBACK))
		stop_ms = maxf(stop_ms, GameState.feel.hitstop_ms_by_tier[result.tier])
		if result.is_kill:
			stop_ms = maxf(stop_ms, GameState.feel.hitstop_kill_ms)
	_hitstop = stop_ms / 1000.0


## Debug helper: lands one hit of a forced tier on the nearest enemy (tier showcase).
func debug_forced_hit(tier: int) -> void:
	var target: Enemy = _nearest_enemy(100000.0)
	if target == null:
		return
	_sync_debug_overrides()
	var result := DamageResult.new()
	result.tier = tier
	result.amount = stats.get_value(Stats.DAMAGE) * DamageCalculator.tier_multiplier(tier, stats.get_value(Stats.CRIT_DAMAGE), GameState.crit.tier_step_multiplier)
	target.take_hit(result, global_position.x, stats.get_value(Stats.KNOCKBACK))


func _sync_debug_overrides() -> void:
	var crit_chance: float = class_data.crit_chance
	if GameState.debug_crit_chance >= 0.0:
		crit_chance = GameState.debug_crit_chance
	stats.set_base(Stats.CRIT_CHANCE, crit_chance)
	if not is_equal_approx(_applied_damage_mult, GameState.debug_damage_mult):
		stats.add_multiplier(Stats.DAMAGE, GameState.debug_damage_mult / _applied_damage_mult)
		_applied_damage_mult = GameState.debug_damage_mult


func _in_swing(e: Enemy, reach: float) -> bool:
	var d: Vector2 = e.global_position - global_position
	var forward: float = d.x * _facing
	var half_w: float = e.data.body_size.x * 0.5
	return forward >= -class_data.attack_back_reach - half_w and forward <= reach + half_w \
		and absf(d.y) <= class_data.attack_half_height + e.data.body_size.y * 0.5


func _nearest_enemy(max_range: float) -> Enemy:
	var best: Enemy = null
	var best_d: float = max_range * max_range
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive():
			continue
		var d: float = global_position.distance_squared_to(e.global_position)
		if d <= best_d:
			best_d = d
			best = e
	return best


func take_damage(amount: float, from_pos: Vector2) -> void:
	if _iframes > 0.0 or hp <= 0.0 or GameState.debug_god_mode:
		return
	var reduced: float = amount * (1.0 - DamageCalculator.armor_reduction(stats.get_value(Stats.ARMOR), GameState.crit.armor_constant))
	hp = maxf(hp - reduced, 0.0)
	_iframes = GameState.config.player_iframes
	var dir: float = signf(global_position.x - from_pos.x)
	if dir == 0.0:
		dir = -_facing
	velocity = Vector2(dir * GameState.config.player_hit_knockback.x, GameState.config.player_hit_knockback.y)
	visual.flash(GameState.feel.flash_time * 2.0)
	hp_changed.emit(hp, stats.get_value(Stats.MAX_HP))
	EventBus.player_damaged.emit(reduced, global_position + Vector2(0, -class_data.body_size.y * 0.5))
	if hp <= 0.0:
		EventBus.player_died.emit()
		respawn()


func respawn() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	hp = stats.get_value(Stats.MAX_HP)
	_iframes = GameState.config.player_iframes
	hp_changed.emit(hp, stats.get_value(Stats.MAX_HP))


func is_alive() -> bool:
	return hp > 0.0
