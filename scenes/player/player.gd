class_name Player
extends CharacterBody2D
## The hero (Knight / Ranger / Mage, chosen by `class_data`). Movement, jump
## (coyote, buffer, variable height, double jump, air dash), auto-attack
## while standing still, the hit pipeline with every card trigger, and the
## class ultimate.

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
var shots: PlayerProjectiles
var companions: Companions

var _sp: Dictionary[StringName, float] = {}
var _facing: float = 1.0
var _coyote: float = 0.0
var _buffer: float = 0.0
var _buffer_strength: float = 1.0
var _air_jumps_left: int = 0
var _air_dashes_left: int = 0
var _dash_time: float = 0.0
var _still_time: float = 0.0
var _attack_cd: float = 0.0
var _hitstop: float = 0.0
var _iframes: float = 0.0
var _was_on_floor: bool = true
var _fall_from_y: float = 0.0
var _rising_from_jump: bool = false
var _applied_damage_mult: float = 1.0
var _echo_timer: float = -1.0
var _soul_stacks: int = 0
var _momentum: float = 0.0
var _shield_ready: bool = false
var _shield_timer: float = 0.0
var _shield_ring: Line2D
var _ult_time: float = 0.0
var _ult_tick: float = 0.0
var _meteor_at: Vector2
var _meteor_ring: Line2D
var _proc_depth: int = 0


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 12.0
	stats = class_data.build_stats()
	GameState.apply_meta_bonuses(stats, class_data.id)
	_merge_meta_specials()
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
	_shield_ring = _make_ring(78.0, Color(1.0, 0.95, 0.55, 0.8))
	add_child(_shield_ring)
	_meteor_ring = _make_ring(1.0, Color(1.0, 0.4, 0.1, 0.9))
	_meteor_ring.top_level = true
	_meteor_ring.width = 0.02
	add_child(_meteor_ring)
	shots = PlayerProjectiles.new()
	shots.player = self
	add_child(shots)
	companions = Companions.new()
	companions.player = self
	add_child(companions)
	EventBus.enemy_killed.connect(_on_enemy_killed)


func _make_ring(radius: float, color: Color) -> Line2D:
	var ring := Line2D.new()
	var pts: PackedVector2Array = UnitVisual.circle_points(Vector2.ZERO, radius, 32)
	pts.append(pts[0])
	ring.points = pts
	ring.width = 6.0
	ring.default_color = color
	ring.visible = false
	return ring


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
	GameState.apply_meta_bonuses(stats, class_data.id)
	_applied_damage_mult = 1.0
	_sp.clear()
	for card_id: StringName in run.card_order:
		var card: UpgradeData = pool.find(card_id)
		if card and card.special != &"":
			_sp[card.special] = card.special_value(run.level_of(card_id))
	_merge_meta_specials()
	var new_max: float = stats.get_value(Stats.MAX_HP)
	if hp <= 0.0:
		hp = new_max
	else:
		hp = clampf(hp + maxf(new_max - old_max, 0.0), 1.0, new_max)
	GameState.gold_multiplier = 1.0 + stats.get_value(Stats.GOLD_GAIN)
	_shield_ready = sp(&"divine_shield") > 0.0
	_shield_timer = 0.0
	companions.refresh()
	hp_changed.emit(hp, new_max)


func start_floor(at: Vector2) -> void:
	global_position = at
	spawn_position = at
	velocity = Vector2.ZERO
	_soul_stacks = 0
	_momentum = 0.0
	_end_ultimate()
	shots.clear_all()
	companions.refresh()


## Equipment can add card effects (e.g. "ataki podpalają"): summed with cards.
func _merge_meta_specials() -> void:
	var extra: Dictionary = GameState.meta_specials()
	for key: Variant in extra:
		var id := StringName(str(key))
		_sp[id] = _sp.get(id, 0.0) + float(extra[key])


