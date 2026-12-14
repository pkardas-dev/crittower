class_name Companions
extends Node2D
## Card companions (spec §6): Spirit Wolf (Alpha Pack = 3 wolves), Fairy
## (heals), Orbiting Swords (Blade Storm = more, bigger, faster) and the
## Arcane Turret. Their hits never trigger on-hit cards.

var player: Player
var _wolves: Array[Node2D] = []
var _wolf_cd: PackedFloat32Array = PackedFloat32Array()
var _fairy: Node2D
var _fairy_t: float = 0.0
var _swords: Array[Node2D] = []
var _sword_cd: Dictionary[int, float] = {}
var _sword_angle: float = 0.0
var _turret: Node2D
var _turret_t: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	top_level = true
	z_index = 15


## Rebuilds the companions from the player's current cards.
func refresh() -> void:
	var wolves: int = 0
	if player.sp(&"spirit_wolf") > 0.0:
		wolves = 3 if player.sp(&"alpha_pack") > 0.0 else 1
	_resize(_wolves, wolves, _make_wolf)
	_wolf_cd.resize(wolves)
	var swords: int = int(player.sp(&"orbiting_swords"))
	if player.sp(&"blade_storm") > 0.0:
		swords *= 2
	_resize(_swords, swords, _make_sword)
	if player.sp(&"fairy") > 0.0 and _fairy == null:
		_fairy = _make_fairy()
	elif player.sp(&"fairy") <= 0.0 and _fairy:
		_fairy.queue_free()
		_fairy = null
	if player.sp(&"arcane_turret") > 0.0 and _turret == null:
		_turret = _make_turret()
	elif player.sp(&"arcane_turret") <= 0.0 and _turret:
		_turret.queue_free()
		_turret = null
	for n: Node2D in _all():
		n.global_position = player.global_position


func _all() -> Array[Node2D]:
	var out: Array[Node2D] = []
	out.append_array(_wolves)
	out.append_array(_swords)
	if _fairy:
		out.append(_fairy)
	if _turret:
		out.append(_turret)
	return out


func _resize(list: Array[Node2D], count: int, maker: Callable) -> void:
	while list.size() > count:
		list.pop_back().queue_free()
	while list.size() < count:
		list.append(maker.call() as Node2D)


func _make_wolf() -> Node2D:
	var w := Node2D.new()
	UnitVisual.add_shape(w, PackedVector2Array([Vector2(-34, -6), Vector2(-10, -18), Vector2(20, -16), Vector2(30, -30), Vector2(34, -12), Vector2(44, -6), Vector2(30, 8), Vector2(-24, 10), Vector2(-44, 0)]), Color(0.6, 0.85, 1.0, 0.85), 4.0)
	UnitVisual.add_shape(w, UnitVisual.circle_points(Vector2(32, -12), 3.5, 6), Color(0.1, 0.2, 0.5), 0.0)
	add_child(w)
	return w


func _make_sword() -> Node2D:
	var s := Node2D.new()
	UnitVisual.add_shape(s, PackedVector2Array([Vector2(-6, 10), Vector2(6, 10), Vector2(6, -34), Vector2(0, -44), Vector2(-6, -34)]), Color(0.85, 0.9, 1.0), 4.0)
	UnitVisual.add_shape(s, UnitVisual.rect_points(Vector2(0, 12), Vector2(22, 6)), Color(0.9, 0.7, 0.25), 3.0)
	add_child(s)
	return s


func _make_fairy() -> Node2D:
	var f := Node2D.new()
	UnitVisual.add_shape(f, PackedVector2Array([Vector2(0, 0), Vector2(-22, -16), Vector2(-16, 6)]), Color(0.8, 1.0, 0.85, 0.7), 3.0)
	UnitVisual.add_shape(f, PackedVector2Array([Vector2(0, 0), Vector2(22, -16), Vector2(16, 6)]), Color(0.8, 1.0, 0.85, 0.7), 3.0)
	UnitVisual.add_shape(f, UnitVisual.circle_points(Vector2.ZERO, 9.0, 10), Color(0.6, 1.0, 0.6), 3.0)
	add_child(f)
	return f


func _make_turret() -> Node2D:
	var t := Node2D.new()
	UnitVisual.add_shape(t, PackedVector2Array([Vector2(0, -22), Vector2(20, 0), Vector2(0, 22), Vector2(-20, 0)]), Color(0.65, 0.4, 1.0), 4.0)
	UnitVisual.add_shape(t, UnitVisual.circle_points(Vector2.ZERO, 7.0, 8), Color(1, 0.9, 1.0), 0.0)
	add_child(t)
	return t


