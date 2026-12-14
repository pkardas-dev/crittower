class_name FxDirector
extends Node
## Turns combat events into juice: numbers, sound, shake, flash, particles,
## vibration, coins. Gameplay code never calls FX directly.

var numbers: DamageNumbers
var camera: ShakeCamera
var screen_flash: ScreenFlash
var particles: ParticlePool
var coins: CoinSystem

const LIGHTNING_POOL: int = 12
const LIGHTNING_TIME: float = 0.18
var _bolts: Array[Line2D] = []
var _bolt_age: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	EventBus.hit_landed.connect(_on_hit_landed)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.explosion.connect(_on_explosion)
	EventBus.dot_damage.connect(_on_dot_damage)
	EventBus.coins_dropped.connect(func(pos: Vector2, count: int) -> void: coins.spawn_burst(pos, count))
	EventBus.lightning.connect(_on_lightning)
	EventBus.world_text.connect(func(pos: Vector2, text: String, color: Color) -> void: numbers.show_text(pos, text, color, 0.8))
	for i: int in range(LIGHTNING_POOL):
		var line := Line2D.new()
		line.width = 7.0
		line.default_color = Color(0.85, 0.85, 1.0)
		line.z_index = 30
		line.visible = false
		add_child(line)
		_bolts.append(line)
		_bolt_age.append(0.0)


func _on_hit_landed(target: Node2D, result: DamageResult, pos: Vector2) -> void:
	var feel: FeelConfig = GameState.feel
	var tier: int = result.tier
	var color: Color = GameState.crit.tier_colors[tier]
	if result.is_dot:
		numbers.show_text(pos + Vector2(GameState.fx_rng.randf_range(-30, 30), 0), NumberFormatter.format(result.amount), Element.color(result.element), 0.85)
		return
	numbers.show_damage(pos, result.amount, tier, target.get_instance_id(), result.overflow if tier == GameState.crit.max_tier else 0)
	camera.add_trauma(feel.trauma_by_tier[tier])
	particles.burst(pos, color if tier > 0 else Color(1, 1, 1), 1.0 + 0.3 * tier)
	AudioManager.play(&"hit")
	match tier:
		1:
			AudioManager.play(&"crit")
		2:
			AudioManager.play(&"mega")
		3:
			AudioManager.play(&"ultra")
		4:
			AudioManager.play(&"godlike")
	var flash_alpha: float = feel.screen_flash_alpha_by_tier[tier]
	if flash_alpha > 0.0:
		screen_flash.flash(color if tier < 4 else Color(1, 1, 1), flash_alpha, 0.18)
	Settings.vibrate(feel.vibrate_ms_by_tier[tier])
	if result.is_overkill:
		numbers.show_text(pos + Vector2(0, -240), "OVERKILL", Color(1.0, 0.35, 0.2), 1.1)
		AudioManager.play(&"overkill")


func _on_enemy_killed(_enemy: Node2D, pos: Vector2, overkill: bool, coin_count: int) -> void:
	var feel: FeelConfig = GameState.feel
	camera.add_trauma(feel.trauma_kill)
	AudioManager.play(&"enemy_die")
	particles.burst(pos, Color(0.5, 0.9, 0.3), 1.5 if overkill else 1.0)
	coins.spawn_burst(pos, coin_count * (2 if overkill else 1))


func _on_player_damaged(amount: float, pos: Vector2) -> void:
	var feel: FeelConfig = GameState.feel
	camera.add_trauma(feel.trauma_player_hit)
	numbers.show_text(pos, "-" + NumberFormatter.format(amount), Color(1.0, 0.3, 0.3), 1.0)
	AudioManager.play(&"hurt")
	screen_flash.flash(Color(0.9, 0.1, 0.1), 0.15, 0.2)
	Settings.vibrate(feel.vibrate_player_hit_ms)


## radius 0 = shake only (e.g. a boss landing).
func _on_explosion(pos: Vector2, radius: float) -> void:
	camera.add_trauma(GameState.feel.trauma_kill)
	if radius <= 0.0:
		return
	AudioManager.play(&"boom")
	particles.burst(pos, Color(1.0, 0.55, 0.15), 1.5 + radius / 150.0)
	Settings.vibrate(GameState.feel.vibrate_player_hit_ms)


func _on_dot_damage(_target: Node2D, amount: float, element: int, pos: Vector2) -> void:
	numbers.show_text(pos + Vector2(GameState.fx_rng.randf_range(-36, 36), -10), NumberFormatter.format(amount), Element.color(element), 0.7)


func _on_lightning(from: Vector2, to: Vector2) -> void:
	for i: int in range(LIGHTNING_POOL):
		if not _bolts[i].visible:
			var pts := PackedVector2Array()
			var steps: int = 7
			var normal: Vector2 = (to - from).orthogonal().normalized()
			for k: int in range(steps + 1):
				var t: float = float(k) / float(steps)
				var jitter: float = 0.0 if k == 0 or k == steps else GameState.fx_rng.randf_range(-22.0, 22.0)
				pts.append(from.lerp(to, t) + normal * jitter)
			_bolts[i].points = pts
			_bolts[i].visible = true
			_bolts[i].modulate.a = 1.0
			_bolt_age[i] = 0.0
			AudioManager.play(&"crit", 1.6, -8.0)
			return


func _process(delta: float) -> void:
	for i: int in range(LIGHTNING_POOL):
		if _bolts[i].visible:
			_bolt_age[i] += delta
			_bolts[i].modulate.a = 1.0 - _bolt_age[i] / LIGHTNING_TIME
			if _bolt_age[i] >= LIGHTNING_TIME:
				_bolts[i].visible = false
