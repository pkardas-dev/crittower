class_name EnemyHpBar
extends Node2D
## Small HP bar above an enemy, drawn without textures.

var width: float = 70.0
var _ratio: float = 1.0


func set_ratio(ratio: float) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var h: float = 12.0
	draw_rect(Rect2(-width * 0.5 - 3.0, -h * 0.5 - 3.0, width + 6.0, h + 6.0), Color(0.07, 0.05, 0.09))
	draw_rect(Rect2(-width * 0.5, -h * 0.5, width * _ratio, h), Color(0.9, 0.2, 0.2))
