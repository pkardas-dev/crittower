extends GutTest
## Stage 4: profile, account level, talents, equipment, forge, bestiary,
## save migration, and "10 lost runs make the hero noticeably stronger".

var _saved_profile: Profile


func before_each() -> void:
	_saved_profile = GameState.profile
	GameState.profile = Profile.new()


func after_each() -> void:
	GameState.profile = _saved_profile


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_account_level_curve() -> void:
	var meta: MetaConfig = GameState.meta
	assert_eq(meta.level_for_xp(0), 1)
	var total: int = 0
	for level: int in range(1, 6):
		assert_gt(meta.xp_for_level(level + 1), meta.xp_for_level(level), "each level needs more XP")
		total += meta.xp_for_level(level)
		assert_eq(meta.level_for_xp(total), level + 1)
		assert_eq(meta.level_for_xp(total - 1), level)
	assert_eq(meta.unlock_forge_level, 3, "spec: forge at level 3")
	assert_eq(meta.unlock_talents_level, 5, "spec: talents at level 5")


func test_talents_need_the_node_below_and_apply() -> void:
	var tt: TalentTree = GameState.talent_tree
	var p: Profile = GameState.profile
	p.add_currency("soul_shards", 100)
	var nodes: Array[Dictionary] = tt.tree_nodes("global")
	var first: Dictionary = {}
	var second: Dictionary = {}
	for t: Dictionary in nodes:
		if int(t["branch"]) == 0 and int(t["tier"]) == 0:
			first = t
		if int(t["branch"]) == 0 and int(t["tier"]) == 1:
			second = t
	assert_false(tt.can_buy(second, p), "tier 1 locked before tier 0")
	assert_true(tt.can_buy(first, p))
	p.talents[first["id"]] = 3
	assert_false(tt.can_buy(first, p), "maxed")
	assert_true(tt.can_buy(second, p))
	var knight: ClassData = load("res://data/classes/knight.tres") as ClassData
	var plain: StatBlock = knight.build_stats()
	var boosted: StatBlock = knight.build_stats()
	tt.apply(p, boosted, &"knight")
	assert_almost_eq(boosted.get_value(Stats.DAMAGE), plain.get_value(Stats.DAMAGE) * (1.0 + 0.03 * 3), 0.01)


func test_talent_trees_shape() -> void:
	var tt: TalentTree = GameState.talent_tree
	for tree: String in ["global", "knight", "ranger", "mage"]:
		var nodes: Array[Dictionary] = tt.tree_nodes(tree)
		assert_eq(nodes.size(), 27, "%s: 3 branches × 9 nodes" % tree)
		var keystones: int = 0
		for t: Dictionary in nodes:
			if str(t["grant_card"]) != "":
				keystones += 1
				assert_not_null(GameState.upgrade_pool.find(StringName(str(t["grant_card"]))), "keystone card %s" % t["grant_card"])
		assert_eq(keystones, 3)


func test_keystone_grants_starting_card() -> void:
	var p: Profile = GameState.profile
	p.talents["knight_1_key"] = 1
	var run: RunState = GameState.new_run(&"knight")
	assert_eq(run.level_of(&"soul_harvest"), 1)
	GameState.current_run = null


func test_item_roll_is_deterministic_and_sized_by_rarity() -> void:
	var cat: ItemCatalog = GameState.items
	var meta: MetaConfig = GameState.meta
	var a: Dictionary = ItemGenerator.roll(cat, meta, meta.drop_weights_boss, _rng(7))
	var b: Dictionary = ItemGenerator.roll(cat, meta, meta.drop_weights_boss, _rng(7))
	assert_eq(JSON.stringify(a), JSON.stringify(b))
	for rarity: int in range(cat.rarity_names.size()):
		var w := PackedFloat32Array([0, 0, 0, 0, 0, 0])
		w[rarity] = 1.0
		for i: int in range(20):
			var item: Dictionary = ItemGenerator.roll(cat, meta, w, _rng(i * 13 + rarity))
			assert_eq(int(item["rarity"]), rarity)
			assert_eq((item["affixes"] as Array).size(), cat.affix_counts[rarity])
			assert_false(ItemGenerator.display_name(item, cat).is_empty())


func test_equipment_and_set_bonuses_apply() -> void:
	var cat: ItemCatalog = GameState.items
	var p: Profile = GameState.profile
	var slots: Array[String] = ["weapon", "helmet", "armor", "boots"]
	for slot: String in slots:
		var item: Dictionary = {"uid": 0, "base": cat.bases_for_slot(slot)[0]["id"], "slot": slot, "rarity": 3,
			"level": 0, "affixes": [] as Array[Dictionary], "set": "dragon", "unique": ""}
		p.equipped[slot] = int(p.add_item(item)["uid"])
	var rows: Array[Dictionary] = ItemGenerator.set_bonus_rows(p.equipped_items(), cat)
	assert_eq(rows.size(), 3, "2-piece (1 row) + 4-piece (2 rows)")
	var knight: ClassData = load("res://data/classes/knight.tres") as ClassData
	var stats: StatBlock = knight.build_stats()
	GameState.apply_meta_bonuses(stats, &"knight")
	assert_gt(stats.get_value(Stats.CRIT_CHANCE), knight.crit_chance + 0.19, "4-piece crit bonus")
	assert_gt(float(GameState.meta_specials().get(&"fire", 0.0)), 0.0, "4-piece fire effect")
	p.equipped.erase("boots")
	assert_eq(ItemGenerator.set_bonus_rows(p.equipped_items(), cat).size(), 1, "3 pieces: only the 2-piece bonus")


