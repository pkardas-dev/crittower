class_name PlayerProjectiles
extends Node2D
## Pooled hero projectiles: arrows, mage orbs, splitter shards, phoenixes,
## turret bolts and decorative rain arrows. Pierce, ricochet and split are
## handled here; damage goes through Player.deal_hit().

enum Kind { ARROW, ORB, SHARD, PHOENIX, BOLT, RAIN }

const POOL_SIZE: int = 80
const LIFETIME: float = 1.4
const HOMING_TURN: float = 9.0

var player: Player
var _nodes: Array[Node2D] = []
var _visuals: Array[Array] = []
var _active: PackedByteArray = PackedByteArray()
var _kind: PackedInt32Array = PackedInt32Array()
var _velocity: PackedVector2Array = PackedVector2Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _mult: PackedFloat32Array = PackedFloat32Array()
var _element: PackedInt32Array = PackedInt32Array()
var _pierce: PackedInt32Array = PackedInt32Array()
var _bounces: PackedInt32Array = PackedInt32Array()
var _splits: PackedInt32Array = PackedInt32Array()
var _aoe: PackedFloat32Array = PackedFloat32Array()
var _radius: PackedFloat32Array = PackedFloat32Array()
var _hit: Array[PackedInt64Array] = []


func _ready() -> void:
	top_level = true
	z_index = 20
	_active.resize(POOL_SIZE)
	_kind.resize(POOL_SIZE)
	_velocity.resize(POOL_SIZE)
	_life.resize(POOL_SIZE)
	_mult.resize(POOL_SIZE)
	_element.resize(POOL_SIZE)
	_pierce.resize(POOL_SIZE)
	_bounces.resize(POOL_SIZE)
	_splits.resize(POOL_SIZE)
	_aoe.resize(POOL_SIZE)
	_radius.resize(POOL_SIZE)
	for i: int in range(POOL_SIZE):
		var root := Node2D.new()
		root.visible = false
		add_child(root)
		_nodes.append(root)
		_hit.append(PackedInt64Array())
		var kinds: Array = []
		for k: int in range(Kind.size()):
			var v := Node2D.new()
			v.visible = false
			root.add_child(v)
			_build_visual(v, k)
			kinds.append(v)
		_visuals.append(kinds)


func _build_visual(v: Node2D, kind: int) -> void:
	match kind:
		Kind.ARROW, Kind.RAIN:
			UnitVisual.add_shape(v, PackedVector2Array([Vector2(-30, -3), Vector2(16, -3), Vector2(16, 3), Vector2(-30, 3)]), Color(0.75, 0.55, 0.3), 3.0)
			UnitVisual.add_shape(v, PackedVector2Array([Vector2(14, -10), Vector2(34, 0), Vector2(14, 10)]), Color(0.9, 0.93, 1.0), 3.0)
			UnitVisual.add_shape(v, PackedVector2Array([Vector2(-36, -8), Vector2(-24, 0), Vector2(-36, 8)]), Color(0.9, 0.3, 0.3), 2.0)
		Kind.ORB:
			UnitVisual.add_shape(v, UnitVisual.circle_points(Vector2.ZERO, 20.0, 14), Color(0.55, 0.85, 1.0), 5.0)
			UnitVisual.add_shape(v, UnitVisual.circle_points(Vector2(-5, -5), 7.0, 8), Color(1, 1, 1), 0.0)
		Kind.SHARD:
			UnitVisual.add_shape(v, PackedVector2Array([Vector2(-12, -6), Vector2(14, 0), Vector2(-12, 6)]), Color(0.9, 0.95, 1.0), 3.0)
		Kind.PHOENIX:
			UnitVisual.add_shape(v, PackedVector2Array([Vector2(-26, -18), Vector2(-6, -4), Vector2(22, 0), Vector2(-6, 4), Vector2(-26, 18), Vector2(-14, 0)]), Color(1.0, 0.5, 0.1), 4.0)
			UnitVisual.add_shape(v, UnitVisual.circle_points(Vector2(10, 0), 8.0, 8), Color(1.0, 0.9, 0.3), 0.0)
		Kind.BOLT:
			UnitVisual.add_shape(v, UnitVisual.circle_points(Vector2.ZERO, 12.0, 10), Color(0.8, 0.5, 1.0), 4.0)


