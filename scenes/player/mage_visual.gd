class_name MageVisual
extends KnightVisual
## Robed mage with a pointy hat and a glowing staff.

var _gem: Polygon2D


func _build() -> void:
	add_shape(flip, PackedVector2Array([Vector2(-28, -10), Vector2(28, -10), Vector2(36, 56), Vector2(-36, 56)]), Color(0.35, 0.25, 0.7))
	add_shape(flip, rect_points(Vector2(0, 20), Vector2(58, 8)), Color(0.9, 0.75, 0.3), 4.0)
	add_shape(flip, circle_points(Vector2(0, -32), 24.0, 18), Color(0.95, 0.82, 0.7))
	add_shape(flip, PackedVector2Array([Vector2(-20, -18), Vector2(20, -18), Vector2(4, 4), Vector2(-4, 4)]), Color(0.9, 0.9, 0.95))
	add_shape(flip, rect_points(Vector2(10, -34), Vector2(6, 6)), Color(0.08, 0.08, 0.12), 0.0)
	add_shape(flip, PackedVector2Array([Vector2(-34, -46), Vector2(34, -46), Vector2(6, -104), Vector2(-14, -84)]), Color(0.3, 0.2, 0.65))
	add_shape(flip, rect_points(Vector2(0, -48), Vector2(70, 10)), Color(0.9, 0.75, 0.3), 4.0)
	_sword = Node2D.new()
	_sword.position = Vector2(30, 8)
	flip.add_child(_sword)
	add_shape(_sword, rect_points(Vector2(0, -10), Vector2(8, 100)), Color(0.5, 0.33, 0.18), 4.0)
	_gem = add_shape(_sword, circle_points(Vector2(0, -66), 12.0, 10), Color(0.5, 0.9, 1.0), 4.0)
	_build_shared()


func play_attack(_reach: float) -> void:
	_swing_left = SWING_TIME
	_arc.visible = false


func _process(delta: float) -> void:
	super._process(delta)
	if _whirl:
		return
	_sword.rotation = deg_to_rad(-25.0 * (_swing_left / SWING_TIME)) if _swing_left > 0.0 else 0.0
	_gem.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.6, 1.6), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
