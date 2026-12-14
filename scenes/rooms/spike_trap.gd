class_name SpikeTrap
extends Node2D
## Strip of spikes standing on a platform. Hurts the player on contact.

var width: float = 120.0
var damage: float = 10.0
const HEIGHT: float = 34.0
## How far the hero's feet may be from the spikes' base and still count as standing on them.
const FEET_TOLERANCE: float = 14.0


func _ready() -> void:
	var count: int = maxi(int(width / 30.0), 2)
	var step: float = width / float(count)
	for i: int in range(count):
		var x0: float = -width * 0.5 + step * i
		UnitVisual.add_shape(self, PackedVector2Array([Vector2(x0, 0), Vector2(x0 + step * 0.5, -HEIGHT), Vector2(x0 + step, 0)]), Color(0.78, 0.8, 0.86), 4.0)


func _physics_process(_delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player and touches(player):
		player.take_damage(damage, global_position + Vector2(0, 40))


## Spikes hurt only a hero standing on them (landing or walking in). Jumping
## up through the platform, or passing by in the air, is safe.
func touches(player: Player) -> bool:
	if not player.is_on_floor() or player.velocity.y < 0.0:
		return false
	var half: Vector2 = player.class_data.body_size * 0.5
	var feet: float = player.global_position.y + half.y
	if absf(feet - global_position.y) > FEET_TOLERANCE:
		return false
	return absf(player.global_position.x - global_position.x) < half.x + width * 0.5 - 8.0
