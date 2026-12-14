extends GutTest

var _crit: CritConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	_crit = CritConfig.new()
	_crit.max_tier = 4
	_crit.tier_step_multiplier = 1.5
	_crit.armor_constant = 100.0
	_rng = RandomNumberGenerator.new()
	_rng.seed = 12345


func _attacker(damage: float, crit_chance: float, crit_damage: float = 2.0) -> StatBlock:
	var s := StatBlock.new()
	s.set_base(Stats.DAMAGE, damage)
	s.set_base(Stats.CRIT_CHANCE, crit_chance)
	s.set_base(Stats.CRIT_DAMAGE, crit_damage)
	return s


func test_no_crit_at_zero_chance() -> void:
	for i: int in range(200):
		assert_eq(DamageCalculator.roll_tier(0.0, 4, _rng), 0)


func test_always_crit_at_100_percent() -> void:
	for i: int in range(200):
		assert_eq(DamageCalculator.roll_tier(1.0, 4, _rng), 1)


func test_overcrit_350_gives_ultra_or_godlike() -> void:
	var seen: Dictionary[int, bool] = {}
	for i: int in range(500):
		var t: int = DamageCalculator.roll_tier(3.5, 4, _rng)
		assert_true(t == 3 or t == 4, "tier %d out of range" % t)
		seen[t] = true
	assert_true(seen.has(3) and seen.has(4), "both ULTRA and GODLIKE should appear")


func test_overcrit_150_gives_crit_or_mega() -> void:
	var seen: Dictionary[int, bool] = {}
	for i: int in range(500):
		var t: int = DamageCalculator.roll_tier(1.5, 4, _rng)
		assert_true(t == 1 or t == 2)
		seen[t] = true
	assert_eq(seen.size(), 2)


func test_tier_is_capped_by_max_tier() -> void:
	assert_eq(DamageCalculator.roll_tier(9.0, 4, _rng), 4)
	assert_eq(DamageCalculator.roll_tier(9.0, 2, _rng), 2)


func test_weak_point_always_crits_and_adds_tier_chance() -> void:
	for i: int in range(200):
		var t: int = DamageCalculator.roll_tier(0.0, 4, _rng, true)
		assert_eq(t, 1)
	for i: int in range(200):
		var t: int = DamageCalculator.roll_tier(1.0, 4, _rng, true)
		assert_eq(t, 2)


func test_tier_multipliers() -> void:
	assert_almost_eq(DamageCalculator.tier_multiplier(0, 2.0, 1.5), 1.0, 0.0001)
	assert_almost_eq(DamageCalculator.tier_multiplier(1, 2.0, 1.5), 2.0, 0.0001)
	assert_almost_eq(DamageCalculator.tier_multiplier(2, 2.0, 1.5), 3.0, 0.0001)
	assert_almost_eq(DamageCalculator.tier_multiplier(3, 2.0, 1.5), 4.5, 0.0001)
	assert_almost_eq(DamageCalculator.tier_multiplier(4, 2.0, 1.5), 6.75, 0.0001)


func test_armor_reduction() -> void:
	assert_almost_eq(DamageCalculator.armor_reduction(0.0, 100.0), 0.0, 0.0001)
	assert_almost_eq(DamageCalculator.armor_reduction(100.0, 100.0), 0.5, 0.0001)
	assert_almost_eq(DamageCalculator.armor_reduction(300.0, 100.0), 0.75, 0.0001)


func test_compute_full_formula() -> void:
	var a := _attacker(12.0, 1.0, 2.0)  # always CRIT
	var r: DamageResult = DamageCalculator.compute(a, 100.0, _crit, _rng, false, 1.5, 1.0, 2.0)
	# 12 * 1.5 * 2.0 (vs type) * 2.0 (crit) * 0.5 (armor) = 36
	assert_eq(r.tier, 1)
	assert_almost_eq(r.amount, 36.0, 0.001)


func test_compute_is_deterministic_for_seed() -> void:
	var a := _attacker(10.0, 0.5)
	var rng1 := RandomNumberGenerator.new()
	rng1.seed = 99
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 99
	for i: int in range(50):
		var r1: DamageResult = DamageCalculator.compute(a, 0.0, _crit, rng1)
		var r2: DamageResult = DamageCalculator.compute(a, 0.0, _crit, rng2)
		assert_eq(r1.tier, r2.tier)
		assert_eq(r1.amount, r2.amount)
