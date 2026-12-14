class_name Enemy
extends CharacterBody2D
## Generic enemy driven by EnemyData (stand / walk / shoot / bomb / fly).
## Bosses extend this class. In the test room dead enemies respawn.

enum State { ALIVE, DYING, DEAD }

var data: EnemyData
var projectiles: ProjectileSystem
var hp: float = 0.0
var max_hp: float = 0.0
var damage_mult: float = 1.0
var respawns: bool = true
var state: State = State.ALIVE
var spawn_position: Vector2
var visual: GoblinVisual
var status: StatusEffects
## Elite modifiers (EliteMod ids); empty for normal enemies.
var elite_mods: PackedInt32Array = PackedInt32Array()
var coin_mult: int = 1
## Frost/shock effect scale (bosses resist).
var status_scale: float = 1.0
var shield_hp: float = 0.0
var max_shield: float = 0.0

var _dir: float = -1.0
var _hitstop: float = 0.0
var _shoot_timer: float = 0.0
var _telegraphing: bool = false
var _death_velocity: Vector2 = Vector2.ZERO
var _death_spin: float = 0.0
var _dissolve_t: float = 0.0
var _respawn_t: float = 0.0
var _fly_t: float = 0.0
var _hp_bar: EnemyHpBar
var _ledge_ray: RayCast2D
var _shape: CollisionShape2D
var _last_pos: Vector2
var _teleport_t: float = 0.0
var _aura: Line2D


func setup(enemy_data: EnemyData, at: Vector2, projectile_system: ProjectileSystem,
		hp_multiplier: float = 1.0, dmg_multiplier: float = 1.0, can_respawn: bool = true) -> void:
	data = enemy_data
	projectiles = projectile_system
	position = at
	spawn_position = at
	max_hp = data.max_hp * hp_multiplier
	damage_mult = dmg_multiplier
	respawns = can_respawn


## Turns this enemy into an elite. Call before adding it to the tree.
func make_elite(mods: PackedInt32Array) -> void:
	elite_mods = mods
	coin_mult = GameState.config.elite_coin_mult


func has_mod(mod: int) -> bool:
	return elite_mods.has(mod)


func is_elite() -> bool:
	return not elite_mods.is_empty()


func _ready() -> void:
	add_to_group(&"enemies")
	if max_hp <= 0.0:
		max_hp = data.max_hp
	status = StatusEffects.new(GameState.status)
	floor_snap_length = 10.0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = data.body_size
	_shape.shape = rect
	add_child(_shape)
	visual = data.visual_scene.instantiate() as GoblinVisual
	visual.data = data
	visual.name = "Visual"
	add_child(visual)
	_hp_bar = EnemyHpBar.new()
	_hp_bar.position = Vector2(0, -data.body_size.y * 0.5 - 26)
	_hp_bar.width = maxf(data.body_size.x, 70.0)
	add_child(_hp_bar)
	_ledge_ray = RayCast2D.new()
	_ledge_ray.collision_mask = 1
	add_child(_ledge_ray)
	_fly_t = randf() * TAU
	if is_elite():
		_aura = Line2D.new()
		var pts: PackedVector2Array = UnitVisual.circle_points(Vector2.ZERO, maxf(data.body_size.x, data.body_size.y) * 0.75, 24)
		pts.append(pts[0])
		_aura.points = pts
		_aura.width = 7.0
		_aura.default_color = Color(1.0, 0.8, 0.2, 0.75)
		_aura.z_index = -1
		add_child(_aura)
		var tags: PackedStringArray = []
		for m: int in elite_mods:
			tags.append(EliteMod.NAMES[m])
		_hp_bar.set_tag(" · ".join(tags))
	_reset()


func _reset() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	hp = max_hp
	state = State.ALIVE
	collision_layer = 4
	collision_mask = 0 if data.behaviour == EnemyData.Behaviour.FLY else 1
	_shape.set_deferred(&"disabled", false)
	visible = true
	visual.reset_fx()
	_hp_bar.set_ratio(1.0)
	_hp_bar.visible = false
	_shoot_timer = data.shoot_interval * randf_range(0.6, 1.0)
	_telegraphing = false
	_last_pos = global_position
	if status:
		status.clear()
	if has_mod(EliteMod.SHIELDED):
		max_shield = max_hp * GameState.config.elite_shield_ratio
		shield_hp = max_shield
		_hp_bar.set_shield(1.0)
	_teleport_t = GameState.config.elite_teleport_interval
	_hp_bar.visible = is_elite()


