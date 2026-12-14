class_name StatusConfig
extends Resource
## Numbers for status effects (spec §3.4). DoT values are fractions of the
## damage of the hit that applied the stack.

@export var tick_interval: float

@export_group("Burn")
@export var burn_max_stacks: int
@export var burn_duration: float
## Damage per second per stack, as a fraction of the applying hit.
@export var burn_dps_ratio: float

@export_group("Freeze")
@export var freeze_stacks_to_freeze: int
@export var freeze_duration: float
## Slow per stack (0.004 = 0.4%), capped by freeze_max_slow.
@export var freeze_slow_per_stack: float
@export var freeze_max_slow: float
@export var freeze_stack_decay: float

@export_group("Shock")
@export var shock_jumps: int
@export var shock_range: float
@export var shock_damage_ratio: float
@export var shock_stun: float

@export_group("Poison")
@export var poison_duration: float
@export var poison_dps_ratio: float

@export_group("Bleed")
@export var bleed_duration: float
## Damage per 100 px moved per stack, as a fraction of the applying hit.
@export var bleed_ratio_per_100px: float
@export var bleed_max_stacks: int

@export_group("Curse")
@export var curse_duration: float
@export var curse_damage_taken: float
@export var curse_max_stacks: int
