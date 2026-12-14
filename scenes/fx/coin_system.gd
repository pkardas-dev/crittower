class_name CoinSystem
extends Node2D
## Pooled coins: burst out of dead enemies, then fly magnetically to the player.
## Pickup "ding" rises in pitch during a streak.

const POOL_SIZE: int = 160

var player: Player
var _nodes: Array[Node2D] = []
var _active: PackedByteArray = PackedByteArray()
var _velocity: PackedVector2Array = PackedVector2Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _streak: int = 0
var _streak_timer: float = 0.0


func _ready() -> void:
	z_index = 40
	_active.resize(POOL_SIZE)
	_velocity.resize(POOL_SIZE)
	_age.resize(POOL_SIZE)
	var pts: PackedVector2Array = UnitVisual.circle_points(Vector2.ZERO, 13.0, 12)
	var shine: PackedVector2Array = UnitVisual.circle_points(Vector2(-4, -4), 4.0, 8)
	for i: int in range(POOL_SIZE):
		var coin := Node2D.new()
		UnitVisual.add_shape(coin, pts, Color(1.0, 0.8, 0.15), 4.0)
		UnitVisual.add_shape(coin, shine, Color(1, 1, 0.8), 0.0)
		coin.visible = false
		add_child(coin)
		_nodes.append(coin)


func spawn_burst(pos: Vector2, count: int) -> void:
	var feel: FeelConfig = GameState.feel
	var rng: RandomNumberGenerator = GameState.fx_rng
	for n: int in range(count):
		var i: int = _free_slot()
		if i < 0:
			return
		_active[i] = 1
		_age[i] = 0.0
		var angle: float = rng.randf_range(-PI * 0.85, -PI * 0.15)
		_velocity[i] = Vector2(cos(angle), sin(angle)) * feel.coin_burst_speed * rng.randf_range(0.5, 1.0)
		_nodes[i].global_position = pos
		_nodes[i].visible = true


func _free_slot() -> int:
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			return i
	return -1


func _physics_process(delta: float) -> void:
	var feel: FeelConfig = GameState.feel
	if _streak_timer > 0.0:
		_streak_timer -= delta
		if _streak_timer <= 0.0:
			_streak = 0
	if player == null:
		return
	var target: Vector2 = player.global_position
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			continue
		_age[i] += delta
		var node: Node2D = _nodes[i]
		if _age[i] < feel.coin_magnet_delay:
			_velocity[i].y += feel.coin_gravity * delta
			_velocity[i] *= 1.0 - minf(2.0 * delta, 0.5)
		else:
			var to_player: Vector2 = target - node.global_position
			_velocity[i] = (_velocity[i] + to_player.normalized() * feel.coin_magnet_accel * delta).limit_length(feel.coin_max_speed)
			if to_player.length() < feel.coin_pickup_radius:
				_collect(i)
				continue
		node.global_position += _velocity[i] * delta
		node.scale.x = absf(cos(_age[i] * 12.0)) * 0.7 + 0.3


func _collect(i: int) -> void:
	var feel: FeelConfig = GameState.feel
	_active[i] = 0
	_nodes[i].visible = false
	GameState.add_gold(GameState.config.coin_value)
	var pitch: float = minf(1.0 + feel.coin_ding_pitch_step * float(_streak), feel.coin_ding_pitch_max)
	AudioManager.play(&"coin", pitch, -4.0)
	_streak += 1
	_streak_timer = feel.coin_streak_reset
