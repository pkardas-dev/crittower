class_name ShakeCamera
extends Camera2D
## Follows the player vertically; "trauma" screen shake (offset ∝ trauma², noise).

var target: Node2D
var _trauma: float = 0.0
var _time: float = 0.0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.seed = 7
	_noise.frequency = 0.5
	ignore_rotation = false
	make_current()


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _process(delta: float) -> void:
	var feel: FeelConfig = GameState.feel
	if target:
		var view_h: float = get_viewport_rect().size.y
		var goal_y: float = target.global_position.y - view_h * 0.12
		global_position.y = lerpf(global_position.y, goal_y, 1.0 - exp(-8.0 * delta))
	_time += delta * feel.shake_noise_speed
	_trauma = maxf(_trauma - feel.trauma_decay_per_sec * delta, 0.0)
	var amount: float = _trauma * _trauma * Settings.shake_intensity
	offset = Vector2(_noise.get_noise_2d(_time, 0.0), _noise.get_noise_2d(0.0, _time)) * feel.shake_max_offset_px * amount
	rotation = deg_to_rad(feel.shake_max_rotation_deg) * amount * _noise.get_noise_2d(_time, 100.0)
