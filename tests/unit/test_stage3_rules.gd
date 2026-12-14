extends GutTest
## Pure rules of Stage 3: status effects, doors, the card pool.


func _status() -> StatusEffects:
	return StatusEffects.new(load("res://data/config/status.tres") as StatusConfig)


func test_burn_ticks_damage() -> void:
	var s: StatusEffects = _status()
	s.apply(Element.FIRE, 3, 100.0)
	var total: float = 0.0
	for i: int in range(10):
		total += s.tick(0.1, 0.0)[0]
	assert_gt(total, 0.0)


func test_freeze_at_threshold_and_slow_before() -> void:
	var s: StatusEffects = _status()
	s.apply(Element.FROST, 50, 1.0)
	assert_false(s.is_frozen())
	assert_lt(s.speed_mult(), 1.0, "frost stacks slow")
	assert_true(s.apply(Element.FROST, 60, 1.0), "100 stacks freeze")
	assert_true(s.is_frozen())


func test_curse_raises_damage_taken_and_caps() -> void:
	var s: StatusEffects = _status()
	s.apply(Element.CURSE, 50, 1.0)
	var cfg: StatusConfig = s.cfg
	assert_almost_eq(s.damage_taken_mult(), 1.0 + cfg.curse_damage_taken * cfg.curse_max_stacks, 0.001)


func test_bleed_hurts_only_when_moving() -> void:
	var s: StatusEffects = _status()
	s.apply(Element.BLEED, 2, 100.0)
	var still: float = 0.0
	for i: int in range(10):
		still += s.tick(0.1, 0.0)[2]
	assert_eq(still, 0.0)
	var moving: float = 0.0
	for i: int in range(10):
		moving += s.tick(0.1, 40.0)[2]
	assert_gt(moving, 0.0)


func test_door_roll_is_distinct() -> void:
	var rng := RandomNumberGenerator.new()
	for seed_value: int in range(50):
		rng.seed = seed_value
		var doors: PackedInt32Array = DoorType.roll(GameState.config.door_weights, 3, rng)
		assert_eq(doors.size(), 3)
		assert_ne(doors[0], doors[1])
		assert_ne(doors[1], doors[2])
		assert_ne(doors[0], doors[2])


func test_pool_size_and_evolutions() -> void:
	var pool: UpgradePool = GameState.upgrade_pool
	var normal: int = 0
	var evolutions: int = 0
	var cursed: int = 0
	for card: UpgradeData in pool.cards:
		if card.is_evolution:
			evolutions += 1
			for req: String in card.requires:
				assert_not_null(pool.find(StringName(req)), "%s needs existing %s" % [card.id, req])
		else:
			normal += 1
		if card.cursed:
			cursed += 1
	assert_gte(normal, 40, "40+ cards")
	assert_eq(evolutions, 8)
	assert_gte(cursed, 3)


func test_class_restricted_cards() -> void:
	var multishot: UpgradeData = GameState.upgrade_pool.find(&"multishot")
	assert_false(multishot.allows_class(&"knight"))
	assert_true(multishot.allows_class(&"ranger"))
	var rng := RandomNumberGenerator.new()
	for seed_value: int in range(100):
		rng.seed = seed_value
		for card: UpgradeData in CardPicker.offer(GameState.upgrade_pool, {}, 0.0, rng, 3, &"knight"):
			assert_true(card.allows_class(&"knight"), "%s offered to knight" % card.id)


func test_overflow_steps() -> void:
	assert_eq(DamageCalculator.overflow_steps(3.9, 4), 0)
	assert_eq(DamageCalculator.overflow_steps(6.5, 4), 2)