## Value of a card's special mechanic (0 = card not owned).
func sp(id: StringName) -> float:
	return _sp.get(id, 0.0)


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
	if hp <= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
		velocity.y = minf(velocity.y + class_data.gravity * delta, class_data.max_fall_speed)
		move_and_slide()
		return
	var cfg: ControlsConfig = GameState.controls
	var axis: float = controls.get_axis() if controls else 0.0
	var on_floor: bool = is_on_floor()

	if _dash_time > 0.0:
		_dash_time -= delta
		velocity.y = 0.0
	else:
		var target_speed: float = axis * stats.get_value(Stats.MOVE_SPEED)
		var accel: float = class_data.ground_accel if on_floor else class_data.air_accel
		if axis == 0.0 and on_floor:
			accel = class_data.ground_decel
		velocity.x = move_toward(velocity.x, target_speed, accel * delta)
		velocity.y = minf(velocity.y + class_data.gravity * delta, class_data.max_fall_speed)
	if axis != 0.0:
		_facing = signf(axis)

	if on_floor:
		_coyote = cfg.coyote_time
		_air_jumps_left = int(sp(&"double_jump"))
		_air_dashes_left = 1 if sp(&"air_dash") > 0.0 else 0
	else:
		_coyote -= delta
	if _buffer > 0.0:
		_buffer -= delta
		if _coyote > 0.0:
			_jump(_buffer_strength)
		elif _air_jumps_left > 0:
			_air_jumps_left -= 1
			_jump(maxf(_buffer_strength, 0.85))
		elif _air_dashes_left > 0:
			_air_dashes_left -= 1
			_air_dash()

	if not _was_on_floor and velocity.y < 0.0:
		_fall_from_y = global_position.y
	var fall_speed: float = velocity.y
	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		visual.squash(GameState.feel.squash_amount, GameState.feel.squash_time)
		if sp(&"ground_slam") > 0.0 and fall_speed >= GameState.config.ground_slam_min_fall:
			_ground_slam()
	if _was_on_floor and not is_on_floor() and velocity.y >= 0.0:
		_fall_from_y = global_position.y
	_was_on_floor = is_on_floor()

	if absf(velocity.x) > 50.0 and sp(&"momentum") > 0.0:
		_momentum = minf(_momentum + delta / GameState.config.momentum_fill_time, 1.0)

	if _ult_time > 0.0:
		_update_ultimate(delta)
	if _ult_time <= 0.0 or class_data.ultimate != ClassData.Ultimate.WHIRLWIND:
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
				_attack(_nearest_enemy(_attack_range()))
	visual.set_facing(_facing)


func _jump(strength: float) -> void:
	velocity.y = -stats.get_value(Stats.JUMP_POWER) * strength
	_coyote = 0.0
	_buffer = 0.0
	_rising_from_jump = true
	visual.squash(-GameState.feel.squash_amount, GameState.feel.squash_time)
	AudioManager.play(&"jump")


func _air_dash() -> void:
	var cfg: GameConfig = GameState.config
	_buffer = 0.0
	velocity = Vector2(_facing * cfg.air_dash_speed, 0.0)
	_dash_time = cfg.air_dash_time
	_iframes = maxf(_iframes, cfg.air_dash_time)
	visual.squash(-GameState.feel.squash_amount, GameState.feel.squash_time)
	AudioManager.play(&"swing", 0.7)


func _ground_slam() -> void:
	var cfg: GameConfig = GameState.config
	var radius: float = cfg.ground_slam_radius * stats.get_value(Stats.AREA)
	EventBus.explosion.emit(global_position + Vector2(0, class_data.body_size.y * 0.5), 0.0)
	EventBus.world_text.emit(global_position + Vector2(0, -80), "SLAM!", Color(1, 0.8, 0.4))
	AudioManager.play(&"boom", 1.3, -4.0)
	for e: Enemy in _enemies_within(global_position, radius):
		deal_hit(e, sp(&"ground_slam") / 100.0, Element.NONE, false)


