class_name SpikeTrap
extends Node2D
## Strip of spikes standing on a platform. Hurts the player on contact.

var width: float = 120.0
var damage: float = 10.0
const HEIGHT: float = 34.0


func _ready() -> void:
	var count: int = maxi(int(width / 30.0), 2)
	var step: float = width / float(count)
	for i: int in range(count):
		var x0: float = -width * 0.5 + step * i
		UnitVisual.add_shape(self, PackedVector2Array([Vector2(x0, 0), Vector2(x0 + step * 0.5, -HEIGHT), Vector2(x0 + step, 0)]), Color(0.78, 0.8, 0.86), 4.0)


func _physics_process(_delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var half: Vector2 = player.class_data.body_size * 0.5
	var d: Vector2 = player.global_position - (global_position + Vector2(0, -HEIGHT * 0.5))
	if absf(d.x) < half.x + width * 0.5 - 8.0 and absf(d.y) < half.y + HEIGHT * 0.5 - 4.0:
		player.take_damage(damage, global_position + Vector2(0, 40))
