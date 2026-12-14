class_name BossEnemy
extends Enemy
## Bosses and mini-bosses (spec §7.2): intro, telegraphed attacks, phases
## with a roar, weak point on the head. Attack set depends on the boss id.

signal summon_requested(enemy_data: EnemyData, at: Vector2)

enum Act { INTRO, IDLE, TELEGRAPH, CHARGE, ROAR, TELEPORT_OUT }
enum Attack { CHARGE, BOMBS, VOLLEY, SUMMON, TELEPORT }

const INTRO_TIME: float = 1.6
const ROAR_TIME: float = 1.0

var boss: BossData
var phase: int = 0
var arena_left: float = 120.0
var arena_right: float = 960.0
var _act: Act = Act.INTRO
var _timer: float = INTRO_TIME
var _attack: Attack = Attack.CHARGE
var _teleport_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	boss = data as BossData
	status_scale = GameState.config.boss_status_scale
	super._ready()
	_rng.seed = hash(spawn_position)
	_teleport_timer = boss.teleport_interval
	EventBus.boss_spawned.emit(self, boss.title)


func _shows_hp_bar() -> bool:
	return false


func is_weak_point_from(attacker_pos: Vector2) -> bool:
	var head_line: float = global_position.y - data.body_size.y * 0.5 + boss.weak_point_height
	return attacker_pos.y < head_line


func _speed_mult() -> float:
	return boss.phase_speed_mult[mini(phase, boss.phase_speed_mult.size() - 1)]


func _cooldown_mult() -> float:
	return boss.phase_cooldown_mult[mini(phase, boss.phase_cooldown_mult.size() - 1)]


func _process_alive(delta: float) -> void:
	var player: Player = _player()
	velocity.y += data.gravity * delta
	_timer -= delta
	match _act:
		Act.INTRO, Act.ROAR:
			velocity.x = move_toward(velocity.x, 0.0, 4000.0 * delta)
			if _timer <= 0.0:
				_act = Act.IDLE
				_timer = boss.attack_cooldown * 0.5
		Act.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 4000.0 * delta)
			if player:
				visual.set_facing(signf(player.global_position.x - global_position.x))
			if boss.teleport_interval > 0.0:
				_teleport_timer -= delta
			if _timer <= 0.0:
				_choose_attack()
		Act.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 4000.0 * delta)
			if _timer <= 0.0:
				_execute_attack(player)
		Act.CHARGE:
			velocity.x = _dir * boss.charge_speed * _speed_mult()
			if is_on_wall() or _timer <= 0.0 or (global_position.x < arena_left and _dir < 0.0) or (global_position.x > arena_right and _dir > 0.0):
				velocity.x = -_dir * 300.0
				EventBus.explosion.emit(global_position + Vector2(_dir * data.body_size.x * 0.5, 0), 0.0)
				_end_attack()
		Act.TELEPORT_OUT:
			visual.modulate.a = clampf(_timer / 0.35, 0.0, 1.0)
			if _timer <= 0.0:
				var x: float = _rng.randf_range(arena_left, arena_right)
				if player and absf(x - player.global_position.x) < 250.0:
					x = arena_left if player.global_position.x > (arena_left + arena_right) * 0.5 else arena_right
				global_position = Vector2(x, spawn_position.y - 300.0)
				velocity = Vector2.ZERO
				visual.modulate.a = 1.0
				_end_attack()
	move_and_slide()
	_contact_damage(player)


func _choose_attack() -> void:
	var options: Array[Attack] = []
	if boss.charge_speed > 0.0:
		options.append(Attack.CHARGE)
		options.append(Attack.CHARGE)
	if boss.bomb_count > 0:
		options.append(Attack.BOMBS)
	if boss.volley_count > 0:
		options.append(Attack.VOLLEY)
		options.append(Attack.VOLLEY)
	if boss.summon and _alive_summons() < boss.summon_count:
		options.append(Attack.SUMMON)
	if boss.teleport_interval > 0.0 and _teleport_timer <= 0.0:
		options = [Attack.TELEPORT]
	_attack = options[_rng.randi_range(0, options.size() - 1)]
	_act = Act.TELEGRAPH
	_timer = data.telegraph_time / _speed_mult()
	visual.telegraph(_timer)
	visual.flash(0.15)
	AudioManager.play(&"telegraph", 0.8)
	var player: Player = _player()
	if player:
		_dir = signf(player.global_position.x - global_position.x)
		if _dir == 0.0:
			_dir = 1.0
		visual.set_facing(_dir)


func _execute_attack(player: Player) -> void:
	match _attack:
		Attack.CHARGE:
			_act = Act.CHARGE
			_timer = boss.charge_time
			AudioManager.play(&"roar", 1.3, -4.0)
			return
		Attack.BOMBS:
			if player:
				for i: int in range(boss.bomb_count):
					var spread: float = (float(i) - float(boss.bomb_count - 1) * 0.5) * 220.0
					lob_bomb(global_position + Vector2(0, -data.body_size.y * 0.4), player.global_position + Vector2(spread, 0))
		Attack.VOLLEY:
			if player:
				var origin: Vector2 = global_position + Vector2(0, -data.body_size.y * 0.3)
				var base_angle: float = (player.global_position - origin).angle()
				var spread: float = deg_to_rad(boss.volley_spread_deg)
				for i: int in range(boss.volley_count):
					var t: float = float(i) / maxf(float(boss.volley_count - 1), 1.0) - 0.5
					var a: float = base_angle + spread * t
					projectiles.fire(origin, Vector2(cos(a), sin(a)) * data.projectile_speed, data.projectile_damage * damage_mult)
				AudioManager.play(&"shoot", 0.8)
		Attack.SUMMON:
			for i: int in range(boss.summon_count - _alive_summons()):
				var x: float = clampf(global_position.x + (float(i) * 2.0 - 1.0) * 220.0, arena_left, arena_right)
				summon_requested.emit(boss.summon, Vector2(x, global_position.y - 120.0))
			AudioManager.play(&"roar", 1.5, -6.0)
		Attack.TELEPORT:
			_act = Act.TELEPORT_OUT
			_timer = 0.35
			_teleport_timer = boss.teleport_interval
			return
	_end_attack()


func _end_attack() -> void:
	_act = Act.IDLE
	_timer = boss.attack_cooldown * _cooldown_mult()
	visual.cancel_telegraph()


func _alive_summons() -> int:
	var n: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"summons"):
		if (node as Enemy).is_alive():
			n += 1
	return n


func _on_damaged() -> void:
	var ratio: float = maxf(hp, 0.0) / max_hp
	EventBus.boss_health_changed.emit(ratio)
	if phase < boss.phase_thresholds.size() and ratio <= boss.phase_thresholds[phase] and hp > 0.0:
		phase += 1
		_act = Act.ROAR
		_timer = ROAR_TIME
		visual.cancel_telegraph()
		visual.set_enraged(true)
		AudioManager.play(&"roar")
		EventBus.boss_phase_changed.emit(phase, "%s — FAZA %d!" % [boss.title, phase + 1])


func _die(dir: float, overkill: bool) -> void:
	super._die(dir, overkill)
	EventBus.boss_defeated.emit(self)