func is_alive() -> bool:
	return state == State.ALIVE


## Bosses override: true when a hit from `attacker_pos` lands on the weak point.
func is_weak_point_from(_attacker_pos: Vector2) -> bool:
	return false


func _physics_process(delta: float) -> void:
	match state:
		State.ALIVE:
			_update_status(delta)
			if state != State.ALIVE:
				return
			if _hitstop > 0.0:
				_hitstop -= delta
				return
			if status.is_disabled():
				_process_disabled(delta)
			else:
				_process_elite(delta)
				_process_alive(delta)
		State.DYING:
			_process_dying(delta)
		State.DEAD:
			if respawns:
				_respawn_t -= delta
				if _respawn_t <= 0.0:
					_reset()


func _process_alive(delta: float) -> void:
	var player: Player = _player()
	match data.behaviour:
		EnemyData.Behaviour.STAND:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
		EnemyData.Behaviour.WALK:
			_apply_gravity(delta)
			_walk(delta)
		EnemyData.Behaviour.SHOOT, EnemyData.Behaviour.BOMB:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
			_shoot(delta, player)
		EnemyData.Behaviour.FLY:
			_fly(delta, player)
	move_and_slide()
	_contact_damage(player)


## Frozen or stunned: falls, slides to a stop, does nothing else.
func _process_disabled(delta: float) -> void:
	if data.behaviour != EnemyData.Behaviour.FLY:
		velocity.y += data.gravity * delta
	else:
		velocity.y = move_toward(velocity.y, 0.0, 2000.0 * delta)
	velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
	move_and_slide()


func _update_status(delta: float) -> void:
	var moved: float = global_position.distance_to(_last_pos)
	_last_pos = global_position
	var dots: PackedFloat32Array = status.tick(delta, moved)
	var elements: PackedInt32Array = [Element.FIRE, Element.POISON, Element.BLEED]
	for i: int in range(3):
		if dots[i] > 0.0 and state == State.ALIVE:
			take_dot(dots[i], elements[i])
	if state != State.ALIVE:
		return
	var tint: Color = Color(1, 1, 1)
	if status.is_frozen():
		tint = Color(0.55, 0.9, 1.3)
	elif status.stun_time > 0.0:
		tint = Color(1.2, 1.2, 1.5)
	visual.modulate = Color(tint.r, tint.g, tint.b, visual.modulate.a)
	if _hp_bar.visible or is_elite():
		_hp_bar.set_icons(status.active_colors())
	if has_mod(EliteMod.VAMPIRIC) and hp < max_hp:
		hp = minf(hp + max_hp * GameState.config.elite_vampire_regen * delta, max_hp)
		_hp_bar.set_ratio(hp / max_hp)
	if _aura:
		_aura.rotation += delta
		_aura.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)


func _process_elite(delta: float) -> void:
	if not has_mod(EliteMod.TELEPORTING):
		return
	_teleport_t -= delta
	var player: Player = _player()
	if _teleport_t <= 0.0 and player:
		_teleport_t = GameState.config.elite_teleport_interval
		var side: float = -1.0 if GameState.fx_rng.randf() < 0.5 else 1.0
		var x: float = clampf(player.global_position.x + side * 240.0, 80.0, 1000.0)
		EventBus.world_text.emit(global_position + Vector2(0, -60), "✦", Color(0.8, 0.5, 1.0))
		global_position = Vector2(x, player.global_position.y - 40.0)
		velocity = Vector2.ZERO
		visual.flash(0.2)


## Applies `stacks` of a status. Bosses resist frost and shock.
func apply_status(element: int, stacks: int, hit_damage: float) -> void:
	if state != State.ALIVE:
		return
	var n: int = stacks
	if element == Element.FROST:
		n = maxi(int(round(float(stacks) * status_scale)), 1)
	if element == Element.SHOCK and status_scale < 1.0 and GameState.fx_rng.randf() > status_scale:
		return
	var froze: bool = status.apply(element, n, hit_damage)
	_hp_bar.visible = true
	_hp_bar.set_icons(status.active_colors())
	if froze:
		EventBus.world_text.emit(global_position + Vector2(0, -data.body_size.y * 0.6), "ZAMROŻONY!", Element.color(Element.FROST))


