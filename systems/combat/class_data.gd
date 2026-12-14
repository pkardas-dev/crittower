class_name ClassData
extends Resource
## A playable class: base stats, movement physics and basic attack shape.

@export var id: StringName
@export var display_name: String
@export var visual_scene: PackedScene

@export_group("Base stats")
@export var max_hp: float
@export var damage: float
## Attacks per second.
@export var attack_speed: float
## Fraction: 0.1 = 10%.
@export var crit_chance: float
## Multiplier: 2.0 = 200%.
@export var crit_damage: float
@export var move_speed: float
@export var jump_power: float
@export var armor: float
@export var knockback: float
@export var area: float

@export_group("Movement")
@export var gravity: float
@export var max_fall_speed: float
@export var ground_accel: float
@export var ground_decel: float
@export var air_accel: float
@export var body_size: Vector2

@export_group("Basic attack")
## Distance at which an enemy is acquired as target.
@export var attack_range: float
## Half height of the melee swing box.
@export var attack_half_height: float
## Small reach behind the character, so overlapping enemies still get hit.
@export var attack_back_reach: float


func build_stats() -> StatBlock:
	var s := StatBlock.new()
	s.set_base(Stats.MAX_HP, max_hp)
	s.set_base(Stats.DAMAGE, damage)
	s.set_base(Stats.ATTACK_SPEED, attack_speed)
	s.set_base(Stats.CRIT_CHANCE, crit_chance)
	s.set_base(Stats.CRIT_DAMAGE, crit_damage)
	s.set_base(Stats.MOVE_SPEED, move_speed)
	s.set_base(Stats.JUMP_POWER, jump_power)
	s.set_base(Stats.ARMOR, armor)
	s.set_base(Stats.KNOCKBACK, knockback)
	s.set_base(Stats.AREA, area)
	return s
