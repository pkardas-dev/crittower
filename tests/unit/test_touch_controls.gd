extends GutTest
## Integration test: raw touch events -> jump / movement axis.

var _controls: TouchControls
var _jumps: Array[float] = []


func before_each() -> void:
	_jumps.clear()
	_controls = TouchControls.new()
	add_child_autofree(_controls)
	_controls.jump_requested.connect(func(s: float) -> void: _jumps.append(s))


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	_controls._input(e)


func _drag(index: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	_controls._input(e)


func _bottom() -> Vector2:
	var size: Vector2 = _controls.get_viewport_rect().size
	return Vector2(size.x * 0.5, size.y * 0.9)


func test_quick_tap_jumps() -> void:
	_touch(0, _bottom(), true)
	_touch(0, _bottom(), false)
	assert_eq(_jumps.size(), 1)


func test_drag_moves_and_does_not_jump() -> void:
	var start: Vector2 = _bottom()
	_touch(0, start, true)
	_drag(0, start + Vector2(200, 0))
	assert_almost_eq(_controls.get_axis(), 1.0, 0.001)
	_touch(0, start + Vector2(200, 0), false)
	assert_eq(_jumps.size(), 0)
	assert_eq(_controls.get_axis(), 0.0)


func test_second_finger_tap_jumps_while_moving() -> void:
	var start: Vector2 = _bottom()
	_touch(0, start, true)
	_drag(0, start + Vector2(-200, 0))
	_touch(1, Vector2(100, 100), true)
	_touch(1, Vector2(100, 100), false)
	assert_eq(_jumps.size(), 1)
	assert_almost_eq(_controls.get_axis(), -1.0, 0.001)


func test_top_zone_touch_does_not_move() -> void:
	var top := Vector2(500, 50)
	_touch(0, top, true)
	_drag(0, top + Vector2(300, 0))
	assert_eq(_controls.get_axis(), 0.0)
