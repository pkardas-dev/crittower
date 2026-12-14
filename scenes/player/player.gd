class_name Player
extends CharacterBody2D
## Knight. Movement, jump (coyote, buffer, variable height, optional double
## jump), auto-attack while standing still, card mechanics and the
## Whirlwind ultimate.

signal hp_changed(hp: float, max_hp: float)

@export var class_data: ClassData

var stats: StatBlock
var hp: float = 0.0
var controls: TouchControls
var spawn_position: Vector2
var visual: KnightVisual
## Set by the run scene; null in the test room.
var run: RunState
var pool: UpgradePool
var ult_charge: float = 0.0

var _facing: float = 1.0
var _coyote: float = 0.0
var _buffer: float = 0.0
var _buffer_strength: float = 1.0
var _air_jumps_left: int = 0
var _still_time: float = 0.0
var _attack_cd: float = 0.0
var _hitstop: float = 0.0
var _iframes: float = 0.0
var _was_on_floor: bool = true
var _rising_from_jump: bool = false
var _applied_damage_mult: float = 1.0
var _echo_timer: float = -1.0
var _soul_stacks: int = 0
var _shield_ready: bool = false
var _shield_timer: float = 0.0
var _shield_ring: Line2D
var _whirl_time: float = 0.0
var _whirl_tick: float = 0.0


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
	_shield_ring = Line2D.new()
	var pts: PackedVector2Array = UnitVisual.circle_points(Vector2.ZERO, 78.0, 28)
	pts.append(pts[0])
	_shield_ring.points = pts
	_shield_ring.width = 6.0
	_shield_ring.default_color = Color(1.0, 0.95, 0.55, 0.8)
	_shield_ring.visible = false
	add_child(_shield_ring)


func bind_controls(c: TouchControls) -> void:
	controls = c
	controls.jump_requested.connect(_on_jump_requested)
	controls.jump_released.connect(_on_jump_released)


## Rebuild stats from the run's cards. Extra max HP from cards is granted as HP.
func apply_run(run_state: RunState, upgrade_pool: UpgradePool) -> void:
	run = run_state
	pool = upgrade_pool
	var old_max: float = stats.get_value(Stats.MAX_HP)
	stats = run.build_stats(class_data, pool)
	_applied_damage_mult = 1.0
	var new_max: float = stats.get_value(Stats.MAX_HP)
	if hp <= 0.0:
		hp = new_max
	else:
		hp = clampf(hp + maxf(new_max - old_max, 0.0), 1.0, new_max)
	GameState.gold_multiplier = 1.0 + stats.get_value(Stats.GOLD_GAIN)
	_shield_ready = _special(&"divine_shield") > 0.0
	_shield_timer = 0.0
	hp_changed.emit(hp, new_max)


func start_floor(at: Vector2) -> void:
	global_position = at
	spawn_position = at
	velocity = Vector2.ZERO
	_soul_stacks = 0
	_whirl_time = 0.0
	visual.set_whirl(false)


func _special(id: StringName) -> float:
	if run == null or pool == null:
		return 0.0
	return run.special(pool, id)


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
	_update_shield(delta)
	if _hitstop > 0.0:
		_hitstop -= delta
		return
	var cfg: ControlsConfig = GameState.controls
	var axis: float = controls.get_axis() if controls else 0.0
	var on_floor: bool = is_on_floor()

	var target_speed: float = axis * stats.get_value(Stats.MOVE_SPEED)
	var accel: float = class_data.ground_accel if on_floor else class_data.air_accel
	if axis == 0.0 and on_floor:
		accel = class_data.ground_decel
	velocity.x = move_toward(velocity.x, target_speed, accel * delta)
	if axis != 0.0:
		_facing = signf(axis)

	velocity.y = minf(velocity.y + class_data.gravity * delta, class_data.max_fall_speed)
	if on_floor:
		_coyote = cfg.coyote_time
		_air_jumps_left = int(_special(&"double_jump"))
	else:
		_coyote -= delta
	if _buffer > 0.0:
		_buffer -= delta
		if _coyote > 0.0:
			_jump(_buffer_strength)
		elif _air_jumps_left > 0:
			_air_jumps_left -= 1
			_jump(maxf(_buffer_strength, 0.85))

	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		visual.squash(GameState.feel.squash_amount, GameState.feel.squash_time)
	_was_on_floor = is_on_floor()

	if _whirl_time > 0.0:
		_update_whirlwind(delta)
	else:
		if axis == 0.0 and absf(velocity.x) < 1.0:
			_still_time += delta
		else:
			_still_time = 0.0
		_attack_cd -= delta
		if _still_time >= cfg.still_time_for_attack and _attack_cd <= 0.0:
			_try_attack()
		if _echo_timer >= 0.0:
			_echo_timer -= delta
			if _echo_timer < 0.0:
				_swing(_nearest_enemy(class_data.attack_range * stats.get_value(Stats.AREA)))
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
	_attack_cd = 1.0 / maxf(stats.get_value(Stats.ATTACK_SPEED), 0.01)
	_swing(target)
	var echo_chance: float = _special(&"echo") / 100.0
	if echo_chance > 0.0 and GameState.run_rng.randf() < echo_chance:
		_echo_timer = minf(0.12, _attack_cd * 0.5)


