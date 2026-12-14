extends GutTest
## Stage 3 in the real RunScene: one test per evolution (eligibility and
## effect), the God build's seven-digit hit, elites, and every card at max
## level for every class without errors.

const RUN_SCENE: PackedScene = preload("res://scenes/run/run.tscn")

var _scene: RunScene
var _saved_profile: Dictionary


func before_all() -> void:
	_saved_profile = GameState.profile.to_dict()
	# A clean profile: no talents or equipment skewing the numbers.
	GameState.profile = Profile.new()


func after_all() -> void:
	GameState.profile = Profile.from_dict(_saved_profile)
	GameState.save_profile()


func after_each() -> void:
	GameState.debug_god_mode = false
	GameState.debug_crit_chance = -1.0
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(_scene):
		_scene.free()
	SaveManager.clear_run()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _start(class_id: StringName) -> void:
	SaveManager.clear_run()
	GameState.debug_god_mode = true
	GameState.new_run(class_id)
	_scene = RUN_SCENE.instantiate() as RunScene
	get_tree().root.add_child(_scene)
	await wait_physics_frames(2)
	# Clear the floor so only our own targets are around.
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		node.queue_free()
	await wait_physics_frames(1)


## Gives every card at max level (evolution requirements included).
func _give(ids: Array[StringName]) -> void:
	var pool: UpgradePool = GameState.upgrade_pool
	for id: StringName in ids:
		var card: UpgradeData = pool.find(id)
		assert_not_null(card, "card %s exists" % id)
		while _scene.run.level_of(id) < card.max_level:
			_scene.run.add_card(id)
	_scene.player.apply_run(_scene.run, pool)


