class_name RunScene
extends Node2D
## One run through a biome (spec §7): floors 1..N built by FloorGenerator,
## portal → card pick → next floor, mini-boss and boss floors, death/victory
## summary. Autosaves at the start of every floor and when the app is paused;
## a resumed run restarts the floor it was on (seeded, so it is identical).

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
const MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const ROOM_WIDTH: float = 1080.0
const DEATH_DELAY: float = 1.4
const VICTORY_DELAY: float = 2.0
const PORTAL_SLOWMO_TIME: float = 0.35
const BOSS_HITSTOP: float = 0.25
const BOSS_SLOWMO_TIME: float = 0.6

var run: RunState
var biome: BiomeData
var player: Player
var projectiles: ProjectileSystem
var camera: ShakeCamera
var hud: Hud
var layout: FloorLayout
var portal: ExitPortal

var _world: Node2D
var _background: Polygon2D
var _floor_enemies: Array[Enemy] = []
var _enemies_left: int = 0
var _boss: BossEnemy
## Run state as it was when the current floor started (what gets saved).
var _snapshot: Dictionary = {}
var _ending: bool = false
var _transitioning: bool = false


func _ready() -> void:
	GameState.mode = GameState.Mode.RUN
	get_tree().paused = false
	Engine.time_scale = 1.0
	run = GameState.current_run
	if run == null:
		run = GameState.new_run()
	biome = GameState.biome
	_build_background()
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)

	player = PLAYER_SCENE.instantiate() as Player
	add_child(player)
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
	camera.position = Vector2(ROOM_WIDTH * 0.5, 0.0)
	camera.limit_left = 0
	camera.limit_right = int(ROOM_WIDTH)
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
	if run.hp > 0.0:
		player.hp = run.hp
	player.apply_run(run, GameState.upgrade_pool)
	player.ult_charge = run.ult_charge
	hud.bind_player(player)
	hud.ultimate_pressed.connect(func() -> void: player.activate_ultimate())

	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.app_paused.connect(_save_snapshot)

	if OS.is_debug_build():
		var debug := DebugMenu.new()
		debug.room = self
		add_child(debug)

	load_floor(run.floor_number)
	if OS.is_debug_build():
		_apply_dev_flags()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_inside_tree():
		get_tree().paused = false


func _process(delta: float) -> void:
	if not _ending:
		run.elapsed += delta / maxf(Engine.time_scale, 0.01)


# --- Floors -----------------------------------------------------------------

func load_floor(floor_number: int) -> void:
	_transitioning = false
	run.floor_number = floor_number
	projectiles.clear_all()
	for child: Node in _world.get_children():
		_world.remove_child(child)
		child.queue_free()
	_floor_enemies.clear()
	_boss = null
	portal = null

	layout = FloorGenerator.generate(biome, floor_number, run.run_seed, GameState.config)
	_world.add_child(layout.root)
	camera.limit_top = 0
	camera.limit_bottom = int(layout.height)
	_resize_background(layout.height)

	var hp_mult: float = pow(GameState.config.enemy_hp_growth, float(floor_number - 1)) * biome.hp_multiplier
	var dmg_mult: float = pow(GameState.config.enemy_damage_growth, float(floor_number - 1)) * biome.damage_multiplier
	for spawn: Dictionary in layout.spawns:
		_spawn_enemy(spawn["data"] as EnemyData, spawn["pos"] as Vector2, hp_mult, dmg_mult, false)

	if layout.boss:
		var mult: float = GameState.config.boss_hp_multiplier if layout.is_boss_floor else GameState.config.miniboss_hp_multiplier
		_boss = BossEnemy.new()
		_boss.setup(layout.boss, layout.boss_position, projectiles, hp_mult * mult, dmg_mult, false)
		_boss.summon_requested.connect(func(d: EnemyData, at: Vector2) -> void: _spawn_enemy(d, at, hp_mult, dmg_mult, true))
		layout.root.add_child(_boss)
		_floor_enemies.append(_boss)
		_boss_intro()

	if not layout.is_boss_floor:
		portal = ExitPortal.new()
		portal.position = layout.exit_position
		portal.entered.connect(_on_portal_entered)
		layout.root.add_child(portal)

	_enemies_left = _floor_enemies.size()
	hud.set_floor("Piętro %d/%d" % [floor_number, biome.floor_count])
	_update_enemies_left()
	player.start_floor(layout.player_start)
	camera.global_position.y = layout.player_start.y - camera.get_viewport_rect().size.y * 0.12
	if layout.boss == null:
		hud.show_banner("Piętro %d" % floor_number, Color.WHITE, 1.2)
	if floor_number > 1:
		hud.hide_hint()

	# Autosave: the state at the start of this floor.
	run.hp = player.hp
	run.ult_charge = player.ult_charge
	run.gold = GameState.run_gold
	run.rng_state = GameState.run_rng.state
	_snapshot = run.to_dict()
	_save_snapshot()


func _spawn_enemy(data: EnemyData, at: Vector2, hp_mult: float, dmg_mult: float, summon: bool) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	enemy.setup(data, at, projectiles, hp_mult, dmg_mult, false)
	if summon:
		enemy.add_to_group(&"summons")
	else:
		_floor_enemies.append(enemy)
	layout.root.add_child(enemy)
	return enemy


func _update_enemies_left() -> void:
	hud.set_enemies_left(_enemies_left)
	if portal:
		portal.set_open(_enemies_left <= 0)


