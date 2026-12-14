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

@export_group("Run")
## HP_enemy = base * hp_growth^(floor - 1) * biome multiplier (spec §7.3).
@export var enemy_hp_growth: float
@export var enemy_damage_growth: float
@export var boss_hp_multiplier: float
@export var miniboss_hp_multiplier: float
@export var elite_hp_multiplier: float
@export var free_rerolls_per_run: int
@export var reroll_gold_cost: int
@export var reroll_cost_growth: int
@export var card_pick_slowmo: float
@export var trap_damage: float

@export_group("Ultimate")
@export var ult_charge_per_hit: float
@export var ult_charge_tier_bonus: float
@export var whirlwind_duration: float
@export var whirlwind_tick: float
@export var whirlwind_radius: float
@export var whirlwind_damage_mult: float
