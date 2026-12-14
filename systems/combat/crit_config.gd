class_name CritConfig
extends Resource
## OVERCRIT tiers. Tier 0 = normal hit, 1 = CRIT, 2 = MEGA, 3 = ULTRA, 4 = GODLIKE.

## Highest tier that can be rolled.
@export var max_tier: int
## Each tier above CRIT multiplies damage by this again.
@export var tier_step_multiplier: float
## armor / (armor + armor_constant) is the damage reduction.
@export var armor_constant: float
## Label shown above the number, per tier (index 0 unused).
@export var tier_names: PackedStringArray
## Number colour per tier.
@export var tier_colors: PackedColorArray
