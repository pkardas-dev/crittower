class_name RunScene
extends Node2D
## One run through a biome (spec §7): floors 1..N built by FloorGenerator,
## portal → card pick → next floor, mini-boss and boss floors, death/victory
## summary. Autosaves at the start of every floor and when the app is paused;
## a resumed run restarts the floor it was on (seeded, so it is identical).

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
const MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const CLASS_PATH: String = "res://data/classes/%s.tres"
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
var _hp_mult: float = 1.0
var _dmg_mult: float = 1.0


func _ready() -> void:
	GameState.mode = GameState.Mode.RUN
	get_tree().paused = false
	Engine.time_scale = 1.0
	run = GameState.current_run
	if run == null:
		var class_id: StringName = &"knight"
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--dev-class="):
				class_id = StringName(arg.get_slice("=", 1))
		run = GameState.new_run(class_id)
	biome = GameState.biome
	_build_background()
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)

	player = PLAYER_SCENE.instantiate() as Player
	var class_data: ClassData = load(CLASS_PATH % run.class_id) as ClassData
	if class_data:
		player.class_data = class_data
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
	EventBus.enemy_split.connect(_on_enemy_split)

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

	var cfg: GameConfig = GameState.config
	var hp_mult: float = pow(cfg.enemy_hp_growth, float(floor_number - 1)) * biome.hp_multiplier * (1.0 + player.sp(&"greed") / 100.0)
	var dmg_mult: float = pow(cfg.enemy_damage_growth, float(floor_number - 1)) * biome.damage_multiplier
	_hp_mult = hp_mult
	_dmg_mult = dmg_mult
	var elites_left: int = cfg.elites_per_floor if run.next_door == DoorType.ELITE and layout.boss == null else 0
	var rng: RandomNumberGenerator = FloorGenerator.floor_rng(run.run_seed, floor_number * 31 + 7)
	for spawn: Dictionary in layout.spawns:
		var mods := PackedInt32Array()
		if elites_left > 0:
			elites_left -= 1
			mods.append(rng.randi_range(0, EliteMod.COUNT - 1))
			if floor_number >= cfg.elite_double_mod_floor:
				var second: int = (mods[0] + rng.randi_range(1, EliteMod.COUNT - 1)) % EliteMod.COUNT
				mods.append(second)
		var mult: float = hp_mult * (cfg.elite_hp_multiplier if not mods.is_empty() else 1.0)
		_spawn_enemy(spawn["data"] as EnemyData, spawn["pos"] as Vector2, mult, dmg_mult, false, mods)

	AudioManager.play_music(&"boss" if layout.boss else StringName(biome.music_hint))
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


func _spawn_enemy(data: EnemyData, at: Vector2, hp_mult: float, dmg_mult: float, summon: bool,
		mods: PackedInt32Array = PackedInt32Array()) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	enemy.setup(data, at, projectiles, hp_mult, dmg_mult, false)
	if not mods.is_empty():
		enemy.make_elite(mods)
	if summon:
		enemy.add_to_group(&"summons")
	else:
		_floor_enemies.append(enemy)
	layout.root.add_child(enemy)
	return enemy


## A Splitting elite died: its small copies join the floor.
func _on_enemy_split(enemy: Node2D, pos: Vector2) -> void:
	var e: Enemy = enemy as Enemy
	if e == null or layout == null:
		return
	var cfg: GameConfig = GameState.config
	for i: int in range(cfg.elite_split_count):
		var at: Vector2 = pos + Vector2((float(i) - 0.5) * 60.0, -30.0)
		_spawn_enemy(e.data, at, e.max_hp * cfg.elite_split_hp_ratio / e.data.max_hp, e.damage_mult, false)
	_enemies_left = _floor_enemies.size()


func _update_enemies_left() -> void:
	hud.set_enemies_left(_enemies_left)
	if portal:
		portal.set_open(_enemies_left <= 0)


func _on_enemy_killed(enemy: Node2D, pos: Vector2, _overkill: bool, _coins: int) -> void:
	var e: Enemy = enemy as Enemy
	if e:
		run.record_kill(e.data.id, e.is_elite())
		if e.is_elite():
			_drop_loot(GameState.meta.drop_weights_elite, pos)
	else:
		run.kills += 1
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
	screen.luck = player.stats.get_value(Stats.LUCK) + (GameState.config.elite_reward_luck if run.next_door == DoorType.ELITE else 0.0)
	screen.card_chosen.connect(func(card: UpgradeData) -> void: _on_card_chosen(card, screen))
	add_child(screen)


func _on_card_chosen(card: UpgradeData, screen: CardPickScreen) -> void:
	screen.queue_free()
	if card:
		run.add_card(card.id)
		player.apply_run(run, GameState.upgrade_pool)
	var next: int = run.floor_number + 1
	if next == biome.miniboss_floor or next == biome.boss_floor or next > biome.floor_count:
		run.next_door = DoorType.FIGHT
		_go_next_floor()
		return
	var doors := DoorScreen.new()
	doors.doors = DoorType.roll(GameState.config.door_weights, GameState.config.doors_offered, GameState.run_rng)
	doors.door_chosen.connect(func(d: int) -> void:
		doors.queue_free()
		_on_door_chosen(d))
	add_child(doors)


