class_name DamageResult
extends RefCounted
## Output of DamageCalculator. Plain data, no behaviour.

var amount: float = 0.0
var tier: int = 0
var is_weak_point: bool = false
var is_kill: bool = false
var is_overkill: bool = false
## OVERCRIT beyond the highest tier: each full 100% adds one more tier step.
var overflow: int = 0
var element: int = 0
## Damage over time or a proc (shown smaller, coloured by element).
var is_dot: bool = false
