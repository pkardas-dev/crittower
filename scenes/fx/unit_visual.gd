class_name UnitVisual
extends Node2D
## Base for swappable unit graphics ("Visual" sub-scene). Gameplay code only
## talks to this API, so art can be replaced without touching logic.

const OUTLINE_COLOR: Color = Color(0.07, 0.05, 0.09)
const SHADER: Shader = preload("res://assets/shaders/unit.gdshader")

## Mirrored by facing. Child shapes go here.
var flip: Node2D
var _material: ShaderMaterial
var _flash_left: float = 0.0
var _flash_total: float = 0.0
var _squash_left: float = 0.0
var _squash_total: float = 0.0
var _squash_amount: float = 0.0


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	flip = Node2D.new()
	flip.name = "Flip"
	add_child(flip)
	_build()
	_inherit_material(self)


## Override: create shapes under `flip`.
func _build() -> void:
	pass


func set_facing(direction: float) -> void:
	if direction != 0.0:
		flip.scale.x = signf(direction)


func flash(duration: float) -> void:
	_flash_left = duration
	_flash_total = maxf(duration, 0.001)


## Positive amount = wide/flat (landing, hit), negative = tall/thin (jump).
func squash(amount: float, duration: float) -> void:
	_squash_amount = amount
	_squash_left = duration
	_squash_total = maxf(duration, 0.001)


func set_dissolve(value: float) -> void:
	_material.set_shader_parameter(&"dissolve", value)


func reset_fx() -> void:
	_flash_left = 0.0
	_squash_left = 0.0
	scale = Vector2.ONE
	rotation = 0.0
	modulate = Color.WHITE
	set_dissolve(0.0)
	_material.set_shader_parameter(&"flash", 0.0)


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		_material.set_shader_parameter(&"flash", clampf(_flash_left / _flash_total, 0.0, 1.0))
	if _squash_left > 0.0:
		_squash_left = maxf(_squash_left - delta, 0.0)
		var k: float = _squash_amount * (_squash_left / _squash_total)
		scale = Vector2(1.0 + k, 1.0 - k)


func _inherit_material(node: Node) -> void:
	for child: Node in node.get_children():
		if child is CanvasItem:
			(child as CanvasItem).use_parent_material = true
		_inherit_material(child)


## Helper: filled polygon with a thick dark outline.
static func add_shape(parent: Node2D, points: PackedVector2Array, color: Color, outline_width: float = 6.0) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.color = color
	parent.add_child(poly)
	if outline_width > 0.0:
		var line := Line2D.new()
		var closed := points.duplicate()
		closed.append(points[0])
		closed.append(points[1])
		line.points = closed
		line.width = outline_width
		line.default_color = OUTLINE_COLOR
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		poly.add_child(line)
	return poly


static func rect_points(center: Vector2, size: Vector2) -> PackedVector2Array:
	var h: Vector2 = size * 0.5
	return PackedVector2Array([center + Vector2(-h.x, -h.y), center + Vector2(h.x, -h.y), center + Vector2(h.x, h.y), center + Vector2(-h.x, h.y)])


static func circle_points(center: Vector2, radius: float, segments: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(segments):
		var a: float = TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts
