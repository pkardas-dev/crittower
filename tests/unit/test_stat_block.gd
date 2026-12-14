extends GutTest


func test_base_only() -> void:
	var s := StatBlock.new()
	s.set_base(Stats.DAMAGE, 10.0)
	assert_almost_eq(s.get_value(Stats.DAMAGE), 10.0, 0.0001)


func test_missing_stat_is_zero() -> void:
	assert_eq(StatBlock.new().get_value(Stats.LUCK), 0.0)


func test_full_formula() -> void:
	var s := StatBlock.new()
	s.set_base(Stats.DAMAGE, 10.0)
	s.add_flat(Stats.DAMAGE, 5.0)
	s.add_percent(Stats.DAMAGE, 0.5)
	s.add_percent(Stats.DAMAGE, 0.5)
	s.add_multiplier(Stats.DAMAGE, 2.0)
	s.add_multiplier(Stats.DAMAGE, 1.5)
	# (10 + 5) * (1 + 1.0) * 3.0 = 90
	assert_almost_eq(s.get_value(Stats.DAMAGE), 90.0, 0.0001)


func test_clear_modifiers_keeps_base() -> void:
	var s := StatBlock.new()
	s.set_base(Stats.ARMOR, 20.0)
	s.add_flat(Stats.ARMOR, 5.0)
	s.clear_modifiers()
	assert_almost_eq(s.get_value(Stats.ARMOR), 20.0, 0.0001)
