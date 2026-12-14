class_name MetaConfig
extends Resource
## Meta-progression numbers (spec §8): account level, unlocks, run rewards,
## forge costs and bestiary bonuses.

@export_group("Account level")
## XP needed for level n -> n+1 = xp_base * n^xp_exponent.
@export var xp_base: float
@export var xp_exponent: float
@export var max_level: int
@export var unlock_equipment_level: int
@export var unlock_forge_level: int
@export var unlock_talents_level: int

@export_group("Run rewards")
@export var xp_per_floor: int
@export var xp_per_kill: int
@export var xp_victory_bonus: int
@export var shards_per_floor: float
@export var shards_miniboss: int
@export var shards_boss: int
@export var ore_per_floor: float
@export var ore_per_elite: int
@export var essence_per_evolution: int
@export var essence_boss: int
## Every N floors reached at the end of a run gives one item.
@export var item_every_floors: int

@export_group("Item drops")
## Rarity weights (Common..Mythic) per source.
@export var drop_weights_run_end: PackedFloat32Array
@export var drop_weights_elite: PackedFloat32Array
@export var drop_weights_chest: PackedFloat32Array
@export var drop_weights_boss: PackedFloat32Array
## Chance an Epic+ item belongs to a set.
@export var set_chance: float
## Chance a Legendary+ item is a unique.
@export var unique_chance: float

@export_group("Forge")
@export var max_item_level: int
## Each forge level adds this fraction to every stat of the item.
@export var item_level_bonus: float
@export var upgrade_gold_base: int
@export var upgrade_gold_growth: float
@export var upgrade_ore_per_level: int
@export var merge_gold: PackedInt32Array
@export var reroll_essence: int

@export_group("Bestiary")
@export var bestiary_thresholds: PackedInt32Array
## Damage bonus vs a type per threshold reached.
@export var bestiary_bonus: float


func xp_for_level(level: int) -> int:
	return int(round(xp_base * pow(float(level), xp_exponent)))


## Account level for a total XP amount.
func level_for_xp(total_xp: int) -> int:
	var level: int = 1
	var left: int = total_xp
	while level < max_level and left >= xp_for_level(level):
		left -= xp_for_level(level)
		level += 1
	return level


## XP gathered inside the current level and the XP that level needs.
func level_progress(total_xp: int) -> Vector2i:
	var level: int = 1
	var left: int = total_xp
	while level < max_level and left >= xp_for_level(level):
		left -= xp_for_level(level)
		level += 1
	return Vector2i(left, xp_for_level(level))