func _attack_range() -> float:
	if class_data.attack_kind == ClassData.AttackKind.MELEE:
		return class_data.attack_range * stats.get_value(Stats.AREA)
	return class_data.attack_range


func _try_attack() -> void:
	var target: Enemy = _nearest_enemy(_attack_range())
	if target == null:
		return
	_attack_cd = 1.0 / maxf(stats.get_value(Stats.ATTACK_SPEED), 0.01)
	_attack(target)
	var echo_chance: float = sp(&"echo") / 100.0
	if echo_chance > 0.0 and GameState.run_rng.randf() < echo_chance:
		_echo_timer = minf(0.12, _attack_cd * 0.5)


## One basic attack (melee swing or projectile volley) at `target`.
func _attack(target: Enemy) -> void:
	if target == null:
		return
	_pay_blood_pact()
	var dx: float = target.global_position.x - global_position.x
	if absf(dx) > 1.0:
		_facing = signf(dx)
	visual.set_facing(_facing)
	match class_data.attack_kind:
		ClassData.AttackKind.MELEE:
			_swing()
		_:
			_volley(target)
	_momentum = 0.0


func _swing() -> void:
	var reach: float = class_data.attack_range * stats.get_value(Stats.AREA)
	visual.play_attack(reach)
	AudioManager.play(&"swing")
	var stop_ms: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive() or not _in_swing(e, reach):
			continue
		var result: DamageResult = deal_hit(e, 1.0, Element.NONE, true)
		var ms: float = GameState.feel.hitstop_ms_by_tier[result.tier]
		if result.is_kill:
			ms = maxf(ms, GameState.feel.hitstop_kill_ms)
		stop_ms = maxf(stop_ms, ms)
	_hitstop = stop_ms / 1000.0


func _volley(target: Enemy) -> void:
	visual.play_attack(0.0)
	var count: int = 1 + int(stats.get_value(Stats.PROJECTILE_COUNT))
	var origin: Vector2 = global_position + Vector2(_facing * 34.0, -14.0)
	var base: float = (target.global_position + Vector2(0, -10) - origin).angle()
	var kind: int = PlayerProjectiles.Kind.ARROW if class_data.attack_kind == ClassData.AttackKind.ARROW else PlayerProjectiles.Kind.ORB
	var element: int = Element.NONE
	if class_data.passive_element_chance > 0.0 and GameState.run_rng.randf() < class_data.passive_element_chance:
		element = Element.MAGE_ELEMENTS[GameState.run_rng.randi_range(0, Element.MAGE_ELEMENTS.size() - 1)]
	elif sp(&"phoenix_volley") > 0.0:
		element = Element.FIRE
	for i: int in range(count):
		var a: float = base + (float(i) - float(count - 1) * 0.5) * deg_to_rad(9.0)
		shots.fire(kind, origin, Vector2(cos(a), sin(a)) * class_data.projectile_speed, 1.0, element,
			int(stats.get_value(Stats.PIERCE)), int(sp(&"ricochet")), int(sp(&"splitter")),
			class_data.projectile_aoe * stats.get_value(Stats.AREA), class_data.projectile_radius)
	AudioManager.play(&"shoot" if kind == PlayerProjectiles.Kind.ARROW else &"shoot_orb")


func _pay_blood_pact() -> void:
	if sp(&"bloodlust") > 0.0:
		heal_hp(stats.get_value(Stats.MAX_HP) * sp(&"bloodlust") / 100.0)
	elif sp(&"blood_pact") > 0.0 and hp > 1.0:
		hp = maxf(hp - stats.get_value(Stats.MAX_HP) * sp(&"blood_pact") / 100.0, 1.0)
		hp_changed.emit(hp, stats.get_value(Stats.MAX_HP))


# --- Hit pipeline -----------------------------------------------------------

