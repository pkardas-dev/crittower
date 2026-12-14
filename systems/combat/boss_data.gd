class_name BossData
extends EnemyData
## Extra data for bosses and mini-bosses. Phase n starts when HP ratio drops
## below phase_thresholds[n - 1].

@export_group("Boss")
@export var title: String
@export var phase_thresholds: PackedFloat32Array
@export var phase_speed_mult: PackedFloat32Array
@export var phase_cooldown_mult: PackedFloat32Array
@export var attack_cooldown: float
@export var charge_speed: float
@export var charge_time: float
@export var bomb_count: int
@export var volley_count: int
@export var volley_spread_deg: float
@export var summon: EnemyData
@export var summon_count: int
@export var teleport_interval: float
## Weak point: hits from above the boss's head line always crit (+1 tier chance).
@export var weak_point_height: float
@export var intro_zoom: float
