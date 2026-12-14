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
signal explosion(pos: Vector2, radius: float)
signal boss_spawned(boss: Node2D, title: String)
signal boss_health_changed(ratio: float)
signal boss_phase_changed(phase: int, title: String)
signal boss_defeated(boss: Node2D)
signal ultimate_changed(charge: float)
signal floor_cleared
## A DoT tick or proc damaged an enemy (numbers only, no hitstop/shake).
signal dot_damage(target: Node2D, amount: float, element: int, pos: Vector2)
## A Splitting elite died: the run scene spawns its small copies.
signal enemy_split(enemy: Node2D, pos: Vector2)
signal coins_dropped(pos: Vector2, count: int)
## Visual lightning between two points (chain lightning, Thunder Judgement).
signal lightning(from: Vector2, to: Vector2)
## Short text popup in the world (e.g. "UNIK!", "ZAMROŻONY").
signal world_text(pos: Vector2, text: String, color: Color)
@warning_ignore_restore("unused_signal")
