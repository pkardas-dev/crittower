class_name ScreenFlash
extends CanvasLayer
## Full-screen colour flash (ULTRA/GODLIKE crits).

var _rect: ColorRect
var _left: float = 0.0
var _total: float = 0.0
var _alpha: float = 0.0


func _ready() -> void:
	layer = 50
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color(1, 1, 1, 0)
	add_child(_rect)


func flash(color: Color, alpha: float, duration: float) -> void:
	_rect.color = Color(color, alpha)
	_alpha = alpha
	_left = duration
	_total = maxf(duration, 0.001)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
		_rect.color.a = _alpha * (_left / _total)
