extends Node
## Global signal hub. Systems emit and listen here instead of referencing each other.

@warning_ignore_start("unused_signal")
signal app_paused
signal app_resumed

## A hit was resolved on `target` at world position `pos`.
signal hit_landed(target: Node2D, result: DamageResult, pos: Vector2)
## An enemy died. `launch_dir` points where the killing blow pushed it.
signal enemy_killed(enemy: Node2D, pos: Vector2, overkill: bool, coins: int)
signal player_damaged(amount: float, pos: Vector2)
signal player_died
signal gold_changed(total: int)
@warning_ignore_restore("unused_signal")
