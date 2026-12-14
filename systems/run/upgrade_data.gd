class_name UpgradeData
extends Resource
## One upgrade card (spec §6). Stat effects are data; special mechanics are
## identified by `special` and read by gameplay code via RunState.

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }
enum StatKind { FLAT, PERCENT, MULTIPLIER }

## Stats stored as fractions (0.08 = 8%): FLAT values are shown ×100.
const FRACTION_STATS: Array[StringName] = [&"crit_chance", &"crit_damage", &"lifesteal"]


func allows_class(class_id: StringName) -> bool:
	return classes.is_empty() or classes.has(String(class_id))

@export var id: StringName
@export var display_name: String
## Placeholders: {v} = first stat effect at the shown level, {s} = special value.
@export_multiline var description: String
@export var rarity: Rarity
@export var cursed: bool
@export var max_level: int
@export var glyph: String
@export var color: Color
## Classes that can be offered this card (empty = every class).
@export var classes: PackedStringArray
## Evolution cards: offered once both `requires` cards are at max level.
@export var is_evolution: bool
@export var requires: PackedStringArray

@export_group("Stat effects (per level)")
@export var stat_names: PackedStringArray
@export var stat_kinds: PackedInt32Array
## FLAT/PERCENT: added per level. MULTIPLIER: raised to the power of level.
@export var stat_values: PackedFloat32Array

@export_group("Special mechanic")
@export var special: StringName
## Value of the special mechanic at level 1..max_level (index = level - 1),
## in display units (percentages as 12 = 12%).
@export var special_values: PackedFloat32Array


func apply(stats: StatBlock, level: int) -> void:
	for i: int in range(stat_names.size()):
		var stat := StringName(stat_names[i])
		match stat_kinds[i]:
			StatKind.FLAT:
				stats.add_flat(stat, stat_values[i] * level)
			StatKind.PERCENT:
				stats.add_percent(stat, stat_values[i] * level)
			StatKind.MULTIPLIER:
				stats.add_multiplier(stat, pow(stat_values[i], float(level)))


func special_value(level: int) -> float:
	if level <= 0 or special_values.is_empty():
		return 0.0
	return special_values[clampi(level, 1, special_values.size()) - 1]


func describe(level: int) -> String:
	var text: String = description
	if not stat_names.is_empty():
		text = text.replace("{v}", _format_stat(0, level))
	text = text.replace("{s}", _format_number(special_value(level)))
	return text


func _format_stat(i: int, level: int) -> String:
	match stat_kinds[i]:
		StatKind.PERCENT:
			return _format_number(stat_values[i] * level * 100.0)
		StatKind.MULTIPLIER:
			return _format_number(pow(stat_values[i], float(level)))
	var scale: float = 100.0 if FRACTION_STATS.has(StringName(stat_names[i])) else 1.0
	return _format_number(stat_values[i] * level * scale)


static func _format_number(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return str(snappedf(v, 0.1))
