class_name ProjectileSystem
extends Node2D
## Pooled enemy projectiles (arrows). Simulated manually: no per-shot allocation.

const POOL_SIZE: int = 96

var player: Player
var _nodes: Array[Node2D] = []
var _active: PackedByteArray = PackedByteArray()
var _velocity: PackedVector2Array = PackedVector2Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _damage: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_active.resize(POOL_SIZE)
	_velocity.resize(POOL_SIZE)
	_life.resize(POOL_SIZE)
	_damage.resize(POOL_SIZE)
	for i: int in range(POOL_SIZE):
		var arrow := Node2D.new()
		UnitVisual.add_shape(arrow, PackedVector2Array([Vector2(-26, -3), Vector2(14, -3), Vector2(14, 3), Vector2(-26, 3)]), Color(0.6, 0.4, 0.2), 3.0)
		UnitVisual.add_shape(arrow, PackedVector2Array([Vector2(12, -9), Vector2(30, 0), Vector2(12, 9)]), Color(0.85, 0.88, 0.95), 3.0)
		arrow.visible = false
		add_child(arrow)
		_nodes.append(arrow)


func fire(origin: Vector2, velocity: Vector2, damage: float) -> void:
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			_active[i] = 1
			_velocity[i] = velocity
			_life[i] = GameState.config.enemy_projectile_lifetime
			_damage[i] = damage
			_nodes[i].global_position = origin
			_nodes[i].rotation = velocity.angle()
			_nodes[i].visible = true
			return


func _physics_process(delta: float) -> void:
	var radius: float = GameState.config.enemy_projectile_radius
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			continue
		var node: Node2D = _nodes[i]
		node.global_position += _velocity[i] * delta
		_life[i] -= delta
		var hit_player: bool = false
		if player and player.is_alive():
			var d: Vector2 = (player.global_position - node.global_position).abs()
			var half: Vector2 = player.class_data.body_size * 0.5
			hit_player = d.x < half.x + radius and d.y < half.y + radius
		if hit_player:
			player.take_damage(_damage[i], node.global_position)
		if hit_player or _life[i] <= 0.0:
			_active[i] = 0
			node.visible = false