func _on_door_chosen(door: int) -> void:
	run.next_door = door
	match door:
		DoorType.TREASURE:
			var cfg: GameConfig = GameState.config
			GameState.add_gold(cfg.treasure_gold + cfg.treasure_gold_per_floor * run.floor_number)
			AudioManager.play(&"coin")
			var chest := CardPickScreen.new()
			chest.run = run
			chest.pool = GameState.upgrade_pool
			chest.luck = player.stats.get_value(Stats.LUCK) + 1.0
			chest.min_rarity = UpgradeData.Rarity.RARE
			chest.title_text = "✦ Skarb! Rzadka karta"
			chest.card_chosen.connect(func(card: UpgradeData) -> void:
				chest.queue_free()
				if card:
					run.add_card(card.id)
					player.apply_run(run, GameState.upgrade_pool)
				_after_event())
			add_child(chest)
			_on_treasure_opened()
		DoorType.SHRINE:
			var shrine := ShrineScreen.new()
			shrine.run = run
			shrine.pool = GameState.upgrade_pool
			shrine.player = player
			shrine.closed.connect(func() -> void:
				shrine.queue_free()
				_after_event())
			add_child(shrine)
		DoorType.SHOP:
			var shop := ShopScreen.new()
			shop.run = run
			shop.pool = GameState.upgrade_pool
			shop.player = player
			shop.closed.connect(func() -> void:
				shop.queue_free()
				_after_event())
			add_child(shop)
		_:
			_go_next_floor()


## Treasure, shrine and shop happen between floors; the next floor is a fight.
func _after_event() -> void:
	run.next_door = DoorType.FIGHT
	_go_next_floor()


func _on_treasure_opened() -> void:
	_drop_loot(GameState.meta.drop_weights_chest, player.global_position)


## Rolls one equipment item into the run's loot (granted at the end of the run).
func _drop_loot(weights: PackedFloat32Array, pos: Vector2) -> void:
	var item: Dictionary = ItemGenerator.roll(GameState.items, GameState.meta, weights, GameState.run_rng)
	run.loot.append(item)
	var color: Color = GameState.items.rarity_colors[int(item["rarity"])]
	EventBus.world_text.emit(pos + Vector2(0, -340), "ŁUP: " + ItemGenerator.display_name(item, GameState.items), color)


func _go_next_floor() -> void:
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
	_drop_loot(GameState.meta.drop_weights_boss if layout.is_boss_floor else GameState.meta.drop_weights_elite, boss.global_position)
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
	AudioManager.stop_music()
	if _ending:
		return
	_ending = true
	_show_summary(victory)


func _show_summary(victory: bool) -> void:
	run.finished = true
	run.victory = victory
	run.gold = GameState.run_gold
	SaveManager.clear_run()
	var rewards: Dictionary = GameState.finish_run(run)
	get_tree().paused = true
	var screen := RunSummaryScreen.new()
	screen.rewards = rewards
	screen.run = run
	screen.pool = GameState.upgrade_pool
	screen.victory = victory
	screen.play_again.connect(func() -> void:
		get_tree().paused = false
		GameState.new_run(run.class_id)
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
	var offer: Array[UpgradeData] = CardPicker.offer(GameState.upgrade_pool, run.card_levels, 0.0, GameState.run_rng, 1, run.class_id)
	if not offer.is_empty():
		run.add_card(offer[0].id)
		player.apply_run(run, GameState.upgrade_pool)
		hud.show_banner(offer[0].display_name, UiKit.RARITY_COLORS[offer[0].rarity], 1.2)


## Cards of the debug "God build" (spec §12, Etap 3: a > 1M hit by floor 10).
const GOD_BUILD: Array[StringName] = [&"sharpened_blade", &"glass_cannon", &"blood_pact", &"overcharge",
	&"eagle_eye", &"brutality", &"critical_mass", &"hex", &"crit_explosion", &"crit_chain", &"storm_enchant",
	&"thunder_judgement"]


## Every God-build card at max level plus the 350% crit debug override.
## Jump on the Goblin King's head (weak point) for the seven-digit hit.
func debug_god_build() -> void:
	var pool: UpgradePool = GameState.upgrade_pool
	for id: StringName in GOD_BUILD:
		var card: UpgradeData = pool.find(id)
		if card == null or not card.allows_class(run.class_id):
			continue
		while run.level_of(id) < card.max_level:
			run.add_card(id)
	GameState.debug_crit_chance = 3.5
	player.apply_run(run, pool)
	hud.show_banner("GOD BUILD", UiKit.GOLD, 1.5)


## Dev shortcuts for automated captures: godot -- --dev-floor=5 --dev-cards
func _apply_dev_flags() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--dev-floor="):
			load_floor(clampi(arg.get_slice("=", 1).to_int(), 1, biome.floor_count))
		elif arg == "--dev-doors":
			get_tree().paused = true
			_on_card_chosen(null, CardPickScreen.new())
		elif arg == "--dev-godhit":
			# Capture helper: drop onto the Goblin King's head with the God build.
			get_tree().create_timer(1.5).timeout.connect(func() -> void:
				if is_instance_valid(_boss) and _boss.is_alive():
					player.global_position = _boss.global_position + Vector2(0, -_boss.data.body_size.y)
					player.deal_hit(_boss, 1.0))
		elif arg == "--dev-god":
			debug_god_build()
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
