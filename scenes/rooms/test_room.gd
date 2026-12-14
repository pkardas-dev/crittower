class_name TestRoom
extends Node2D
## Stage 1 sandbox: one room with platforms and three goblin types.
## Wires up FX systems, HUD and (in debug builds) the debug tools.

const ROOM_SIZE: Vector2 = Vector2(1080, 2880)
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
const ENEMY_DATA_DIR: String = "res://data/enemies/%s.tres"

@onready var player: Player = $Player

var projectiles: ProjectileSystem
var camera: ShakeCamera
var hud: Hud


func _ready() -> void:
	GameState.mode = GameState.Mode.RUN
	_build_background()
	projectiles = ProjectileSystem.new()
	projectiles.player = player
	add_child(projectiles)

	var particles := ParticlePool.new()
	add_child(particles)
	var coins := CoinSystem.new()
	coins.player = player
	add_child(coins)
	var numbers := DamageNumbers.new()
	add_child(numbers)

	camera = ShakeCamera.new()
	camera.target = player
	camera.position = Vector2(ROOM_SIZE.x * 0.5, player.position.y)
	camera.limit_left = 0
	camera.limit_right = int(ROOM_SIZE.x)
	camera.limit_top = 0
	camera.limit_bottom = int(ROOM_SIZE.y)
	add_child(camera)

	var flash := ScreenFlash.new()
	add_child(flash)
	var fx := FxDirector.new()
	fx.numbers = numbers
	fx.camera = camera
	fx.screen_flash = flash
	fx.particles = particles
	fx.coins = coins
	add_child(fx)

	hud = Hud.new()
	add_child(hud)
	player.bind_controls(hud.touch_controls)
	hud.bind_player(player)
	hud.ultimate_pressed.connect(func() -> void: player.activate_ultimate())
	hud.set_floor("Pokój testowy")

	for spawn: Node in $Spawns.get_children():
		var marker: EnemySpawn = spawn as EnemySpawn
		if marker and marker.enemy_data:
			_spawn_enemy(marker.enemy_data, marker.global_position)

	if OS.is_debug_build():
		var debug := DebugMenu.new()
		debug.room = self
		add_child(debug)


func _spawn_enemy(data: EnemyData, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	enemy.setup(data, at, projectiles)
	$Enemies.add_child(enemy)
	return enemy


func debug_spawn(enemy_id: StringName) -> void:
	var data: EnemyData = load(ENEMY_DATA_DIR % enemy_id) as EnemyData
	var side: float = 1.0 if player.global_position.x < ROOM_SIZE.x * 0.5 else -1.0
	var at: Vector2 = player.global_position + Vector2(side * 260.0, -120.0)
	at.x = clampf(at.x, 80.0, ROOM_SIZE.x - 80.0)
	_spawn_enemy(data, at)


func _build_background() -> void:
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2(-400, -400), Vector2(ROOM_SIZE.x + 400, -400), Vector2(ROOM_SIZE.x + 400, ROOM_SIZE.y + 400), Vector2(-400, ROOM_SIZE.y + 400)])
	bg.vertex_colors = PackedColorArray([Color(0.1, 0.08, 0.16), Color(0.1, 0.08, 0.16), Color(0.2, 0.13, 0.12), Color(0.2, 0.13, 0.12)])
	bg.z_index = -10
	add_child(bg)
	move_child(bg, 0)
	# Simple cave decor: darker rock pillars (static, cheap)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i: int in range(14):
		var w: float = rng.randf_range(60, 160)
		var x: float = rng.randf_range(0, ROOM_SIZE.x)
		var y: float = rng.randf_range(0, ROOM_SIZE.y)
		var rock := Polygon2D.new()
		rock.polygon = PackedVector2Array([Vector2(x - w, y + 220), Vector2(x - w * 0.4, y), Vector2(x + w * 0.5, y + 40), Vector2(x + w, y + 220)])
		rock.color = Color(0.14, 0.1, 0.17, 0.8)
		rock.z_index = -9
		add_child(rock)