## Fires one projectile. `mult` is the weapon multiplier passed to deal_hit.
func fire(kind: int, origin: Vector2, velocity: Vector2, mult: float, element: int = Element.NONE,
		pierce: int = 0, bounces: int = 0, splits: int = 0, aoe: float = 0.0, radius: float = 26.0) -> void:
	for i: int in range(POOL_SIZE):
		if _active[i] != 0:
			continue
		_active[i] = 1
		_kind[i] = kind
		_velocity[i] = velocity
		_life[i] = LIFETIME if kind != Kind.RAIN else 0.35
		_mult[i] = mult
		_element[i] = element
		_pierce[i] = pierce
		_bounces[i] = bounces
		_splits[i] = splits
		_aoe[i] = aoe
		_radius[i] = radius
		_hit[i].clear()
		var root: Node2D = _nodes[i]
		root.global_position = origin
		root.rotation = velocity.angle()
		for k: int in range(Kind.size()):
			(_visuals[i][k] as Node2D).visible = k == kind
		root.modulate = Element.color(element) if element != Element.NONE and kind == Kind.ORB else Color(1, 1, 1)
		root.visible = true
		return


func clear_all() -> void:
	for i: int in range(POOL_SIZE):
		_active[i] = 0
		_nodes[i].visible = false


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			continue
		var root: Node2D = _nodes[i]
		_life[i] -= delta
		if _kind[i] == Kind.PHOENIX or _kind[i] == Kind.ARROW:
			_home(i, root, enemies, delta)
		root.global_position += _velocity[i] * delta
		root.rotation = _velocity[i].angle()
		if _life[i] <= 0.0 or root.global_position.x < -60.0 or root.global_position.x > 1140.0:
			_kill(i)
			continue
		if _kind[i] == Kind.RAIN:
			continue
		for node: Node in enemies:
			var e: Enemy = node as Enemy
			if e == null or not e.is_alive() or _hit[i].has(e.get_instance_id()):
				continue
			var d: Vector2 = (e.global_position - root.global_position).abs()
			var half: Vector2 = e.data.body_size * 0.5
			if d.x <= half.x + _radius[i] and d.y <= half.y + _radius[i]:
				_on_hit(i, root, e, enemies)
				break


## Arrows and phoenixes curve gently towards the nearest enemy ahead.
func _home(i: int, root: Node2D, enemies: Array[Node], delta: float) -> void:
	var best: Enemy = null
	var best_d: float = 600.0 * 600.0
	for node: Node in enemies:
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive() or _hit[i].has(e.get_instance_id()):
			continue
		var to: Vector2 = e.global_position - root.global_position
		if to.dot(_velocity[i]) <= 0.0:
			continue
		var d: float = to.length_squared()
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	var desired: Vector2 = (best.global_position - root.global_position).normalized() * _velocity[i].length()
	var turn: float = HOMING_TURN if _kind[i] == Kind.PHOENIX else HOMING_TURN * 0.35
	_velocity[i] = _velocity[i].lerp(desired, clampf(turn * delta, 0.0, 1.0))


func _on_hit(i: int, root: Node2D, e: Enemy, enemies: Array[Node]) -> void:
	var pos: Vector2 = root.global_position
	_hit[i].append(e.get_instance_id())
	var result: DamageResult = player.deal_hit(e, _mult[i], _element[i], _kind[i] != Kind.BOLT, pos)
	if _aoe[i] > 0.0:
		for node: Node in enemies:
			var other: Enemy = node as Enemy
			if other and other != e and other.is_alive() and other.global_position.distance_to(pos) <= _aoe[i]:
				player.deal_hit(other, _mult[i] * player.class_data.projectile_aoe_ratio, _element[i], false, pos)
		EventBus.explosion.emit(pos, 0.0)
	if result and result.is_kill and _splits[i] > 0:
		var cfg: GameConfig = GameState.config
		for k: int in range(_splits[i]):
			var a: float = _velocity[i].angle() + (float(k) - float(_splits[i] - 1) * 0.5) * 0.5
			fire(Kind.SHARD, pos, Vector2(cos(a), sin(a)) * 1400.0, _mult[i] * cfg.splitter_shard_mult, _element[i], 0, 0, 0, 0.0, 18.0)
	if _pierce[i] > 0:
		_pierce[i] -= 1
		return
	if _bounces[i] > 0:
		var next: Enemy = _nearest_unhit(i, pos, enemies, GameState.config.ricochet_range)
		if next:
			_bounces[i] -= 1
			_velocity[i] = (next.global_position - pos).normalized() * _velocity[i].length()
			return
	_kill(i)


func _nearest_unhit(i: int, pos: Vector2, enemies: Array[Node], max_range: float) -> Enemy:
	var best: Enemy = null
	var best_d: float = max_range * max_range
	for node: Node in enemies:
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive() or _hit[i].has(e.get_instance_id()):
			continue
		var d: float = pos.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _kill(i: int) -> void:
	_active[i] = 0
	_nodes[i].visible = false


func active_count() -> int:
	var n: int = 0
	for i: int in range(POOL_SIZE):
		n += _active[i]
	return n
