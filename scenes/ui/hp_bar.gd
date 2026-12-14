class_name HpBar
extends Control
## Player HP bar with a trailing "damage taken" segment.

var _ratio: float = 1.0
var _trail: float = 1.0
var _text: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(hp: float, max_hp: float) -> void:
	_ratio = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	_text = "%s / %s" % [NumberFormatter.format(ceilf(hp - 0.01)), NumberFormatter.format(roundf(max_hp))]
	queue_redraw()


func _process(delta: float) -> void:
	if _trail > _ratio:
		_trail = maxf(_trail - delta * 0.8, _ratio)
		queue_redraw()
	elif _trail < _ratio:
		_trail = _ratio


func _draw() -> void:
	draw_rect(Rect2(Vector2(-5, -5), size + Vector2(10, 10)), UnitVisual.OUTLINE_COLOR)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.08, 0.1))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _trail, size.y)), Color(1, 0.85, 0.85))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _ratio, size.y)), Color(0.88, 0.18, 0.22))
	var font: Font = ThemeDB.fallback_font
	draw_string_outline(font, Vector2(12, size.y * 0.72), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, UnitVisual.OUTLINE_COLOR)
	draw_string(font, Vector2(12, size.y * 0.72), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
