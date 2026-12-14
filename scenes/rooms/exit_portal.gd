class_name ExitPortal
extends Node2D
## Floor exit. Locked (grey) until every enemy is dead, then glows and accepts the player.

signal entered

const SIZE: Vector2 = Vector2(150, 200)

var is_open: bool = false
var _t: float = 0.0
var _fired: bool = false


func set_open(open: bool) -> void:
	is_open = open
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if is_open:
		queue_redraw()
		var player: Player = get_tree().get_first_node_in_group(&"player") as Player
		if player and not _fired and (player.global_position - (global_position + Vector2(0, -SIZE.y * 0.5))).abs().x < SIZE.x * 0.5 \
				and absf(player.global_position.y - (global_position.y - SIZE.y * 0.5)) < SIZE.y * 0.5:
			_fired = true
			entered.emit()


func _draw() -> void:
	var rect := Rect2(Vector2(-SIZE.x * 0.5, -SIZE.y), SIZE)
	draw_rect(rect.grow(8.0), UnitVisual.OUTLINE_COLOR)
	draw_rect(rect, Color(0.3, 0.27, 0.3))
	if is_open:
		var pulse: float = 0.5 + 0.5 * sin(_t * 5.0)
		draw_rect(rect.grow(-14.0), Color(0.35, 0.9, 1.0, 0.55 + 0.35 * pulse))
		draw_circle(Vector2(0, -SIZE.y * 0.5), 34.0 + 10.0 * pulse, Color(1, 1, 1, 0.6))
	else:
		draw_rect(rect.grow(-14.0), Color(0.12, 0.1, 0.14))
		draw_line(Vector2(-40, -SIZE.y * 0.5), Vector2(40, -SIZE.y * 0.5), Color(0.6, 0.6, 0.65), 10.0)
