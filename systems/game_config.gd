class_name GameConfig
extends Resource
## Global tuning values. Every balance number lives in data (this resource and
## the typed resources in res://data), never in code.

@export var target_fps: int
@export var player_iframes: float
@export var player_hit_knockback: Vector2
## A hit dealing more than this many times the remaining HP is an OVERKILL.
@export var overkill_ratio: float
@export var enemy_respawn_delay: float
@export var coin_value: int
@export var enemy_projectile_lifetime: float
@export var enemy_projectile_radius: float
## Base knockback speed applied to enemies (scaled by attacker KNOCKBACK stat and tier).
@export var knockback_speed: float
@export var knockback_tier_bonus: float
