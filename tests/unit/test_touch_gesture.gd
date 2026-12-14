extends GutTest

var _cfg: ControlsConfig


func before_each() -> void:
	_cfg = load("res://data/config/controls.tres") as ControlsConfig


func test_quick_still_touch_is_tap() -> void:
	assert_true(TouchGesture.is_tap(90.0, 4.0, _cfg))


func test_long_touch_is_not_tap() -> void:
	assert_false(TouchGesture.is_tap(_cfg.tap_max_ms + 1.0, 0.0, _cfg))


func test_moving_touch_is_not_tap() -> void:
	assert_false(TouchGesture.is_tap(60.0, _cfg.tap_max_move_px + 1.0, _cfg))


func test_jump_strength_range() -> void:
	assert_almost_eq(TouchGesture.jump_strength(0.0, _cfg), _cfg.min_jump_strength, 0.001)
	assert_almost_eq(TouchGesture.jump_strength(_cfg.tap_max_ms, _cfg), 1.0, 0.001)
	assert_almost_eq(TouchGesture.jump_strength(10000.0, _cfg), 1.0, 0.001)


func test_joystick_deadzone_and_full_speed() -> void:
	assert_eq(TouchGesture.joystick_axis(_cfg.deadzone_px - 1.0, _cfg), 0.0)
	assert_eq(TouchGesture.joystick_axis(-_cfg.deadzone_px, _cfg), 0.0)
	assert_almost_eq(TouchGesture.joystick_axis(_cfg.full_speed_px, _cfg), 1.0, 0.001)
	assert_almost_eq(TouchGesture.joystick_axis(-500.0, _cfg), -1.0, 0.001)
	var half: float = TouchGesture.joystick_axis((_cfg.deadzone_px + _cfg.full_speed_px) * 0.5, _cfg)
	assert_between(half, 0.4, 0.6)


func test_move_zone_is_bottom_part() -> void:
	assert_true(TouchGesture.is_in_move_zone(1900.0, 1920.0, _cfg))
	assert_false(TouchGesture.is_in_move_zone(100.0, 1920.0, _cfg))
