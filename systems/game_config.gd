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
@export var arrow_rain_duration: float
@export var arrow_rain_tick: float
@export var arrow_rain_mult: float
## Vertical half-range (px) around the player that Arrow Rain covers.
@export var arrow_rain_half_height: float
@export var meteor_delay: float
@export var meteor_radius: float
@export var meteor_mult: float
@export var meteor_burn_stacks: int

@export_group("Cards")
## Triggered hits (explosions, chains, companions) do this fraction of a hit.
@export var crit_explosion_radius: float
@export var chain_lightning_jumps: int
@export var chain_lightning_range: float
@export var corpse_explosion_radius: float
@export var ground_slam_radius: float
@export var ground_slam_min_fall: float
@export var air_dash_speed: float
@export var air_dash_time: float
## Momentum fills after this many seconds of running.
@export var momentum_fill_time: float
@export var thorns_range: float
@export var second_wind_hp: float
@export var aegis_nova_radius: float
@export var aegis_nova_mult: float
@export var splitter_shard_mult: float
@export var ricochet_range: float
@export var companion_wolf_interval: float
@export var companion_wolf_speed: float
@export var companion_fairy_interval: float
@export var companion_sword_radius: float
@export var companion_sword_hit_interval: float
@export var companion_sword_mult: float
@export var companion_turret_interval: float
@export var phoenix_mult: float
@export var thunder_mult: float
@export var plague_poison_stacks: int
@export var greed_enemy_hp: float

@export_group("Elites")
@export var elite_coin_mult: int
@export var elite_fast_mult: float
## Shield HP as a fraction of max HP.
@export var elite_shield_ratio: float
@export var elite_explosion_radius: float
@export var elite_explosion_fuse: float
@export var elite_explosion_damage: float
## Heal per second (fraction of max HP) and heal on contact hit.
@export var elite_vampire_regen: float
@export var elite_vampire_heal_on_hit: float
@export var elite_split_count: int
@export var elite_split_hp_ratio: float
@export var elite_teleport_interval: float
## Bosses take this fraction of frost/shock effects.
@export var boss_status_scale: float

@export_group("Doors")
## Weights for Fight, Elite, Treasure, Shrine, Shop.
@export var door_weights: PackedFloat32Array
@export var doors_offered: int
@export var elites_per_floor: int
## From this floor on elites get two modifiers.
@export var elite_double_mod_floor: int
@export var elite_reward_luck: float
@export var treasure_gold: int
@export var treasure_gold_per_floor: int
## Card prices by rarity (Common, Rare, Epic, Legendary).
@export var shop_card_prices: PackedInt32Array
@export var shop_price_growth: float
@export var shop_heal_price: int
@export var shop_heal_ratio: float
@export var shrine_heal_ratio: float
