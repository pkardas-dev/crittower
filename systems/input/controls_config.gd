class_name ControlsConfig
extends Resource
## One-thumb control thresholds (spec §2). All tunable live in the Feel Panel.

## Horizontal joystick dead zone, in base-resolution pixels.
@export var deadzone_px: float
## Offset at which the joystick reaches full speed.
@export var full_speed_px: float
## A touch shorter than this (and moving less than tap_max_move_px) is a tap = jump.
@export var tap_max_ms: float
@export var tap_max_move_px: float
## Bottom part of the screen (fraction of height) where a drag controls movement.
@export var move_zone_ratio: float
@export var coyote_time: float
@export var jump_buffer_time: float
## Horizontal speed must stay ~0 this long before auto-attack starts.
@export var still_time_for_attack: float
## Jump strength for the shortest tap (a full-length tap gives 1.0).
@export var min_jump_strength: float
## Upward velocity is multiplied by this when a held jump (keyboard) is released early.
@export var jump_cut_multiplier: float
