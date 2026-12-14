class_name EnemyHpBar
extends Node2D
## Small HP bar above an enemy, drawn without textures.

var width: float = 70.0
var _ratio: float = 1.0
var _shield: float = 0.0
var _icons: Array[Color] = []
var _tag: String = ""
var _tag_color: Color = Color(1, 0.85, 0.3)


func set_shield(ratio: float) -> void:
	_shield = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func set_icons(colors: Array[Color]) -> void:
	if colors == _icons:
		return
	_icons = colors
	queue_redraw()


func set_tag(text: String) -> void:
	_tag = text
	queue_redraw()


func set_ratio(ratio: float) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var h: float = 12.0
	draw_rect(Rect2(-width * 0.5 - 3.0, -h * 0.5 - 3.0, width + 6.0, h + 6.0), Color(0.07, 0.05, 0.09))
	draw_rect(Rect2(-width * 0.5, -h * 0.5, width * _ratio, h), Color(0.9, 0.2, 0.2))
	if _shield > 0.0:
		draw_rect(Rect2(-width * 0.5, -h * 0.5 - 8.0, width * _shield, 6.0), Color(0.45, 0.75, 1.0))
	for i: int in range(_icons.size()):
		var c := Vector2(-width * 0.5 + 9.0 + 20.0 * i, -h - 14.0)
		draw_circle(c, 9.0, Color(0.07, 0.05, 0.09))
		draw_circle(c, 6.5, _icons[i])
	if _tag != "":
		draw_string(ThemeDB.fallback_font, Vector2(-width * 0.5, h + 22.0), _tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, _tag_color)