func test_forge_upgrade_merge_reroll() -> void:
	var cat: ItemCatalog = GameState.items
	var meta: MetaConfig = GameState.meta
	var p: Profile = GameState.profile
	p.add_currency("gold", 100000)
	p.add_currency("ore", 1000)
	p.add_currency("essence", 100)
	var w := PackedFloat32Array([0, 1, 0, 0, 0, 0])
	var item: Dictionary = p.add_item(ItemGenerator.roll(cat, meta, w, _rng(1), "ring"))
	var before: float = ItemGenerator.value_mult(item, cat, meta)
	assert_true(ForgePanel.upgrade(item, p, meta))
	assert_eq(int(item["level"]), 1)
	assert_gt(ItemGenerator.value_mult(item, cat, meta), before)
	# Merge needs two more of the same base and rarity.
	assert_true(ForgePanel.merge(item, p, cat, meta, _rng(2)).is_empty(), "no partners yet")
	for i: int in range(2):
		var twin: Dictionary = ItemGenerator.roll(cat, meta, w, _rng(10 + i), "ring")
		twin["base"] = item["base"]
		twin["unique"] = ""
		p.add_item(twin)
	var count: int = p.items.size()
	var made: Dictionary = ForgePanel.merge(item, p, cat, meta, _rng(3))
	assert_false(made.is_empty())
	assert_eq(int(made["rarity"]), 2, "3 → 1 one rarity higher")
	assert_eq(int(made["level"]), 1, "keeps the forge level")
	assert_eq(p.items.size(), count - 2)
	var affixes: Array = made["affixes"]
	var kept: Dictionary = (affixes[1] as Dictionary).duplicate()
	ItemGenerator.reroll_one(made, 0, cat, _rng(99))
	assert_eq(JSON.stringify(made["affixes"][1]), JSON.stringify(kept), "reroll changes only the chosen affix")


func test_bestiary_bonus_thresholds() -> void:
	var meta: MetaConfig = GameState.meta
	var p: Profile = GameState.profile
	assert_eq(GameState.bestiary_mult(&"goblin_warrior"), 1.0)
	p.bestiary["goblin_warrior"] = meta.bestiary_thresholds[0]
	assert_almost_eq(GameState.bestiary_mult(&"goblin_warrior"), 1.0 + meta.bestiary_bonus, 0.0001)
	p.bestiary["goblin_warrior"] = meta.bestiary_thresholds[meta.bestiary_thresholds.size() - 1]
	assert_almost_eq(GameState.bestiary_mult(&"goblin_warrior"), 1.0 + meta.bestiary_bonus * meta.bestiary_thresholds.size(), 0.0001)
	for id: String in ["goblin_warrior", "goblin_archer", "goblin_bomber", "cave_bat", "goblin_shaman", "goblin_king"]:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_false(data.lore.is_empty(), "%s has a bestiary entry" % id)


func test_profile_json_roundtrip() -> void:
	var p: Profile = GameState.profile
	p.add_currency("gold", 123)
	p.xp = 4567
	p.talents["global_0_0"] = 2
	var item: Dictionary = p.add_item(ItemGenerator.roll(GameState.items, GameState.meta, GameState.meta.drop_weights_boss, _rng(4)))
	p.equipped[str(item["slot"])] = int(item["uid"])
	p.bestiary["cave_bat"] = 12
	p.evolutions.append("aegis")
	var parsed: Variant = JSON.parse_string(JSON.stringify(p.to_dict()))
	var q: Profile = Profile.from_dict(parsed as Dictionary)
	assert_eq(q.get_currency("gold"), 123)
	assert_eq(q.xp, 4567)
	assert_eq(q.talent_rank("global_0_0"), 2)
	assert_eq(q.equipped_items().size(), 1)
	assert_eq(JSON.stringify(q.items[0]), JSON.stringify(p.items[0]))
	assert_eq(int(q.bestiary["cave_bat"]), 12)
	assert_true(q.evolutions.has("aegis"))