func _swing(target: Enemy) -> void:
	if target == null:
		return
	var dx: float = target.global_position.x - global_position.x
	if absf(dx) > 1.0:
		_facing = signf(dx)
	var reach: float = class_data.attack_range * stats.get_value(Stats.AREA)
	visual.set_facing(_facing)
	visual.play_attack(reach)
	AudioManager.play(&"swing")
	var stop_ms: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive() or not _in_swing(e, reach):
			continue
		stop_ms = maxf(stop_ms, _hit_enemy(e, 1.0))
	_hitstop = stop_ms / 1000.0


## Resolves one hit; returns the hitstop (ms) it asks for.
func _hit_enemy(e: Enemy, weapon_mult: float) -> float:
	_sync_debug_overrides()
	var soul_mult: float = 1.0 + float(_soul_stacks) * _special(&"soul_harvest") / 100.0
	var weak: bool = e.is_weak_point_from(global_position + Vector2(0, class_data.body_size.y * 0.5))
	var result: DamageResult = DamageCalculator.compute(stats, e.data.armor, GameState.crit, GameState.run_rng, weak, weapon_mult * soul_mult)
	e.take_hit(result, global_position.x, stats.get_value(Stats.KNOCKBACK))
	_on_hit_dealt(result)
	var ms: float = GameState.feel.hitstop_ms_by_tier[result.tier]
	if result.is_kill:
		ms = maxf(ms, GameState.feel.hitstop_kill_ms)
	return ms


func _on_hit_dealt(result: DamageResult) -> void:
	if run:
		run.record_hit(result)
	var heal: float = result.amount * stats.get_value(Stats.LIFESTEAL)
	if result.tier > 0:
		heal += _special(&"crit_heal")
	if heal > 0.0:
		heal_hp(heal)
	if result.is_kill:
		_soul_stacks += 1
	if _whirl_time <= 0.0:
		var cfg: GameConfig = GameState.config
		add_ult_charge(cfg.ult_charge_per_hit + cfg.ult_charge_tier_bonus * result.tier)


func add_ult_charge(amount: float) -> void:
	ult_charge = clampf(ult_charge + amount, 0.0, 1.0)
	EventBus.ultimate_changed.emit(ult_charge)


func heal_hp(amount: float) -> void:
	var max_hp: float = stats.get_value(Stats.MAX_HP)
	if hp >= max_hp:
		return
	hp = minf(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


## Ultimate: Knight's Whirlwind — spin for a few seconds hitting everything around.
func activate_ultimate() -> bool:
	if ult_charge < 1.0 or _whirl_time > 0.0 or hp <= 0.0:
		return false
	ult_charge = 0.0
	EventBus.ultimate_changed.emit(0.0)
	_whirl_time = GameState.config.whirlwind_duration
	_whirl_tick = 0.0
	visual.set_whirl(true)
	AudioManager.play(&"ultra", 0.7)
	return true


func _update_whirlwind(delta: float) -> void:
	var cfg: GameConfig = GameState.config
	_whirl_time -= delta
	_whirl_tick -= delta
	if _whirl_tick <= 0.0:
		_whirl_tick = cfg.whirlwind_tick
		var radius: float = cfg.whirlwind_radius * stats.get_value(Stats.AREA)
		AudioManager.play(&"swing", 1.3, -6.0)
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var e: Enemy = node as Enemy
			if e and e.is_alive() and e.global_position.distance_to(global_position) <= radius + e.data.body_size.x * 0.5:
				_hit_enemy(e, cfg.whirlwind_damage_mult)
	if _whirl_time <= 0.0:
		visual.set_whirl(false)


func _update_shield(delta: float) -> void:
	var cooldown: float = _special(&"divine_shield")
	if cooldown <= 0.0:
		_shield_ring.visible = false
		return
	if not _shield_ready:
		_shield_timer -= delta
		if _shield_timer <= 0.0:
			_shield_ready = true
	_shield_ring.visible = _shield_ready
	if _shield_ready:
		_shield_ring.rotation += delta * 2.0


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
	_on_hit_dealt(result)


func _sync_debug_overrides() -> void:
	if GameState.debug_crit_chance >= 0.0:
		stats.set_base(Stats.CRIT_CHANCE, GameState.debug_crit_chance)
	else:
		stats.set_base(Stats.CRIT_CHANCE, class_data.crit_chance)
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
	if _shield_ready:
		_shield_ready = false
		_shield_timer = _special(&"divine_shield")
		_iframes = GameState.config.player_iframes
		AudioManager.play(&"crit", 0.6)
		visual.flash(0.15)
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
		if run == null:
			respawn()


func respawn() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	hp = stats.get_value(Stats.MAX_HP)
	_iframes = GameState.config.player_iframes
	hp_changed.emit(hp, stats.get_value(Stats.MAX_HP))


func is_alive() -> bool:
	return hp > 0.0