func _physics_process(delta: float) -> void:
	if player == null or not player.is_alive():
		return
	_t += delta
	var cfg: GameConfig = GameState.config
	var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	_update_wolves(delta, cfg, enemies)
	_update_swords(delta, cfg, enemies)
	if _fairy:
		_fairy.global_position = _fairy.global_position.lerp(player.global_position + Vector2(-60, -90 + sin(_t * 3.0) * 12.0), 1.0 - exp(-6.0 * delta))
		_fairy_t += delta
		if _fairy_t >= cfg.companion_fairy_interval:
			_fairy_t = 0.0
			var amount: float = player.sp(&"fairy")
			if player.hp < player.stats.get_value(Stats.MAX_HP):
				player.heal_hp(amount)
				EventBus.world_text.emit(_fairy.global_position, "+" + NumberFormatter.format(amount), Color(0.5, 1.0, 0.5))
	if _turret:
		_turret.global_position = _turret.global_position.lerp(player.global_position + Vector2(55, -110), 1.0 - exp(-8.0 * delta))
		_turret.rotation += delta * 2.0
		_turret_t += delta
		if _turret_t >= cfg.companion_turret_interval:
			var target: Enemy = _nearest(_turret.global_position, enemies, 850.0)
			if target:
				_turret_t = 0.0
				var dir: Vector2 = (target.global_position - _turret.global_position).normalized()
				player.shots.fire(PlayerProjectiles.Kind.BOLT, _turret.global_position, dir * 1300.0, player.sp(&"arcane_turret") / 100.0, Element.SHOCK if player.sp(&"storm") > 0.0 else Element.NONE, 0, 0, 0, 0.0, 18.0)


func _update_wolves(delta: float, cfg: GameConfig, enemies: Array[Node]) -> void:
	for i: int in range(_wolves.size()):
		var w: Node2D = _wolves[i]
		var target: Enemy = _nearest(player.global_position, enemies, 800.0)
		var goal: Vector2 = player.global_position + Vector2(-70.0 - 50.0 * i, 30)
		if target:
			goal = target.global_position + Vector2((i - 1) * 30.0, 0)
		var to: Vector2 = goal - w.global_position
		w.global_position += to.limit_length(cfg.companion_wolf_speed * delta)
		if absf(to.x) > 4.0:
			w.scale.x = signf(to.x)
		_wolf_cd[i] -= delta
		if target and to.length() < 70.0 and _wolf_cd[i] <= 0.0:
			_wolf_cd[i] = cfg.companion_wolf_interval
			player.deal_hit(target, player.sp(&"spirit_wolf") / 100.0, Element.NONE, false, w.global_position)


func _update_swords(delta: float, cfg: GameConfig, enemies: Array[Node]) -> void:
	if _swords.is_empty():
		return
	var storm: bool = player.sp(&"blade_storm") > 0.0
	var radius: float = cfg.companion_sword_radius * (1.35 if storm else 1.0) * player.stats.get_value(Stats.AREA)
	_sword_angle += delta * (6.0 if storm else 3.5)
	for key: int in _sword_cd.keys():
		_sword_cd[key] -= delta
	var mult: float = cfg.companion_sword_mult * (2.0 if storm else 1.0) * (1.0 + 0.2 * (player.sp(&"orbiting_swords") - 1.0))
	for i: int in range(_swords.size()):
		var a: float = _sword_angle + TAU * float(i) / float(_swords.size())
		var s: Node2D = _swords[i]
		s.global_position = player.global_position + Vector2(cos(a), sin(a)) * radius
		s.rotation = a + PI * 0.5
		for node: Node in enemies:
			var e: Enemy = node as Enemy
			if e == null or not e.is_alive():
				continue
			var id: int = e.get_instance_id()
			if _sword_cd.get(id, 0.0) > 0.0:
				continue
			var d: Vector2 = (e.global_position - s.global_position).abs()
			if d.x <= e.data.body_size.x * 0.5 + 24.0 and d.y <= e.data.body_size.y * 0.5 + 24.0:
				_sword_cd[id] = cfg.companion_sword_hit_interval
				player.deal_hit(e, mult, Element.NONE, false, s.global_position)


func _nearest(from: Vector2, enemies: Array[Node], max_range: float) -> Enemy:
	var best: Enemy = null
	var best_d: float = max_range * max_range
	for node: Node in enemies:
		var e: Enemy = node as Enemy
		if e == null or not e.is_alive():
			continue
		var d: float = from.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best
