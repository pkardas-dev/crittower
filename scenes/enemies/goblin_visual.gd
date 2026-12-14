class_name GoblinVisual
extends UnitVisual
## Placeholder goblin built from shapes; variant comes from EnemyData.

var data: EnemyData
var _charge: Node2D
var _charge_left: float = 0.0
var _charge_total: float = 0.0


func _build() -> void:
	var size: Vector2 = data.body_size if data else Vector2(70, 90)
	var skin: Color = data.body_color if data else Color(0.36, 0.7, 0.3)
	var behaviour: EnemyData.Behaviour = data.behaviour if data else EnemyData.Behaviour.WALK
	var hw: float = size.x * 0.5
	var hh: float = size.y * 0.5
	if behaviour == EnemyData.Behaviour.STAND:
		# Training dummy: post + straw body + target
		add_shape(flip, rect_points(Vector2(0, hh * 0.55), Vector2(12, hh * 0.9)), Color(0.4, 0.26, 0.14), 4.0)
		add_shape(flip, rect_points(Vector2(0, -hh * 0.05), Vector2(size.x * 0.95, size.y * 0.62)), skin)
		add_shape(flip, circle_points(Vector2(0, -hh * 0.05), hw * 0.42, 16), Color(0.9, 0.2, 0.2), 4.0)
		add_shape(flip, circle_points(Vector2(0, -hh * 0.05), hw * 0.18, 12), Color(1, 1, 1), 3.0)
		add_shape(flip, circle_points(Vector2(0, -hh * 0.62), hw * 0.38, 14), skin.darkened(0.1))
		return
	# Ears
	add_shape(flip, PackedVector2Array([Vector2(-hw * 0.5, -hh * 0.55), Vector2(-hw * 1.25, -hh * 0.85), Vector2(-hw * 0.3, -hh * 0.3)]), skin)
	add_shape(flip, PackedVector2Array([Vector2(hw * 0.5, -hh * 0.55), Vector2(hw * 1.25, -hh * 0.85), Vector2(hw * 0.3, -hh * 0.3)]), skin)
	# Body (loincloth) + feet
	add_shape(flip, rect_points(Vector2(-hw * 0.35, hh * 0.85), Vector2(hw * 0.45, hh * 0.3)), skin.darkened(0.3), 4.0)
	add_shape(flip, rect_points(Vector2(hw * 0.35, hh * 0.85), Vector2(hw * 0.45, hh * 0.3)), skin.darkened(0.3), 4.0)
	add_shape(flip, rect_points(Vector2(0, hh * 0.35), Vector2(size.x * 0.8, hh * 0.8)), Color(0.5, 0.33, 0.18))
	# Head
	add_shape(flip, circle_points(Vector2(0, -hh * 0.4), hw * 0.75, 16), skin)
	add_shape(flip, circle_points(Vector2(hw * 0.3, -hh * 0.48), hw * 0.16, 10), Color(1, 0.95, 0.3), 3.0)
	add_shape(flip, rect_points(Vector2(hw * 0.38, -hh * 0.48), Vector2(4, 8)), Color(0, 0, 0), 0.0)
	add_shape(flip, rect_points(Vector2(hw * 0.25, -hh * 0.18), Vector2(hw * 0.6, 5)), Color(0.15, 0.05, 0.05), 0.0)
	if behaviour == EnemyData.Behaviour.SHOOT:
		var bow := Line2D.new()
		var pts := PackedVector2Array()
		for i: int in range(9):
			var a: float = deg_to_rad(-70.0 + 140.0 * float(i) / 8.0)
			pts.append(Vector2(hw * 0.9 + cos(a) * hw * 0.6, hh * 0.1 + sin(a) * hh * 0.7))
		bow.points = pts
		bow.width = 7.0
		bow.default_color = Color(0.55, 0.35, 0.15)
		flip.add_child(bow)
		_charge = Node2D.new()
		_charge.position = Vector2(hw * 1.2, hh * 0.1)
		flip.add_child(_charge)
		add_shape(_charge, circle_points(Vector2.ZERO, 14.0, 12), Color(1, 0.9, 0.3), 4.0)
		_charge.visible = false
	else:
		# Club
		var club := Node2D.new()
		club.position = Vector2(hw * 0.85, hh * 0.2)
		club.rotation = deg_to_rad(-25)
		flip.add_child(club)
		add_shape(club, PackedVector2Array([Vector2(-5, 10), Vector2(5, 10), Vector2(10, -45), Vector2(-10, -45)]), Color(0.55, 0.35, 0.15), 4.0)


## Telegraph before a shot: glowing orb grows on the bow.
func telegraph(duration: float) -> void:
	if _charge == null:
		return
	_charge_left = duration
	_charge_total = maxf(duration, 0.001)
	_charge.visible = true


func cancel_telegraph() -> void:
	_charge_left = 0.0
	if _charge:
		_charge.visible = false


func _process(delta: float) -> void:
	super._process(delta)
	if _charge_left > 0.0:
		_charge_left = maxf(_charge_left - delta, 0.0)
		var t: float = 1.0 - _charge_left / _charge_total
		_charge.scale = Vector2.ONE * lerpf(0.3, 1.4, t)
		if _charge_left == 0.0:
			_charge.visible = false
