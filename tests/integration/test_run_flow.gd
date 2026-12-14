extends GutTest
## Drives the real RunScene from floor 1 to the Goblin King: clears every
## floor, takes a card at each portal, checks autosave/resume and the summary.

const RUN_SCENE: PackedScene = preload("res://scenes/run/run.tscn")

var _scene: RunScene
var _saved_profile: Dictionary


func before_all() -> void:
	# Runs pay into the profile; keep the player's real profile untouched.
	_saved_profile = GameState.profile.to_dict()


func after_all() -> void:
	GameState.profile = Profile.from_dict(_saved_profile)
	GameState.save_profile()


func before_each() -> void:
	SaveManager.clear_run()
	GameState.debug_god_mode = true
	GameState.new_run()


func after_each() -> void:
	GameState.debug_god_mode = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(_scene):
		_scene.free()
	SaveManager.clear_run()


## Real-time wait that keeps running while the tree is paused (card screen,
## summary). GUT's own wait_seconds would freeze with the paused tree.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _kill_all() -> void:
	# Splitting elites leave copies behind: sweep until nothing is alive.
	for sweep: int in range(6):
		var any: bool = false
		for node: Node in get_tree().get_nodes_in_group(&"enemies"):
			var e: Enemy = node as Enemy
			if e.is_alive():
				e.debug_kill()
				any = true
		if not any:
			return
		await wait_physics_frames(2)


func _find_child_of(type: Script) -> Node:
	for child: Node in _scene.get_children():
		if is_instance_of(child, type) and not child.is_queued_for_deletion():
			return child
	return null


## After the card pick: choose a door (cycling through what is offered so a
## full run visits treasure, shrine, shop and elites) and finish its event.
func _pass_door(floor_number: int) -> void:
	await _wait(0.2)
	var doors: DoorScreen = _find_child_of(DoorScreen) as DoorScreen
	if doors == null:
		return
	var d: int = doors.doors[floor_number % doors.doors.size()]
	_doors_seen.append(d)
	doors.door_chosen.emit(d)
	await _wait(0.3)
	var chest: CardPickScreen = _find_card_screen()
	if chest:
		chest._choose(chest._offer[0], chest._cards[0])
	var shrine: ShrineScreen = _find_child_of(ShrineScreen) as ShrineScreen
	if shrine:
		shrine.closed.emit()
	var shop: ShopScreen = _find_child_of(ShopScreen) as ShopScreen
	if shop:
		shop.closed.emit()
	await _wait(0.4)


var _doors_seen: Array[int] = []


func _find_card_screen() -> CardPickScreen:
	for child: Node in _scene.get_children():
		if child is CardPickScreen:
			return child as CardPickScreen
	return null


func _find_summary() -> RunSummaryScreen:
	for child: Node in _scene.get_children():
		if child is RunSummaryScreen:
			return child as RunSummaryScreen
	return null


func test_full_run_floor_1_to_10() -> void:
	_scene = RUN_SCENE.instantiate() as RunScene
	get_tree().root.add_child(_scene)
	await wait_physics_frames(3)
	assert_true(SaveManager.has_run(), "autosave at floor 1 start")
	var biome: BiomeData = GameState.biome
	for floor_number: int in range(1, biome.floor_count + 1):
		assert_eq(_scene.run.floor_number, floor_number)
		assert_not_null(_scene.layout)
		await _kill_all()
		await wait_physics_frames(2)
		if floor_number == biome.boss_floor:
			break
		assert_eq(_scene._enemies_left, 0, "floor %d cleared" % floor_number)
		if floor_number == biome.miniboss_floor:
			await _wait(1.2)
		assert_true(_scene.portal.is_open, "portal open on floor %d" % floor_number)
		_scene.player.global_position = _scene.portal.global_position + Vector2(0, -100)
		await _wait(0.8)
		var screen: CardPickScreen = _find_card_screen()
		assert_not_null(screen, "card screen after floor %d" % floor_number)
		if screen == null:
			return
		assert_true(get_tree().paused)
		assert_eq(screen._offer.size(), 3)
		screen._choose(screen._offer[0], screen._cards[0])
		await _pass_door(floor_number)
		assert_false(get_tree().paused)
	assert_eq(_scene.run.card_order.size() > 0, true)
	assert_true(_scene.run.kills > 0)
	# Boss died above: hitstop + slowmo + victory delay, then the summary.
	await _wait(4.0)
	var summary: RunSummaryScreen = _find_summary()
	assert_not_null(summary, "victory summary shown")
	if summary:
		assert_true(summary.victory)
	assert_false(SaveManager.has_run(), "finished run is cleared")
	assert_false(_doors_seen.is_empty(), "door choice offered between floors")
	if summary:
		assert_true(int(summary.rewards.get("xp", 0)) > 0, "a run pays account XP")


func test_resume_restarts_same_floor() -> void:
	_scene = RUN_SCENE.instantiate() as RunScene
	get_tree().root.add_child(_scene)
	await wait_physics_frames(2)
	_scene.debug_goto_floor(3)
	await wait_physics_frames(2)
	var height: float = _scene.layout.height
	var spawns: int = _scene.layout.spawns.size()
	var run_seed: int = _scene.run.run_seed
	_scene.free()
	var saved: RunState = SaveManager.load_run()
	assert_not_null(saved)
	assert_eq(saved.floor_number, 3)
	assert_eq(saved.run_seed, run_seed)
	GameState.resume_run(saved)
	_scene = RUN_SCENE.instantiate() as RunScene
	get_tree().root.add_child(_scene)
	await wait_physics_frames(2)
	assert_eq(_scene.run.floor_number, 3)
	assert_eq(_scene.layout.height, height)
	assert_eq(_scene.layout.spawns.size(), spawns)


func test_death_shows_defeat_summary() -> void:
	GameState.debug_god_mode = false
	_scene = RUN_SCENE.instantiate() as RunScene
	get_tree().root.add_child(_scene)
	await wait_physics_frames(2)
	var runs_before: int = GameState.profile.runs
	_scene.player.take_damage(1.0e9, _scene.player.global_position)
	await _wait(2.0)
	assert_eq(GameState.profile.runs, runs_before + 1, "a lost run is recorded in the profile")
	var summary: RunSummaryScreen = _find_summary()
	assert_not_null(summary)
	if summary:
		assert_false(summary.victory)
	assert_false(SaveManager.has_run())
