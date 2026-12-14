extends GutTest
## The number pool must never grow: 200 labels, reused.


func test_pool_size_is_fixed() -> void:
	var numbers := DamageNumbers.new()
	add_child_autofree(numbers)
	assert_eq(numbers.get_child_count(), DamageNumbers.POOL_SIZE)
	assert_gte(DamageNumbers.POOL_SIZE, 200)
	for i: int in range(350):
		numbers.show_damage(Vector2(i, 0), float(i * 1000), i % 5, i % 7)
	assert_eq(numbers.get_child_count(), DamageNumbers.POOL_SIZE)


func test_sfx_bank_builds() -> void:
	var bank: Dictionary[StringName, AudioStreamWAV] = SfxSynth.build_bank()
	for key: StringName in [&"hit", &"crit", &"mega", &"ultra", &"godlike", &"coin", &"jump"]:
		assert_true(bank.has(key), "missing sound " + key)
		assert_gt(bank[key].data.size(), 0)