## Resolves one hit on `e` and every card effect it triggers. Triggered hits
## (explosions, chains, companions) pass can_proc = false so they never loop.
func deal_hit(e: Enemy, weapon_mult: float, element: int = Element.NONE, can_proc: bool = true,
		from: Vector2 = Vector2.INF) -> DamageResult:
	if e == null or not e.is_alive():
		return null
	_sync_debug_overrides()
	var src: Vector2 = global_position if from == Vector2.INF else from
	var mult: float = weapon_mult * (1.0 + float(_soul_stacks) * sp(&"soul_harvest") / 100.0)
	if can_proc and sp(&"momentum") > 0.0:
		mult *= 1.0 + sp(&"momentum") / 100.0 * _momentum
	var weak: bool = e.is_weak_point_from(global_position + Vector2(0, class_data.body_size.y * 0.5))
	var min_tier: int = 2 if sp(&"shatter") > 0.0 and e.status.is_frozen() else 0
	var result: DamageResult = DamageCalculator.compute(stats, e.data.armor, GameState.crit, GameState.run_rng,
		weak, mult, 1.0, e.status.damage_taken_mult() * GameState.bestiary_mult(e.data.id), min_tier)
	result.element = element
	result.is_dot = not can_proc and weapon_mult < 1.0 and result.tier == 0
	var hit_damage: float = result.amount
	e.take_hit(result, src.x, stats.get_value(Stats.KNOCKBACK) if can_proc else 0.3)
	_apply_elements(e, element, hit_damage, can_proc)
	_on_hit_dealt(result)
	if can_proc and _proc_depth == 0:
		_proc_depth += 1
		_on_hit_procs(e, result)
		_proc_depth -= 1
	return result


func _apply_elements(e: Enemy, element: int, hit_damage: float, can_proc: bool) -> void:
	var rng: RandomNumberGenerator = GameState.run_rng
	if element != Element.NONE:
		e.apply_status(element, class_data.dose(element), hit_damage)
		if element == Element.SHOCK and can_proc:
			_shock_chain(e, hit_damage)
	if not can_proc:
		return
	if sp(&"fire") > 0.0 and rng.randf() < sp(&"fire") / 100.0:
		e.apply_status(Element.FIRE, 1, hit_damage)
	if sp(&"frost") > 0.0:
		e.apply_status(Element.FROST, int(sp(&"frost")), hit_damage)
	if sp(&"storm") > 0.0 and rng.randf() < sp(&"storm") / 100.0:
		e.apply_status(Element.SHOCK, 1, hit_damage)
		_shock_chain(e, hit_damage)
	if sp(&"venom") > 0.0:
		e.apply_status(Element.POISON, int(sp(&"venom")), hit_damage)
	if sp(&"serrated") > 0.0 and rng.randf() < sp(&"serrated") / 100.0:
		e.apply_status(Element.BLEED, 1, hit_damage)
	if sp(&"hex") > 0.0 and rng.randf() < sp(&"hex") / 100.0:
		e.apply_status(Element.CURSE, 1, hit_damage)


## Shock jumps to nearby enemies for part of the damage.
func _shock_chain(from_enemy: Enemy, hit_damage: float) -> void:
	var cfg: StatusConfig = GameState.status
	var origin: Vector2 = from_enemy.global_position
	var jumps: int = 0
	for e: Enemy in _enemies_within(origin, cfg.shock_range):
		if e == from_enemy or jumps >= cfg.shock_jumps:
			continue
		jumps += 1
		EventBus.lightning.emit(origin, e.global_position)
		e.take_dot(hit_damage * cfg.shock_damage_ratio, Element.SHOCK)
		e.apply_status(Element.SHOCK, 1, hit_damage)


