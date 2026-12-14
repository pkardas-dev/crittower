class_name FloorLayout
extends RefCounted
## Result of FloorGenerator: the built floor node plus where things go.

var root: Node2D
var height: float = 0.0
var player_start: Vector2 = Vector2.ZERO
var exit_position: Vector2 = Vector2.ZERO
## Each entry: {"data": EnemyData, "pos": Vector2}
var spawns: Array[Dictionary] = []
var boss: EnemyData
var boss_position: Vector2 = Vector2.ZERO
var is_boss_floor: bool = false
var is_miniboss_floor: bool = false