func _on_enemy_killed(enemy: Node2D, _pos: Vector2, _overkill: bool, _coins: int) -> void:
	run.kills += 1
	var e: Enemy = enemy as Enemy
	if e and _floor_enemies.has(e):
		_floor_enemies.erase(e)
		_enemies_left = _floor_enemies.size()
		_update_enemies_left()
		if _enemies_left == 0 and portal:
			AudioManager.play(&"portal")
			EventBus.floor_cleared.emit()


func _on_portal_entered() -> void:
	if _transitioning or _ending:
		return
	_transitioning = true
	AudioManager.play(&"portal")
	Engine.time_scale = GameState.config.card_pick_slowmo
	await get_tree().create_timer(PORTAL_SLOWMO_TIME, true, false, true).timeout
	Engine.time_scale = 1.0
	if _ending or not is_inside_tree():
		return
	get_tree().paused = true
	var screen := CardPickScreen.new()
	screen.run = run
	screen.pool = GameState.upgrade_pool
	screen.luck = player.stats.get_value(Stats.LUCK)
	screen.card_chosen.connect(func(card: UpgradeData) -> void: _on_card_chosen(card, screen))
	add_child(screen)


func _on_card_chosen(card: UpgradeData, screen: CardPickScreen) -> void:
	screen.queue_free()
	if card:
		run.add_card(card.id)
		player.apply_run(run, GameState.upgrade_pool)
	get_tree().paused = false
	load_floor(run.floor_number + 1)


# --- Bosses -----------------------------------------------------------------

func _boss_intro() -> void:
	var tween: Tween = camera.create_tween()
	camera.zoom = Vector2.ONE * 1.25
	tween.tween_interval(1.2)
	tween.tween_property(camera, "zoom", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func _on_boss_defeated(boss: Node2D) -> void:
	if boss != _boss:
		return
	for node: Node in get_tree().get_nodes_in_group(&"summons"):
		(node as Enemy).debug_kill()
	Engine.time_scale = 0.05
	await get_tree().create_timer(BOSS_HITSTOP, true, false, true).timeout
	Engine.time_scale = 0.3
	await get_tree().create_timer(BOSS_SLOWMO_TIME, true, false, true).timeout
	Engine.time_scale = 1.0
	if not is_inside_tree() or _ending:
		return
	if layout.is_boss_floor:
		hud.show_banner("ZWYCIĘSTWO!", UiKit.GOLD, 2.0)
		await get_tree().create_timer(VICTORY_DELAY).timeout
		_finish(true)
	else:
		hud.show_banner("Mini-boss pokonany!", UiKit.GOLD, 1.6)


# --- End of run -------------------------------------------------------------

func _on_player_died() -> void:
	if _ending:
		return
	_ending = true
	Engine.time_scale = 0.4
	await get_tree().create_timer(DEATH_DELAY, true, false, true).timeout
	Engine.time_scale = 1.0
	_show_summary(false)


func _finish(victory: bool) -> void:
	if _ending:
		return
	_ending = true
	_show_summary(victory)


func _show_summary(victory: bool) -> void:
	run.finished = true
	run.victory = victory
	run.gold = GameState.run_gold
	SaveManager.clear_run()
	get_tree().paused = true
	var screen := RunSummaryScreen.new()
	screen.run = run
	screen.pool = GameState.upgrade_pool
	screen.victory = victory
	screen.play_again.connect(func() -> void:
		get_tree().paused = false
		GameState.new_run()
		get_tree().reload_current_scene())
	screen.to_menu.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(MENU_SCENE))
	add_child(screen)


func _save_snapshot() -> void:
	if _ending or _snapshot.is_empty():
		return
	_snapshot["elapsed"] = run.elapsed
	SaveManager.save_json(SaveManager.RUN_PATH, _snapshot)


# --- Debug ------------------------------------------------------------------

func debug_spawn(enemy_id: StringName) -> void:
	var data: EnemyData = load("res://data/enemies/%s.tres" % enemy_id) as EnemyData
	var at: Vector2 = player.global_position + Vector2(260.0 if player.global_position.x < ROOM_WIDTH * 0.5 else -260.0, -120.0)
	_spawn_enemy(data, at, 1.0, 1.0, true)


func debug_goto_floor(floor_number: int) -> void:
	if _ending or get_tree().paused:
		return
	load_floor(clampi(floor_number, 1, biome.floor_count))


func debug_random_card() -> void:
	var offer: Array[UpgradeData] = CardPicker.offer(GameState.upgrade_pool, run.card_levels, 0.0, GameState.run_rng, 1)
	if not offer.is_empty():
		run.add_card(offer[0].id)
		player.apply_run(run, GameState.upgrade_pool)
		hud.show_banner(offer[0].display_name, UiKit.RARITY_COLORS[offer[0].rarity], 1.2)


## Dev shortcuts for automated captures: godot -- --dev-floor=5 --dev-cards
func _apply_dev_flags() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--dev-floor="):
			load_floor(clampi(arg.get_slice("=", 1).to_int(), 1, biome.floor_count))
		elif arg == "--dev-cards":
			_on_portal_entered.call_deferred()


# --- Look -------------------------------------------------------------------

func _build_background() -> void:
	_background = Polygon2D.new()
	_background.z_index = -10
	add_child(_background)


func _resize_background(height: float) -> void:
	_background.polygon = PackedVector2Array([Vector2(-400, -400), Vector2(ROOM_WIDTH + 400, -400), Vector2(ROOM_WIDTH + 400, height + 400), Vector2(-400, height + 400)])
	_background.vertex_colors = PackedColorArray([biome.bg_top, biome.bg_top, biome.bg_bottom, biome.bg_bottom])