## Damage over time / procs: no hitstop, knockback or shake.
func take_dot(amount: float, element: int) -> void:
	if state != State.ALIVE or amount <= 0.0:
		return
	var dealt: float = _absorb_shield(amount * status.damage_taken_mult())
	hp -= dealt
	_hp_bar.visible = true
	_hp_bar.set_ratio(maxf(hp, 0.0) / max_hp)
	_on_damaged()
	EventBus.dot_damage.emit(self, dealt, element, global_position + Vector2(0, -data.body_size.y * 0.5))
	if hp <= 0.0:
		_die(1.0 if GameState.fx_rng.randf() < 0.5 else -1.0, false)


func _absorb_shield(amount: float) -> float:
	if shield_hp <= 0.0:
		return amount
	var absorbed: float = minf(shield_hp, amount)
	shield_hp -= absorbed
	_hp_bar.set_shield(shield_hp / maxf(max_shield, 1.0))
	if shield_hp <= 0.0:
		EventBus.world_text.emit(global_position + Vector2(0, -data.body_size.y * 0.6), "TARCZA ROZBITA!", Color(0.5, 0.8, 1.0))
	return amount - absorbed


func _move_mult() -> float:
	var m: float = status.speed_mult() if status else 1.0
	if has_mod(EliteMod.FAST):
		m *= GameState.config.elite_fast_mult
	return m


func _apply_gravity(delta: float) -> void:
	velocity.y += data.gravity * delta


func _contact_damage(player: Player) -> void:
	if data.contact_damage > 0.0 and player and _overlaps(player):
		var before: float = player.hp
		player.take_damage(data.contact_damage * damage_mult, global_position)
		if has_mod(EliteMod.VAMPIRIC) and player.hp < before:
			hp = minf(hp + max_hp * GameState.config.elite_vampire_heal_on_hit, max_hp)
			_hp_bar.set_ratio(hp / max_hp)


func _walk(delta: float) -> void:
	var half: Vector2 = data.body_size * 0.5
	_ledge_ray.position = Vector2(_dir * (half.x + 6.0), half.y - 4.0)
	_ledge_ray.target_position = Vector2(0, 40)
	if is_on_floor() and (is_on_wall() or not _ledge_ray.is_colliding()):
		_dir = -_dir
	velocity.x = move_toward(velocity.x, _dir * data.move_speed * _move_mult(), 2500.0 * delta)
	visual.set_facing(_dir)


func _fly(delta: float, player: Player) -> void:
	_fly_t += delta
	var target: Vector2 = spawn_position + Vector2(sin(_fly_t * 0.7) * 120.0, 0.0)
	if player and player.global_position.distance_to(global_position) < data.shoot_range:
		target = player.global_position + Vector2(0, -20)
	var desired: Vector2 = (target - global_position).limit_length(1.0) * data.move_speed * _move_mult()
	desired.y += cos(_fly_t * 4.0) * data.hover_amplitude * 4.0
	velocity = velocity.move_toward(desired, 1400.0 * delta)
	visual.set_facing(signf(velocity.x) if absf(velocity.x) > 5.0 else 1.0)


func _shoot(delta: float, player: Player) -> void:
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	visual.set_facing(signf(to_player.x))
	if to_player.length() > data.shoot_range:
		_telegraphing = false
		visual.cancel_telegraph()
		return
	_shoot_timer -= delta * (GameState.config.elite_fast_mult if has_mod(EliteMod.FAST) else 1.0)
	if not _telegraphing and _shoot_timer <= data.telegraph_time:
		_telegraphing = true
		visual.telegraph(data.telegraph_time)
		AudioManager.play(&"telegraph", 1.0, -6.0)
	if _shoot_timer <= 0.0:
		_telegraphing = false
		_shoot_timer = data.shoot_interval
		var origin: Vector2 = global_position + Vector2(signf(to_player.x) * data.body_size.x * 0.6, -data.body_size.y * 0.2)
		if data.behaviour == EnemyData.Behaviour.BOMB:
			lob_bomb(origin, player.global_position)
		else:
			var aim: Vector2 = (player.global_position - origin).normalized()
			projectiles.fire(origin, aim * data.projectile_speed, data.projectile_damage * damage_mult)
			AudioManager.play(&"shoot")