func _on_hit_procs(e: Enemy, result: DamageResult) -> void:
	var cfg: GameConfig = GameState.config
	var rng: RandomNumberGenerator = GameState.run_rng
	if result.tier <= 0:
		return
	var pos: Vector2 = e.global_position
	if sp(&"crit_explosion") > 0.0:
		var radius: float = cfg.crit_explosion_radius * stats.get_value(Stats.AREA)
		EventBus.explosion.emit(pos, radius * 0.5)
		for other: Enemy in _enemies_within(pos, radius):
			if other != e:
				deal_hit(other, sp(&"crit_explosion") / 100.0, Element.FIRE if sp(&"fire") > 0.0 else Element.NONE, false, pos)
	if sp(&"crit_chain") > 0.0:
		var last: Vector2 = pos
		var hit_ids: Array[int] = [e.get_instance_id()]
		for j: int in range(cfg.chain_lightning_jumps):
			var next: Enemy = null
			var best: float = cfg.chain_lightning_range * cfg.chain_lightning_range
			for other: Enemy in _enemies_within(last, cfg.chain_lightning_range):
				var d: float = last.distance_squared_to(other.global_position)
				if not hit_ids.has(other.get_instance_id()) and d < best:
					best = d
					next = other
			if next == null:
				break
			hit_ids.append(next.get_instance_id())
			EventBus.lightning.emit(last, next.global_position)
			deal_hit(next, sp(&"crit_chain") / 100.0, Element.SHOCK, false, last)
			last = next.global_position
	if sp(&"thunder_judgement") > 0.0 and e.is_alive():
		EventBus.lightning.emit(pos + Vector2(GameState.fx_rng.randf_range(-60, 60), -900), pos)
		deal_hit(e, cfg.thunder_mult * sp(&"thunder_judgement") / 100.0, Element.SHOCK, false, pos)
	if sp(&"crit_gold") > 0.0 and rng.randf() < sp(&"crit_gold") / 100.0:
		EventBus.coins_dropped.emit(pos, 1)
	if sp(&"crit_heal") > 0.0:
		heal_hp(sp(&"crit_heal"))


func _on_hit_dealt(result: DamageResult) -> void:
	if run:
		run.record_hit(result)
	var lifesteal: float = stats.get_value(Stats.LIFESTEAL) * (2.0 if sp(&"bloodlust") > 0.0 else 1.0)
	if lifesteal > 0.0:
		heal_hp(result.amount * lifesteal)
	if _ult_time <= 0.0:
		var cfg: GameConfig = GameState.config
		add_ult_charge(cfg.ult_charge_per_hit + cfg.ult_charge_tier_bonus * result.tier)


func _on_enemy_killed(enemy: Node2D, pos: Vector2, _overkill: bool, _coins: int) -> void:
	if not is_inside_tree() or hp <= 0.0:
		return
	var cfg: GameConfig = GameState.config
	_soul_stacks += 1
	if sp(&"bloodthirst") > 0.0:
		heal_hp(sp(&"bloodthirst"))
	var e: Enemy = enemy as Enemy
	if sp(&"corpse_explosion") > 0.0 and e:
		var radius: float = cfg.corpse_explosion_radius * stats.get_value(Stats.AREA)
		EventBus.explosion.emit(pos, radius * 0.5)
		var dmg: float = e.max_hp * sp(&"corpse_explosion") / 100.0
		for other: Enemy in _enemies_within(pos, radius):
			other.take_dot(dmg, Element.FIRE)
			if sp(&"plague") > 0.0:
				other.apply_status(Element.POISON, cfg.plague_poison_stacks, dmg)
	if sp(&"phoenix_volley") > 0.0:
		var a: float = -PI * 0.5 + GameState.fx_rng.randf_range(-0.6, 0.6)
		shots.fire(PlayerProjectiles.Kind.PHOENIX, pos, Vector2(cos(a), sin(a)) * 900.0, cfg.phoenix_mult, Element.FIRE, 1, 0, 0, 0.0, 30.0)


func add_ult_charge(amount: float) -> void:
	ult_charge = clampf(ult_charge + amount, 0.0, 1.0)
	EventBus.ultimate_changed.emit(ult_charge)


