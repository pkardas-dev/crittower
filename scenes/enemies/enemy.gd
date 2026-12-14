class_name Enemy
extends CharacterBody2D
## Generic enemy driven by EnemyData (stand / walk / shoot). In the test room
## dead enemies respawn at their spawn point, reusing the same node.

enum State { ALIVE, DYING, DEAD }

var data: EnemyData
var projectiles: ProjectileSystem
var hp: float = 0.0
var state: State = State.ALIVE
var spawn_position: Vector2
var visual: GoblinVisual

var _dir: float = -1.0
var _hitstop: float = 0.0
var _shoot_timer: float = 0.0
var _telegraphing: bool = false
var _death_velocity: Vector2 = Vector2.ZERO
var _death_spin: float = 0.0
var _dissolve_t: float = 0.0
var _respawn_t: float = 0.0
var _hp_bar: EnemyHpBar
var _ledge_ray: RayCast2D
var _shape: CollisionShape2D


func setup(enemy_data: EnemyData, at: Vector2, projectile_system: ProjectileSystem) -> void:
	data = enemy_data
	projectiles = projectile_system
	position = at
	spawn_position = at


func _ready() -> void:
	add_to_group(&"enemies")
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
	_reset()


func _reset() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	hp = data.max_hp
	state = State.ALIVE
	collision_layer = 4
	collision_mask = 1
	_shape.set_deferred(&"disabled", false)
	visible = true
	visual.reset_fx()
	_hp_bar.set_ratio(1.0)
	_hp_bar.visible = false
	_shoot_timer = data.shoot_interval
	_telegraphing = false


func is_alive() -> bool:
	return state == State.ALIVE


func _physics_process(delta: float) -> void:
	match state:
		State.ALIVE:
			_process_alive(delta)
		State.DYING:
			_process_dying(delta)
		State.DEAD:
			_respawn_t -= delta
			if _respawn_t <= 0.0:
				_reset()


func _process_alive(delta: float) -> void:
	if _hitstop > 0.0:
		_hitstop -= delta
		return
	velocity.y += data.gravity * delta
	var player: Player = _player()
	match data.behaviour:
		EnemyData.Behaviour.STAND:
			velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
		EnemyData.Behaviour.WALK:
			_walk(delta)
		EnemyData.Behaviour.SHOOT:
			velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
			_shoot(delta, player)
	move_and_slide()
	if data.contact_damage > 0.0 and player and _overlaps(player):
		player.take_damage(data.contact_damage, global_position)


func _walk(delta: float) -> void:
	var half: Vector2 = data.body_size * 0.5
	_ledge_ray.position = Vector2(_dir * (half.x + 6.0), half.y - 4.0)
	_ledge_ray.target_position = Vector2(0, 40)
	if is_on_floor() and (is_on_wall() or not _ledge_ray.is_colliding()):
		_dir = -_dir
	velocity.x = move_toward(velocity.x, _dir * data.move_speed, 2500.0 * delta)
	visual.set_facing(_dir)


func _shoot(delta: float, player: Player) -> void:
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	visual.set_facing(signf(to_player.x))
	if to_player.length() > data.shoot_range:
		_telegraphing = false
		visual.cancel_telegraph()
		return
	_shoot_timer -= delta
	if not _telegraphing and _shoot_timer <= data.telegraph_time:
		_telegraphing = true
		visual.telegraph(data.telegraph_time)
		AudioManager.play(&"telegraph", 1.0, -6.0)
	if _shoot_timer <= 0.0:
		_telegraphing = false
		_shoot_timer = data.shoot_interval
		var origin: Vector2 = global_position + Vector2(signf(to_player.x) * data.body_size.x * 0.6, 0)
		var aim: Vector2 = (player.global_position - origin).normalized()
		projectiles.fire(origin, aim * data.projectile_speed, data.projectile_damage)
		AudioManager.play(&"shoot")


func _overlaps(player: Player) -> bool:
	var d: Vector2 = (player.global_position - global_position).abs()
	var reach: Vector2 = (data.body_size + player.class_data.body_size) * 0.5
	return d.x < reach.x * 0.8 and d.y < reach.y * 0.8


func take_hit(result: DamageResult, source_x: float, knockback_mult: float) -> void:
	if state != State.ALIVE:
		return
	var feel: FeelConfig = GameState.feel
	var cfg: GameConfig = GameState.config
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
	_hp_bar.visible = true
	_hp_bar.set_ratio(maxf(hp, 0.0) / data.max_hp)
	EventBus.hit_landed.emit(self, result, global_position + Vector2(0, -data.body_size.y * 0.5))
	if result.is_kill:
		_die(dir, result.is_overkill)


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
	EventBus.enemy_killed.emit(self, global_position, overkill, data.coin_drop)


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


## Debug: kill instantly.
func debug_kill() -> void:
	if state == State.ALIVE:
		var r := DamageResult.new()
		r.amount = hp
		take_hit(r, global_position.x - 1.0, 1.0)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player
