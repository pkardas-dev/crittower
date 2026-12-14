class_name ProjectileSystem
extends Node2D
## Pooled enemy projectiles: arrows/orbs (straight) and bombs (arc, land,
## telegraph their blast radius, explode). No per-shot allocation.

const POOL_SIZE: int = 96

var player: Player
var _nodes: Array[Node2D] = []
var _arrows: Array[Node2D] = []
var _bombs: Array[Node2D] = []
var _rings: Array[Line2D] = []
var _active: PackedByteArray = PackedByteArray()
var _velocity: PackedVector2Array = PackedVector2Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _damage: PackedFloat32Array = PackedFloat32Array()
var _gravity: PackedFloat32Array = PackedFloat32Array()
var _radius: PackedFloat32Array = PackedFloat32Array()
var _landed: PackedByteArray = PackedByteArray()
var _query := PhysicsPointQueryParameters2D.new()


func _ready() -> void:
	_active.resize(POOL_SIZE)
	_velocity.resize(POOL_SIZE)
	_life.resize(POOL_SIZE)
	_damage.resize(POOL_SIZE)
	_gravity.resize(POOL_SIZE)
	_radius.resize(POOL_SIZE)
	_landed.resize(POOL_SIZE)
	_query.collision_mask = 1
	_query.collide_with_bodies = true
	var ring_pts: PackedVector2Array = UnitVisual.circle_points(Vector2.ZERO, 1.0, 32)
	ring_pts.append(ring_pts[0])
	for i: int in range(POOL_SIZE):
		var root := Node2D.new()
		var arrow := Node2D.new()
		UnitVisual.add_shape(arrow, PackedVector2Array([Vector2(-26, -3), Vector2(14, -3), Vector2(14, 3), Vector2(-26, 3)]), Color(0.6, 0.4, 0.2), 3.0)
		UnitVisual.add_shape(arrow, PackedVector2Array([Vector2(12, -9), Vector2(30, 0), Vector2(12, 9)]), Color(0.85, 0.88, 0.95), 3.0)
		root.add_child(arrow)
		var bomb := Node2D.new()
		UnitVisual.add_shape(bomb, UnitVisual.circle_points(Vector2.ZERO, 20.0, 14), Color(0.2, 0.2, 0.25), 5.0)
		UnitVisual.add_shape(bomb, UnitVisual.rect_points(Vector2(0, -24), Vector2(8, 10)), Color(0.9, 0.6, 0.2), 3.0)
		root.add_child(bomb)
		var ring := Line2D.new()
		ring.points = ring_pts
		ring.width = 0.03
		ring.default_color = Color(1, 0.2, 0.15, 0.8)
		root.add_child(ring)
		root.visible = false
		add_child(root)
		_nodes.append(root)
		_arrows.append(arrow)
		_bombs.append(bomb)
		_rings.append(ring)


func fire(origin: Vector2, velocity: Vector2, damage: float, gravity: float = 0.0,
		explode_radius: float = 0.0, fuse: float = 0.0) -> void:
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			_active[i] = 1
			_velocity[i] = velocity
			_damage[i] = damage
			_gravity[i] = gravity
			_radius[i] = explode_radius
			_landed[i] = 0
			_life[i] = fuse if explode_radius > 0.0 else GameState.config.enemy_projectile_lifetime
			var is_bomb: bool = explode_radius > 0.0
			_arrows[i].visible = not is_bomb
			_bombs[i].visible = is_bomb
			_rings[i].visible = false
			_nodes[i].global_position = origin
			_arrows[i].rotation = velocity.angle()
			_nodes[i].visible = true
			return


## A bomb that is already on the ground (elite death blast): ring, then boom.
func place_bomb(at: Vector2, damage: float, radius: float, fuse: float) -> void:
	fire(at, Vector2.ZERO, damage, 0.0, radius, fuse)
	for i: int in range(POOL_SIZE - 1, -1, -1):
		if _active[i] == 1 and _nodes[i].global_position == at and _landed[i] == 0:
			_landed[i] = 1
			_bombs[i].visible = false
			_rings[i].visible = true
			return


func clear_all() -> void:
	for i: int in range(POOL_SIZE):
		_active[i] = 0
		_nodes[i].visible = false


func _physics_process(delta: float) -> void:
	var hit_radius: float = GameState.config.enemy_projectile_radius
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			continue
		var node: Node2D = _nodes[i]
		_life[i] -= delta
		if _radius[i] > 0.0:
			_update_bomb(i, node, delta, space)
			continue
		_velocity[i].y += _gravity[i] * delta
		node.global_position += _velocity[i] * delta
		var hit_player: bool = _touches_player(node.global_position, hit_radius)
		if hit_player:
			player.take_damage(_damage[i], node.global_position)
		if hit_player or _life[i] <= 0.0:
			_active[i] = 0
			node.visible = false


func _update_bomb(i: int, node: Node2D, delta: float, space: PhysicsDirectSpaceState2D) -> void:
	if _landed[i] == 0:
		_velocity[i].y += _gravity[i] * delta
		var next: Vector2 = node.global_position + _velocity[i] * delta
		_query.position = next + Vector2(0, 20)
		if _velocity[i].y > 0.0 and not space.intersect_point(_query, 1).is_empty():
			_landed[i] = 1
			_velocity[i] = Vector2.ZERO
			_rings[i].visible = true
		else:
			node.global_position = next
		_bombs[i].rotation += delta * 8.0
	else:
		var t: float = clampf(_life[i], 0.0, 2.0)
		_rings[i].scale = Vector2.ONE * _radius[i]
		_rings[i].width = 6.0 / _radius[i]
		_rings[i].modulate.a = 0.5 + 0.5 * sin(t * 30.0)
	if _life[i] <= 0.0 or (_landed[i] == 0 and _touches_player(node.global_position, 24.0)):
		_explode(i, node)


func _explode(i: int, node: Node2D) -> void:
	_active[i] = 0
	node.visible = false
	var pos: Vector2 = node.global_position
	if player and player.is_alive() and player.global_position.distance_to(pos) <= _radius[i] + player.class_data.body_size.x * 0.4:
		player.take_damage(_damage[i], pos)
	EventBus.explosion.emit(pos, _radius[i])


func _touches_player(pos: Vector2, radius: float) -> bool:
	if player == null or not player.is_alive():
		return false
	var d: Vector2 = (player.global_position - pos).abs()
	var half: Vector2 = player.class_data.body_size * 0.5
	return d.x < half.x + radius and d.y < half.y + radius
