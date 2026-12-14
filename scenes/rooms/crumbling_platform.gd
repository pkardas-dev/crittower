@tool
class_name CrumblingPlatform
extends Platform
## Shakes and falls shortly after the player stands on it, then comes back.

const CRUMBLE_DELAY: float = 0.5
const RESPAWN_DELAY: float = 2.5

var _timer: float = -1.0
var _down_timer: float = 0.0


func _ready() -> void:
	color = Color(0.55, 0.42, 0.3)
	super._ready()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _down_timer > 0.0:
		_down_timer -= delta
		if _down_timer <= 0.0:
			_set_solid(true)
		return
	if _timer < 0.0:
		var player: Player = get_tree().get_first_node_in_group(&"player") as Player
		if player and player.is_on_floor() and _player_on_top(player):
			_timer = CRUMBLE_DELAY
		return
	_timer -= delta
	for child: Node in get_children():
		if child is CanvasItem:
			(child as CanvasItem).position.x = sin(_timer * 80.0) * 4.0
	if _timer <= 0.0:
		_timer = -1.0
		_set_solid(false)
		_down_timer = RESPAWN_DELAY


func _player_on_top(player: Player) -> bool:
	var feet: float = player.global_position.y + player.class_data.body_size.y * 0.5
	var top: float = global_position.y - size.y * 0.5
	return absf(feet - top) < 12.0 and absf(player.global_position.x - global_position.x) < size.x * 0.5 + 20.0


func _set_solid(solid: bool) -> void:
	for child: Node in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred(&"disabled", not solid)
		elif child is CanvasItem:
			(child as CanvasItem).visible = solid
			(child as CanvasItem).position.x = 0.0
