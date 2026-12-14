class_name TouchGesture
extends RefCounted
## Pure helpers for classifying touches. Kept free of nodes so they are unit-testable.


static func is_tap(duration_ms: float, max_displacement_px: float, cfg: ControlsConfig) -> bool:
	return duration_ms < cfg.tap_max_ms and max_displacement_px < cfg.tap_max_move_px


## Longer taps (up to tap_max_ms) jump higher.
static func jump_strength(duration_ms: float, cfg: ControlsConfig) -> float:
	var t: float = clampf(duration_ms / maxf(cfg.tap_max_ms, 1.0), 0.0, 1.0)
	return lerpf(cfg.min_jump_strength, 1.0, t)


## Floating horizontal joystick: offset from the touch-down point -> axis in [-1, 1].
static func joystick_axis(offset_x: float, cfg: ControlsConfig) -> float:
	var magnitude: float = absf(offset_x)
	if magnitude <= cfg.deadzone_px:
		return 0.0
	var t: float = clampf((magnitude - cfg.deadzone_px) / maxf(cfg.full_speed_px - cfg.deadzone_px, 1.0), 0.0, 1.0)
	return signf(offset_x) * t


static func is_in_move_zone(y: float, screen_height: float, cfg: ControlsConfig) -> bool:
	return y >= screen_height * (1.0 - cfg.move_zone_ratio)