func test_migration_from_v1_run_and_profile() -> void:
	# A 0.2.0 run save: no class, no doors.
	var old_run: Dictionary = {"version": 1, "run_seed": 42, "rng_state": 7, "floor_number": 4, "gold": 30,
		"card_levels": {"echo": 2}, "card_order": ["echo"], "kills": 9}
	var run_d: Dictionary = SaveManager.migrate(old_run)
	assert_eq(int(run_d["version"]), SaveManager.SAVE_VERSION)
	var run: RunState = RunState.from_dict(run_d)
	assert_eq(run.class_id, &"knight")
	assert_eq(run.floor_number, 4)
	assert_eq(run.level_of(&"echo"), 2)
	assert_eq(run.next_door, DoorType.FIGHT)
	# An early profile with flat currencies.
	var old_profile: Dictionary = {"version": 1, "gold": 250, "gems": 3, "xp": 10}
	var prof_d: Dictionary = SaveManager.migrate(old_profile)
	var p: Profile = Profile.from_dict(prof_d)
	assert_eq(p.get_currency("gold"), 250)
	assert_eq(p.get_currency("gems"), 3)
	assert_eq(p.xp, 10)


func test_run_rewards_pay_even_when_lost() -> void:
	var run := RunState.new()
	run.floor_number = 4
	run.kills = 20
	run.gold = 55
	run.record_kill(&"goblin_warrior", true)
	var rewards: Dictionary = RunRewards.compute(run, GameState.biome, GameState.meta, GameState.items, _rng(1))
	assert_gt(int(rewards["xp"]), 0)
	assert_gt(int(rewards["soul_shards"]), 0)
	assert_eq(int(rewards["gold"]), 55)
	assert_gt((rewards["items"] as Array).size(), 0)
	RunRewards.apply(rewards, run, GameState.profile)
	assert_eq(GameState.profile.runs, 1)
	assert_eq(int(GameState.profile.bestiary["goblin_warrior"]), 1)


## Rough damage per second and survivability of a hero with the meta bonuses.
func _power(class_id: StringName) -> Vector2:
	var data: ClassData = load("res://data/classes/%s.tres" % class_id) as ClassData
	var s: StatBlock = data.build_stats()
	GameState.apply_meta_bonuses(s, class_id)
	var crit: float = minf(s.get_value(Stats.CRIT_CHANCE), 1.0)
	var dps: float = s.get_value(Stats.DAMAGE) * s.get_value(Stats.ATTACK_SPEED) * (1.0 + crit * (s.get_value(Stats.CRIT_DAMAGE) - 1.0))
	var armor: float = DamageCalculator.armor_reduction(s.get_value(Stats.ARMOR), GameState.crit.armor_constant)
	return Vector2(dps, s.get_value(Stats.MAX_HP) / (1.0 - armor))


## Spends like a player would: cheapest talents first, best item per slot.
func _spend(p: Profile, class_id: StringName) -> void:
	var tt: TalentTree = GameState.talent_tree
	var bought: bool = GameState.account_level() >= GameState.meta.unlock_talents_level
	while bought:
		bought = false
		var best: Dictionary = {}
		for t: Dictionary in tt.talents:
			if (t["tree"] == "global" or t["tree"] == String(class_id)) and tt.can_buy(t, p):
				if best.is_empty() or TalentTree.cost(t, p.talent_rank(t["id"])) < TalentTree.cost(best, p.talent_rank(best["id"])):
					best = t
		if not best.is_empty() and p.spend({"soul_shards": TalentTree.cost(best, p.talent_rank(best["id"]))}):
			p.talents[best["id"]] = p.talent_rank(best["id"]) + 1
			bought = true
	for item: Dictionary in p.items:
		var slot: String = str(item["slot"])
		var current: Dictionary = p.find_item(int(p.equipped.get(slot, -1)))
		if current.is_empty() or int(item["rarity"]) > int(current["rarity"]):
			p.equipped[slot] = int(item["uid"])


func test_ten_lost_runs_make_the_hero_noticeably_stronger() -> void:
	var start: Vector2 = _power(&"knight")
	var rng: RandomNumberGenerator = _rng(2024)
	for i: int in range(10):
		# A weak, losing run: dies on floor 3–5.
		var run := RunState.new()
		run.class_id = &"knight"
		run.floor_number = 3 + i % 3
		run.gold = 40 + 10 * i
		for k: int in range(8 + 3 * run.floor_number):
			run.record_kill(&"goblin_warrior" if k % 2 == 0 else &"goblin_archer", k == 0)
		var rewards: Dictionary = RunRewards.compute(run, GameState.biome, GameState.meta, GameState.items, rng)
		RunRewards.apply(rewards, run, GameState.profile)
		_spend(GameState.profile, &"knight")
	var after: Vector2 = _power(&"knight")
	gut.p("10 lost runs: DPS %.1f → %.1f, effective HP %.1f → %.1f, level %d" % [start.x, after.x, start.y, after.y, GameState.account_level()])
	assert_gte(GameState.account_level(), GameState.meta.unlock_talents_level, "talents unlocked within 10 runs")
	assert_gt(after.x, start.x * 1.25, "≥25% more damage per second")
	assert_gt(after.y, start.y * 1.15, "≥15% more effective HP")
	assert_gt(GameState.bestiary_mult(&"goblin_warrior"), 1.0, "bestiary bonus earned")