## Checks the evolution is offered only once both requirements are maxed,
## then takes it.
func _evolve(evo_id: StringName) -> void:
	var pool: UpgradePool = GameState.upgrade_pool
	var evo: UpgradeData = pool.find(evo_id)
	assert_true(evo.is_evolution)
	var reqs: Array[StringName] = []
	for r: String in evo.requires:
		reqs.append(StringName(r))
	assert_eq(reqs.size(), 2)
	# One requirement one level short: not offered yet.
	var levels: Dictionary = {}
	levels[reqs[0]] = pool.find(reqs[0]).max_level
	levels[reqs[1]] = pool.find(reqs[1]).max_level - 1
	assert_false(_ids(CardPicker.evolutions_ready(pool, levels, _scene.run.class_id)).has(evo_id), "%s locked" % evo_id)
	_give(reqs)
	assert_true(_ids(CardPicker.evolutions_ready(pool, _scene.run.card_levels, _scene.run.class_id)).has(evo_id), "%s ready" % evo_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var offer: Array[UpgradeData] = CardPicker.offer(pool, _scene.run.card_levels, 0.0, rng, 3, _scene.run.class_id)
	assert_eq(offer[0].id, evo_id, "ready evolution takes the first slot")
	_give([evo_id])


func _ids(cards: Array[UpgradeData]) -> Array[StringName]:
	var out: Array[StringName] = []
	for c: UpgradeData in cards:
		out.append(c.id)
	return out


func _enemy(id: StringName, offset: Vector2, hp_mult: float = 1.0, mods: PackedInt32Array = PackedInt32Array()) -> Enemy:
	var data: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
	return _scene._spawn_enemy(data, _scene.player.global_position + offset, hp_mult, 0.0, false, mods)


func _count_shots(kind: int) -> int:
	var shots: PlayerProjectiles = _scene.player.shots
	var n: int = 0
	for i: int in range(shots._active.size()):
		if shots._active[i] == 1 and shots._kind[i] == kind:
			n += 1
	return n


# --- Evolutions ---------------------------------------------------------------

func test_evolution_phoenix_volley() -> void:
	await _start(&"ranger")
	_evolve(&"phoenix_volley")
	var e: Enemy = _enemy(&"goblin_warrior", Vector2(300, -40))
	await wait_physics_frames(1)
	var before: int = _count_shots(PlayerProjectiles.Kind.PHOENIX)
	_scene.player.deal_hit(e, 1000.0)
	assert_false(e.is_alive())
	assert_gt(_count_shots(PlayerProjectiles.Kind.PHOENIX), before, "a kill launches a phoenix")


func test_evolution_thunder_judgement() -> void:
	await _start(&"knight")
	_evolve(&"thunder_judgement")
	GameState.debug_crit_chance = 1.0
	var e: Enemy = _enemy(&"goblin_warrior", Vector2(150, -40), 10000.0)
	await wait_physics_frames(1)
	var hp_before: float = e.hp
	var r: DamageResult = _scene.player.deal_hit(e, 1.0)
	assert_gt(r.tier, 0)
	assert_gt(hp_before - e.hp, r.amount * 1.5, "the crit calls down a lightning bolt on the target")


func test_evolution_blade_storm() -> void:
	await _start(&"knight")
	_give([&"orbiting_swords"])
	var swords: int = _scene.player.companions._swords.size()
	assert_eq(swords, 5)
	_evolve(&"blade_storm")
	assert_eq(_scene.player.companions._swords.size(), swords * 2, "Blade Storm doubles the swords")


func test_evolution_shatter() -> void:
	await _start(&"knight")
	_evolve(&"shatter")
	GameState.debug_crit_chance = 0.0
	var warm: Enemy = _enemy(&"goblin_warrior", Vector2(150, -40), 10000.0)
	var frozen: Enemy = _enemy(&"goblin_warrior", Vector2(180, -40), 10000.0)
	await wait_physics_frames(1)
	assert_eq(_scene.player.deal_hit(warm, 1.0).tier, 0, "no crit chance: plain hit")
	frozen.apply_status(Element.FROST, 500, 1.0)
	assert_true(frozen.status.is_frozen())
	assert_gte(_scene.player.deal_hit(frozen, 1.0).tier, 2, "frozen enemies take at least a MEGA CRIT")


func test_evolution_plague() -> void:
	await _start(&"knight")
	_evolve(&"plague")
	GameState.debug_crit_chance = 0.0
	var victim: Enemy = _enemy(&"goblin_warrior", Vector2(150, -40))
	var near: Enemy = _enemy(&"goblin_warrior", Vector2(200, -40), 10000.0)
	await wait_physics_frames(1)
	_scene.player.deal_hit(victim, 1000.0)
	assert_false(victim.is_alive())
	assert_gte(near.status.poison_stacks, GameState.config.plague_poison_stacks, "corpse explosion spreads poison")


func test_evolution_bloodlust() -> void:
	await _start(&"knight")
	var lifesteal_before: float = 0.0
	_evolve(&"bloodlust")
	lifesteal_before = _scene.player.stats.get_value(Stats.LIFESTEAL)
	assert_gt(lifesteal_before, 0.0)
	_scene.player.hp = 10.0
	_scene.player._pay_blood_pact()
	assert_gt(_scene.player.hp, 10.0, "attacks heal instead of costing HP")


func test_evolution_alpha_pack() -> void:
	await _start(&"knight")
	_give([&"spirit_wolf"])
	assert_eq(_scene.player.companions._wolves.size(), 1)
	_evolve(&"alpha_pack")
	assert_eq(_scene.player.companions._wolves.size(), 3, "a pack of three wolves")


func test_evolution_aegis() -> void:
	await _start(&"knight")
	_give([&"divine_shield"])
	var cd: float = _scene.player._shield_cooldown()
	_evolve(&"aegis")
	assert_almost_eq(_scene.player._shield_cooldown(), cd * 0.5, 0.001, "shield recharges twice as fast")
	GameState.debug_god_mode = false
	var e: Enemy = _enemy(&"goblin_warrior", Vector2(150, -40), 10000.0)
	await wait_physics_frames(1)
	_scene.player._shield_ready = true
	_scene.player._iframes = 0.0
	var hp: float = _scene.player.hp
	var enemy_hp: float = e.hp
	_scene.player.take_damage(10.0, e.global_position)
	assert_eq(_scene.player.hp, hp, "the shield blocks the hit")
	assert_lt(e.hp, enemy_hp, "and releases a damaging nova")


# --- Builds and robustness ----------------------------------------------------

func test_god_build_hits_over_a_million_on_floor_10() -> void:
	await _start(&"knight")
	_scene.debug_goto_floor(10)
	await wait_physics_frames(3)
	_scene.debug_god_build()
	var king: Enemy = null
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if node is BossEnemy:
			king = node as Enemy
	assert_not_null(king, "Goblin King on floor 10")
	if king == null:
		return
	# Coming down on the King's head: weak point.
	_scene.player.global_position = king.global_position + Vector2(0, -king.data.body_size.y)
	var r: DamageResult = _scene.player.deal_hit(king, 1.0)
	assert_gt(r.amount, 1.0e6, "one hit over 1M (got %s)" % NumberFormatter.format(r.amount))
	assert_eq(r.tier, GameState.crit.max_tier)
	assert_gt(r.overflow, 0, "OVERCRIT overflow beyond GODLIKE")


func test_every_card_at_max_level_for_every_class() -> void:
	for class_id: StringName in GameState.CLASS_IDS:
		await _start(class_id)
		var ids: Array[StringName] = []
		for card: UpgradeData in GameState.upgrade_pool.cards:
			if card.allows_class(class_id):
				ids.append(card.id)
		_give(ids)
		var p: Player = _scene.player
		for i: int in range(6):
			var mods := PackedInt32Array([i % EliteMod.COUNT]) if i % 2 == 0 else PackedInt32Array()
			_enemy(&"goblin_warrior" if i % 3 else &"goblin_archer", Vector2(-300 + 120 * i, -60), 3.0, mods)
		await _wait(1.5)
		p.add_ult_charge(1.0)
		assert_true(p.activate_ultimate(), "%s ultimate fires" % class_id)
		await _wait(2.5)
		p.global_position.y -= 600.0
		await _wait(1.0)
		assert_gt(p.hp, 0.0)
		assert_lte(p.shots.active_count(), p.shots._active.size())
		assert_gt(_scene.run.biggest_hit, 0.0, "%s dealt damage" % class_id)
		_scene.free()


func test_elite_modifiers() -> void:
	await _start(&"knight")
	var shielded: Enemy = _enemy(&"goblin_warrior", Vector2(150, -40), 1.0, PackedInt32Array([EliteMod.SHIELDED]))
	var splitter: Enemy = _enemy(&"goblin_warrior", Vector2(-150, -40), 1.0, PackedInt32Array([EliteMod.SPLITTING]))
	await wait_physics_frames(1)
	assert_true(shielded.is_elite())
	assert_gt(shielded.shield_hp, 0.0, "shielded elites start with a shield")
	var count: int = get_tree().get_nodes_in_group(&"enemies").size()
	splitter.debug_kill()
	await wait_physics_frames(1)
	assert_eq(get_tree().get_nodes_in_group(&"enemies").size(), count + GameState.config.elite_split_count, "splitting elite splits")