func heal_hp(amount: float) -> void:
	var max_hp: float = stats.get_value(Stats.MAX_HP)
	if hp >= max_hp or hp <= 0.0:
		return
	hp = minf(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


# --- Ultimates --------------------------------------------------------------

func activate_ultimate() -> bool:
	if ult_charge < 1.0 or _ult_time > 0.0 or hp <= 0.0:
		return false
	var cfg: GameConfig = GameState.config
	ult_charge = 0.0
	EventBus.ultimate_changed.emit(0.0)
	_ult_tick = 0.0
	match class_data.ultimate:
		ClassData.Ultimate.WHIRLWIND:
			_ult_time = cfg.whirlwind_duration
			visual.set_whirl(true, cfg.whirlwind_radius * stats.get_value(Stats.AREA))
			AudioManager.play(&"ultra", 0.7)
		ClassData.Ultimate.ARROW_RAIN:
			_ult_time = cfg.arrow_rain_duration
			EventBus.world_text.emit(global_position + Vector2(0, -140), "ARROW RAIN!", Color(0.6, 1.0, 0.6))
			AudioManager.play(&"ultra", 1.2)
		ClassData.Ultimate.METEOR:
			_ult_time = cfg.meteor_delay
			var target: Enemy = _nearest_enemy(1400.0)
			_meteor_at = target.global_position if target else global_position + Vector2(_facing * 300.0, 0)
			_meteor_ring.global_position = _meteor_at
			_meteor_ring.scale = Vector2.ONE * cfg.meteor_radius * stats.get_value(Stats.AREA)
			_meteor_ring.visible = true
			EventBus.world_text.emit(_meteor_at + Vector2(0, -120), "METEOR!", Color(1.0, 0.5, 0.2))
			AudioManager.play(&"telegraph", 0.5)
	return true


func _update_ultimate(delta: float) -> void:
	var cfg: GameConfig = GameState.config
	_ult_time -= delta
	_ult_tick -= delta
	match class_data.ultimate:
		ClassData.Ultimate.WHIRLWIND:
			if _ult_tick <= 0.0:
				_ult_tick = cfg.whirlwind_tick
				AudioManager.play(&"swing", 1.3, -6.0)
				for e: Enemy in _enemies_within(global_position, cfg.whirlwind_radius * stats.get_value(Stats.AREA)):
					deal_hit(e, cfg.whirlwind_damage_mult, Element.NONE, true)
		ClassData.Ultimate.ARROW_RAIN:
			if _ult_tick <= 0.0:
				_ult_tick = cfg.arrow_rain_tick
				for k: int in range(6):
					var x: float = GameState.fx_rng.randf_range(40.0, 1040.0)
					shots.fire(PlayerProjectiles.Kind.RAIN, Vector2(x, global_position.y - 700.0), Vector2(120.0, 2600.0), 0.0)
				for node: Node in get_tree().get_nodes_in_group(&"enemies"):
					var e: Enemy = node as Enemy
					if e and e.is_alive() and absf(e.global_position.y - global_position.y) <= cfg.arrow_rain_half_height:
						deal_hit(e, cfg.arrow_rain_mult, Element.NONE, true, e.global_position + Vector2(0, -60))
		ClassData.Ultimate.METEOR:
			_meteor_ring.modulate.a = 0.5 + 0.5 * sin(_ult_time * 40.0)
			if _ult_time <= 0.0:
				var radius: float = cfg.meteor_radius * stats.get_value(Stats.AREA)
				EventBus.explosion.emit(_meteor_at, radius)
				for e: Enemy in _enemies_within(_meteor_at, radius):
					deal_hit(e, cfg.meteor_mult, Element.FIRE, true, _meteor_at)
					e.apply_status(Element.FIRE, cfg.meteor_burn_stacks, stats.get_value(Stats.DAMAGE) * cfg.meteor_mult)
	if _ult_time <= 0.0:
		_end_ultimate()


func _end_ultimate() -> void:
	_ult_time = 0.0
	visual.set_whirl(false)
	if _meteor_ring:
		_meteor_ring.visible = false


func is_ultimate_active() -> bool:
	return _ult_time > 0.0


# --- Defence ----------------------------------------------------------------

func _update_shield(delta: float) -> void:
	var cooldown: float = _shield_cooldown()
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


func _shield_cooldown() -> float:
	var cd: float = sp(&"divine_shield")
	if cd > 0.0 and sp(&"aegis") > 0.0:
		cd *= 0.5
	return cd


func take_damage(amount: float, from_pos: Vector2) -> void:
	if _iframes > 0.0 or hp <= 0.0 or GameState.debug_god_mode:
		return
	var cfg: GameConfig = GameState.config
	if sp(&"dodge") > 0.0 and GameState.run_rng.randf() < sp(&"dodge") / 100.0:
		_iframes = cfg.player_iframes * 0.5
		EventBus.world_text.emit(global_position + Vector2(0, -90), "UNIK!", Color(0.8, 0.95, 1.0))
		return
	if _shield_ready:
		_shield_ready = false
		_shield_timer = _shield_cooldown()
		_iframes = cfg.player_iframes
		AudioManager.play(&"crit", 0.6)
		visual.flash(0.15)
		if sp(&"aegis") > 0.0:
			_nova(cfg.aegis_nova_radius, cfg.aegis_nova_mult)
		return
	var reduced: float = amount * (1.0 - DamageCalculator.armor_reduction(stats.get_value(Stats.ARMOR), GameState.crit.armor_constant))
	hp = maxf(hp - reduced, 0.0)
	_iframes = cfg.player_iframes
	var dir: float = signf(global_position.x - from_pos.x)
	if dir == 0.0:
		dir = -_facing
	var knock: Vector2 = cfg.player_hit_knockback * (1.0 - class_data.knockback_resist)
	velocity = Vector2(dir * knock.x, minf(knock.y, cfg.player_hit_knockback.y * 0.4))
	visual.flash(GameState.feel.flash_time * 2.0)
	hp_changed.emit(hp, stats.get_value(Stats.MAX_HP))
	EventBus.player_damaged.emit(reduced, global_position + Vector2(0, -class_data.body_size.y * 0.5))
	if sp(&"thorns") > 0.0:
		var attacker: Enemy = _nearest_enemy_to(from_pos, cfg.thorns_range)
		if attacker:
			deal_hit(attacker, sp(&"thorns") / 100.0, Element.NONE, false, global_position)
	if hp <= 0.0:
		if sp(&"second_wind") > 0.0 and run and not run.second_wind_used:
			run.second_wind_used = true
			hp = stats.get_value(Stats.MAX_HP) * cfg.second_wind_hp
			_iframes = 2.0
			hp_changed.emit(hp, stats.get_value(Stats.MAX_HP))
			EventBus.world_text.emit(global_position + Vector2(0, -120), "DRUGI ODDECH!", Color(1, 0.9, 0.4))
			_nova(cfg.aegis_nova_radius, 1.0)
			return
		EventBus.player_died.emit()
		if run == null:
			respawn()


func _nova(radius: float, mult: float) -> void:
	EventBus.explosion.emit(global_position, radius * 0.6)
	for e: Enemy in _enemies_within(global_position, radius):
		deal_hit(e, mult, Element.NONE, false)


func respawn() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	hp = stats.get_value(Stats.MAX_HP)
	_iframes = GameState.config.player_iframes
	hp_changed.emit(hp, stats.get_value(Stats.MAX_HP))


func is_alive() -> bool:
	return hp > 0.0


# --- Debug and helpers ------------------------------------------------------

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
	return _nearest_enemy_to(global_position, max_range)


func _nearest_enemy_to(from: Vector2, max_range: float) -> Enemy:
	var best: Enemy = null
	var best_d: float = max_range * max_range
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive():
			continue
		var d: float = from.distance_squared_to(e.global_position)
		if d <= best_d:
			best_d = d
			best = e
	return best


func _enemies_within(center: Vector2, radius: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var e: Enemy = node as Enemy
		if e and e.is_alive() and e.global_position.distance_to(center) <= radius + e.data.body_size.x * 0.5:
			out.append(e)
	return out
