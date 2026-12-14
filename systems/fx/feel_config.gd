class_name FeelConfig
extends Resource
## Juice tuning (spec §4). Arrays indexed by crit tier (0 = normal hit).

@export_group("Hitstop")
@export var hitstop_ms_by_tier: PackedFloat32Array
@export var hitstop_kill_ms: float

@export_group("Screen shake")
@export var trauma_by_tier: PackedFloat32Array
@export var trauma_player_hit: float
@export var trauma_kill: float
@export var trauma_decay_per_sec: float
@export var shake_max_offset_px: float
@export var shake_max_rotation_deg: float
@export var shake_noise_speed: float

@export_group("Damage numbers")
@export var number_font_size: int
@export var number_crit_scale: float
@export var number_tier_scale_step: float
@export var number_x_jitter_px: float
@export var number_rise_px: float
@export var number_pop_time: float
@export var number_pop_scale: float
@export var number_hold_time: float
@export var number_fade_time: float
@export var number_group_window: float

@export_group("Hit reaction")
@export var flash_time: float
@export var squash_amount: float
@export var squash_time: float
@export var screen_flash_alpha_by_tier: PackedFloat32Array

@export_group("Death")
@export var death_launch_speed: float
@export var death_launch_up: float
@export var death_spin_deg: float
@export var death_gravity: float
@export var dissolve_time: float
@export var overkill_launch_mult: float

@export_group("Coins")
@export var coin_burst_speed: float
@export var coin_gravity: float
@export var coin_magnet_delay: float
@export var coin_magnet_accel: float
@export var coin_max_speed: float
@export var coin_pickup_radius: float
@export var coin_ding_pitch_step: float
@export var coin_ding_pitch_max: float
@export var coin_streak_reset: float

@export_group("Vibration")
@export var vibrate_ms_by_tier: PackedInt32Array
@export var vibrate_player_hit_ms: int
