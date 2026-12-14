class_name ClassData
extends Resource
## A playable class: base stats, movement physics, basic attack, passive and
## ultimate (spec §5).

enum AttackKind { MELEE, ARROW, ORB }
enum Ultimate { WHIRLWIND, ARROW_RAIN, METEOR }

@export var id: StringName
@export var display_name: String
@export var visual_scene: PackedScene
@export var color: Color
@export_multiline var attack_text: String
@export_multiline var passive_text: String
@export var ultimate_name: String
@export_multiline var ultimate_text: String
@export var attack_kind: AttackKind
@export var ultimate: Ultimate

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


@export_group("Projectiles")
@export var projectile_speed: float
## Hit radius of the projectile.
@export var projectile_radius: float
## Splash radius on impact (Mage orb); 0 = none.
@export var projectile_aoe: float
## Splash damage as a fraction of the hit.
@export var projectile_aoe_ratio: float

@export_group("Passive")
@export var passive_stat_names: PackedStringArray
@export var passive_stat_kinds: PackedInt32Array
@export var passive_stat_values: PackedFloat32Array
## Chance per attack to apply a random element (Mage).
@export var passive_element_chance: float
## Stacks applied per element, indexed by Element id.
@export var element_doses: PackedInt32Array
## Fraction of incoming knockback ignored.
@export var knockback_resist: float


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
	for i: int in range(passive_stat_names.size()):
		var stat := StringName(passive_stat_names[i])
		match passive_stat_kinds[i]:
			UpgradeData.StatKind.FLAT:
				s.add_flat(stat, passive_stat_values[i])
			UpgradeData.StatKind.PERCENT:
				s.add_percent(stat, passive_stat_values[i])
			UpgradeData.StatKind.MULTIPLIER:
				s.add_multiplier(stat, passive_stat_values[i])
	return s


func dose(element: int) -> int:
	if element < 0 or element >= element_doses.size():
		return 1
	return maxi(element_doses[element], 1)
