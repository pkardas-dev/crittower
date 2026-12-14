@tool
class_name Platform
extends StaticBody2D
## Rectangular platform. One-way platforms can be jumped through from below.

@export var size: Vector2 = Vector2(300, 30):
	set(value):
		size = value
		if is_inside_tree():
			_rebuild()
@export var one_way: bool = true
@export var color: Color = Color(0.36, 0.3, 0.27)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild()


func _rebuild() -> void:
	for child: Node in get_children():
		child.queue_free()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.one_way_collision = one_way
	add_child(shape)
	UnitVisual.add_shape(self, UnitVisual.rect_points(Vector2.ZERO, size), color, 6.0)
	var top := Polygon2D.new()
	top.polygon = UnitVisual.rect_points(Vector2(0, -size.y * 0.5 + 5), Vector2(size.x - 6, 8))
	top.color = color.lightened(0.25)
	add_child(top)
