class_name RangerVisual
extends KnightVisual
## Hooded archer with a bow. Reuses KnightVisual's ring for the ultimate.


func _build() -> void:
	# Cloak
	add_shape(flip, PackedVector2Array([Vector2(-22, -36), Vector2(8, -36), Vector2(-6, 44), Vector2(-38, 40)]), Color(0.2, 0.45, 0.25))
	add_shape(flip, rect_points(Vector2(-11, 42), Vector2(16, 26)), Color(0.35, 0.25, 0.18))
	add_shape(flip, rect_points(Vector2(11, 42), Vector2(16, 26)), Color(0.35, 0.25, 0.18))
	add_shape(flip, rect_points(Vector2(0, 8), Vector2(48, 54)), Color(0.3, 0.6, 0.32))
	add_shape(flip, rect_points(Vector2(0, 24), Vector2(50, 8)), Color(0.45, 0.3, 0.18), 4.0)
	# Hooded head
	add_shape(flip, circle_points(Vector2(0, -32), 24.0, 18), Color(0.95, 0.8, 0.65))
	add_shape(flip, PackedVector2Array([Vector2(-26, -26), Vector2(-24, -50), Vector2(0, -66), Vector2(22, -50), Vector2(12, -40), Vector2(-14, -38)]), Color(0.18, 0.4, 0.2))
	add_shape(flip, rect_points(Vector2(10, -30), Vector2(6, 6)), Color(0.08, 0.08, 0.12), 0.0)
	# Quiver
	add_shape(flip, rect_points(Vector2(-24, -2), Vector2(14, 40)), Color(0.5, 0.32, 0.18), 4.0)
	# Bow (rotates a little when shooting)
	_sword = Node2D.new()
	_sword.position = Vector2(28, 2)
	flip.add_child(_sword)
	var bow := PackedVector2Array()
	for i: int in range(9):
		var a: float = deg_to_rad(-70.0 + 140.0 * float(i) / 8.0)
		bow.append(Vector2(cos(a) * 16.0, sin(a) * 46.0))
	var line := Line2D.new()
	line.points = bow
	line.width = 9.0
	line.default_color = Color(0.55, 0.35, 0.15)
	_sword.add_child(line)
	var string := Line2D.new()
	string.points = PackedVector2Array([bow[0], bow[bow.size() - 1]])
	string.width = 3.0
	string.default_color = Color(0.95, 0.95, 0.9)
	_sword.add_child(string)
	_build_shared()


func play_attack(_reach: float) -> void:
	_swing_left = SWING_TIME
	_arc.visible = false


func _process(delta: float) -> void:
	super._process(delta)
	if not _whirl and _swing_left > 0.0:
		_sword.rotation = deg_to_rad(sin(_swing_left / SWING_TIME * PI) * -12.0)
	elif not _whirl:
		_sword.rotation = 0.0
