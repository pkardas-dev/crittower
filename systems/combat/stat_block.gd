class_name StatBlock
extends RefCounted
## value = (base + sum_flat) * (1 + sum_percent) * product_multipliers

var _base: Dictionary[StringName, float] = {}
var _flat: Dictionary[StringName, float] = {}
var _percent: Dictionary[StringName, float] = {}
var _mult: Dictionary[StringName, float] = {}


func set_base(stat: StringName, value: float) -> void:
	_base[stat] = value


func add_flat(stat: StringName, amount: float) -> void:
	_flat[stat] = _flat.get(stat, 0.0) + amount


## percent is a fraction: 0.25 means +25%.
func add_percent(stat: StringName, percent: float) -> void:
	_percent[stat] = _percent.get(stat, 0.0) + percent


func add_multiplier(stat: StringName, multiplier: float) -> void:
	_mult[stat] = _mult.get(stat, 1.0) * multiplier


func get_value(stat: StringName) -> float:
	var base: float = _base.get(stat, 0.0) + _flat.get(stat, 0.0)
	return base * (1.0 + _percent.get(stat, 0.0)) * _mult.get(stat, 1.0)


func clear_modifiers() -> void:
	_flat.clear()
	_percent.clear()
	_mult.clear()
