class_name KnightVisual
extends UnitVisual
## Placeholder cut-out Knight built from simple shapes. Origin = body centre.

const SWING_TIME: float = 0.16

var _sword: Node2D
var _arc: Polygon2D
var _swing_left: float = 0.0
var _whirl: bool = false
var _ring: Polygon2D


func _build() -> void:
	# Cape
	add_shape(flip, PackedVector2Array([Vector2(-18, -30), Vector2(-4, -30), Vector2(-14, 40), Vector2(-40, 44)]), Color(0.75, 0.15, 0.2))
	# Legs
	add_shape(flip, rect_points(Vector2(-12, 42), Vector2(18, 26)), Color(0.25, 0.25, 0.33))
	add_shape(flip, rect_points(Vector2(12, 42), Vector2(18, 26)), Color(0.25, 0.25, 0.33))
	# Torso
	add_shape(flip, rect_points(Vector2(0, 8), Vector2(54, 56)), Color(0.55, 0.62, 0.78))
	add_shape(flip, rect_points(Vector2(0, 26), Vector2(56, 10)), Color(0.45, 0.3, 0.18), 4.0)
	# Helmet with visor
	add_shape(flip, circle_points(Vector2(0, -34), 26.0, 18), Color(0.72, 0.76, 0.84))
	add_shape(flip, rect_points(Vector2(10, -34), Vector2(28, 8)), Color(0.08, 0.08, 0.12), 0.0)
	add_shape(flip, PackedVector2Array([Vector2(-4, -60), Vector2(4, -60), Vector2(0, -78)]), Color(0.9, 0.2, 0.25), 4.0)
	# Sword (pivot at the hand)
	_sword = Node2D.new()
	_sword.position = Vector2(22, 6)
	flip.add_child(_sword)
	add_shape(_sword, rect_points(Vector2(0, 0), Vector2(12, 22)), Color(0.45, 0.3, 0.18), 4.0)
	add_shape(_sword, rect_points(Vector2(0, -10), Vector2(30, 8)), Color(0.85, 0.7, 0.25), 4.0)
	add_shape(_sword, PackedVector2Array([Vector2(-6, -14), Vector2(6, -14), Vector2(6, -70), Vector2(0, -82), Vector2(-6, -70)]), Color(0.9, 0.93, 1.0))
	_sword.rotation = deg_to_rad(20)
	_build_shared()


## Slash arc and ultimate ring, shared by every hero visual.
func _build_shared() -> void:
	# Slash arc (hidden until a swing)
	_arc = Polygon2D.new()
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i: int in range(13):
		var a: float = deg_to_rad(-80.0 + 160.0 * float(i) / 12.0)
		outer.append(Vector2(cos(a), sin(a)) * 1.0)
		inner.append(Vector2(cos(a), sin(a)) * 0.62)
	inner.reverse()
	outer.append_array(inner)
	_arc.polygon = outer
	_arc.color = Color(1, 1, 1, 0.75)
	_arc.visible = false
	flip.add_child(_arc)
	# Whirlwind ring (ultimate)
	_ring = Polygon2D.new()
	var ring_outer: PackedVector2Array = circle_points(Vector2.ZERO, 1.0, 32)
	var ring_inner: PackedVector2Array = circle_points(Vector2.ZERO, 0.8, 32)
	ring_inner.reverse()
	ring_outer.append(ring_outer[0])
	ring_inner.insert(0, ring_inner[ring_inner.size() - 1])
	ring_outer.append_array(ring_inner)
	_ring.polygon = ring_outer
	_ring.color = Color(1, 1, 1, 0.45)
	_ring.visible = false
	add_child(_ring)


func set_whirl(on: bool, radius: float = -1.0) -> void:
	_whirl = on
	_ring.visible = on
	_ring.scale = Vector2.ONE * (radius if radius > 0.0 else GameState.config.whirlwind_radius)
	if not on:
		_sword.rotation = deg_to_rad(20) if get_script() == KnightVisual else 0.0


## reach in pixels: the slash arc is scaled to cover the attack range.
func play_attack(reach: float) -> void:
	_swing_left = SWING_TIME
	_arc.scale = Vector2(reach, reach * 0.8)
	_arc.position = Vector2(4, 0)
	_arc.visible = true


func _process(delta: float) -> void:
	super._process(delta)
	if _whirl:
		_sword.rotation += delta * 30.0
		_ring.rotation -= delta * 12.0
		_ring.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.02)
		return
	if _swing_left > 0.0:
		_swing_left = maxf(_swing_left - delta, 0.0)
		var t: float = 1.0 - _swing_left / SWING_TIME
		_sword.rotation = deg_to_rad(lerpf(-110.0, 110.0, ease(t, 0.4)))
		_arc.modulate.a = 1.0 - t
		if _swing_left == 0.0:
			_arc.visible = false
			_sword.rotation = deg_to_rad(20)