## Ballistic throw that lands near `target`.
func lob_bomb(origin: Vector2, target: Vector2) -> void:
	var d: Vector2 = target - origin
	var t: float = clampf(absf(d.x) / maxf(data.projectile_speed, 1.0), 0.6, 1.3)
	var g: float = data.projectile_gravity
	var v := Vector2(d.x / t, d.y / t - 0.5 * g * t)
	projectiles.fire(origin, v, data.projectile_damage * damage_mult, g, data.explode_radius, data.fuse_time)
	AudioManager.play(&"shoot", 0.7)


func _overlaps(player: Player) -> bool:
	var d: Vector2 = (player.global_position - global_position).abs()
	var reach: Vector2 = (data.body_size + player.class_data.body_size) * 0.5
	return d.x < reach.x * 0.8 and d.y < reach.y * 0.8


func take_hit(result: DamageResult, source_x: float, knockback_mult: float) -> void:
	if state != State.ALIVE:
		return
	var feel: FeelConfig = GameState.feel
	var cfg: GameConfig = GameState.config
	result.amount = _absorb_shield(result.amount)
	var hp_before: float = hp
	hp -= result.amount
	result.is_kill = hp <= 0.0
	result.is_overkill = result.is_kill and result.amount >= hp_before * cfg.overkill_ratio
	_hitstop = feel.hitstop_ms_by_tier[result.tier] / 1000.0
	var dir: float = signf(global_position.x - source_x)
	if dir == 0.0:
		dir = 1.0
	var knock: float = cfg.knockback_speed * knockback_mult * (1.0 + cfg.knockback_tier_bonus * result.tier) / (1.0 + data.poise)
	velocity.x = dir * knock
	velocity.y = minf(velocity.y, -knock * 0.35)
	visual.flash(feel.flash_time)
	visual.squash(feel.squash_amount, feel.squash_time)
	_hp_bar.visible = _shows_hp_bar()
	_hp_bar.set_ratio(maxf(hp, 0.0) / max_hp)
	_on_damaged()
	EventBus.hit_landed.emit(self, result, global_position + Vector2(0, -data.body_size.y * 0.5))
	if result.is_kill:
		_die(dir, result.is_overkill)


func _shows_hp_bar() -> bool:
	return true


## Hook for bosses (phase changes).
func _on_damaged() -> void:
	pass


func _die(dir: float, overkill: bool) -> void:
	var feel: FeelConfig = GameState.feel
	state = State.DYING
	collision_layer = 0
	collision_mask = 0
	_shape.set_deferred(&"disabled", true)
	_hp_bar.visible = false
	visual.cancel_telegraph()
	var mult: float = feel.overkill_launch_mult if overkill else 1.0
	_death_velocity = Vector2(dir * feel.death_launch_speed, -feel.death_launch_up) * mult
	_death_spin = deg_to_rad(feel.death_spin_deg) * dir * mult
	_dissolve_t = 0.0
	visual.modulate = Color(1, 1, 1, visual.modulate.a)
	if _aura:
		_aura.visible = false
	if has_mod(EliteMod.EXPLOSIVE) and projectiles:
		var cfg: GameConfig = GameState.config
		projectiles.place_bomb(global_position, cfg.elite_explosion_damage * damage_mult, cfg.elite_explosion_radius, cfg.elite_explosion_fuse)
	if has_mod(EliteMod.SPLITTING):
		EventBus.enemy_split.emit(self, global_position)
	EventBus.enemy_killed.emit(self, global_position, overkill, data.coin_drop * coin_mult)


func _process_dying(delta: float) -> void:
	if _hitstop > 0.0:
		_hitstop -= delta
		return
	var feel: FeelConfig = GameState.feel
	_death_velocity.y += feel.death_gravity * delta
	position += _death_velocity * delta
	visual.rotation += _death_spin * delta
	_dissolve_t += delta
	visual.set_dissolve(clampf(_dissolve_t / feel.dissolve_time, 0.0, 1.0))
	if _dissolve_t >= feel.dissolve_time:
		state = State.DEAD
		visible = false
		_respawn_t = GameState.config.enemy_respawn_delay
		if not respawns:
			queue_free()


## Debug: kill instantly.
func debug_kill() -> void:
	if state == State.ALIVE:
		var r := DamageResult.new()
		r.amount = hp
		take_hit(r, global_position.x - 1.0, 1.0)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player
