extends GutTest

var _pool: UpgradePool
var _rng: RandomNumberGenerator


func before_each() -> void:
	_pool = load("res://data/upgrades/upgrade_pool.tres") as UpgradePool
	_rng = RandomNumberGenerator.new()
	_rng.seed = 42


func test_pool_has_at_least_15_cards_with_unique_ids() -> void:
	assert_gte(_pool.cards.size(), 15)
	var ids: Dictionary[StringName, bool] = {}
	for c: UpgradeData in _pool.cards:
		assert_false(ids.has(c.id), "duplicate id " + c.id)
		ids[c.id] = true
		assert_gt(c.max_level, 0)


func test_offer_has_no_duplicates() -> void:
	for i: int in range(300):
		var offer: Array[UpgradeData] = CardPicker.offer(_pool, {}, 0.0, _rng)
		assert_eq(offer.size(), 3)
		assert_ne(offer[0], offer[1])
		assert_ne(offer[0], offer[2])
		assert_ne(offer[1], offer[2])


func test_maxed_cards_are_not_offered() -> void:
	var levels: Dictionary = {}
	for c: UpgradeData in _pool.cards:
		levels[c.id] = c.max_level
	levels.erase(&"eagle_eye")
	var offer: Array[UpgradeData] = CardPicker.offer(_pool, levels, 0.0, _rng)
	assert_eq(offer.size(), 1)
	assert_eq(offer[0].id, &"eagle_eye")


func test_rarity_distribution_and_luck() -> void:
	var counts: PackedInt32Array = [0, 0, 0, 0]
	var lucky: PackedInt32Array = [0, 0, 0, 0]
	for i: int in range(3000):
		counts[CardPicker.offer(_pool, {}, 0.0, _rng, 1)[0].rarity] += 1
		lucky[CardPicker.offer(_pool, {}, 10.0, _rng, 1)[0].rarity] += 1
	assert_gt(counts[0], counts[1], "commons should be most frequent")
	assert_gt(counts[1], counts[3], "legendaries should be rarest")
	assert_gt(lucky[3], counts[3], "luck should raise legendary odds")


func test_cards_apply_to_stats() -> void:
	var knight: ClassData = load("res://data/classes/knight.tres") as ClassData
	var run := RunState.new()
	run.add_card(&"sharpened_blade")
	run.add_card(&"sharpened_blade")
	run.add_card(&"glass_cannon")
	var stats: StatBlock = run.build_stats(knight, _pool)
	# 12 * (1 + 0.30) * 2.0
	assert_almost_eq(stats.get_value(Stats.DAMAGE), 12.0 * 1.3 * 2.0, 0.001)
	# Knight passive: +20% max HP; Glass Cannon halves it.
	assert_almost_eq(stats.get_value(Stats.MAX_HP), knight.max_hp * 1.2 * 0.5, 0.001)


func test_special_values() -> void:
	var run := RunState.new()
	assert_eq(run.special(_pool, &"double_jump"), 0.0)
	run.add_card(&"double_jump")
	assert_eq(run.special(_pool, &"double_jump"), 1.0)
	run.add_card(&"echo")
	run.add_card(&"echo")
	assert_almost_eq(run.special(_pool, &"echo"), 20.0, 0.001)


func test_every_card_survives_all_levels() -> void:
	var knight: ClassData = load("res://data/classes/knight.tres") as ClassData
	for c: UpgradeData in _pool.cards:
		var run := RunState.new()
		for l: int in range(c.max_level):
			run.add_card(c.id)
		var stats: StatBlock = run.build_stats(knight, _pool)
		assert_gt(stats.get_value(Stats.MAX_HP), 0.0, c.id)
		assert_false(c.describe(c.max_level).contains("{"), "unfilled placeholder in " + c.id)


func test_descriptions_show_percentages() -> void:
	var pool: UpgradePool = load("res://data/upgrades/upgrade_pool.tres") as UpgradePool
	assert_eq(pool.find(&"eagle_eye").describe(1), "+8% szansy na krytyka")
	assert_eq(pool.find(&"sharpened_blade").describe(2), "+30% obrażeń")
	assert_eq(pool.find(&"vampiric_touch").describe(1), "Leczy 2% zadanych obrażeń")
	for card: UpgradeData in pool.cards:
		assert_false(card.describe(1).contains("{"), "placeholder left in %s" % card.id)
