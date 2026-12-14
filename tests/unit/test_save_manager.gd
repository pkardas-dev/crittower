extends GutTest

const PATH: String = "user://test_save.json"


func after_each() -> void:
	SaveManager.delete(PATH)


func test_roundtrip() -> void:
	assert_true(SaveManager.save_json(PATH, {"a": 1, "b": "x"}))
	var d: Dictionary = SaveManager.load_json(PATH)
	assert_eq(int(d["a"]), 1)
	assert_eq(d["b"], "x")
	assert_eq(int(d["version"]), SaveManager.SAVE_VERSION)


func test_backup_used_when_main_corrupted() -> void:
	SaveManager.save_json(PATH, {"n": 1})
	SaveManager.save_json(PATH, {"n": 2})
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{broken json")
	f.close()
	var d: Dictionary = SaveManager.load_json(PATH)
	assert_eq(int(d["n"]), 1, "should fall back to the previous save (.bak)")


func test_no_temp_file_left() -> void:
	SaveManager.save_json(PATH, {"n": 1})
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


func test_migration_from_v0() -> void:
	var old: Dictionary = {"coins": 77, "floor_number": 3}
	var d: Dictionary = SaveManager.migrate(old)
	assert_eq(int(d["version"]), SaveManager.SAVE_VERSION)
	assert_eq(int(d["gold"]), 77)
	assert_false(d.has("coins"))


func test_run_state_roundtrip_keeps_64bit_values() -> void:
	var run := RunState.new()
	run.run_seed = 9_007_199_254_740_993  # > 2^53
	run.rng_state = -1234567890123456789
	run.floor_number = 7
	run.gold = 321
	run.hp = 55.5
	run.add_card(&"echo")
	run.add_card(&"echo")
	run.add_card(&"iron_skin")
	run.biggest_hit = 4.7e6
	run.biggest_hit_tier = 3
	SaveManager.save_json(PATH, run.to_dict())
	var back: RunState = RunState.from_dict(SaveManager.load_json(PATH))
	assert_eq(back.run_seed, run.run_seed)
	assert_eq(back.rng_state, run.rng_state)
	assert_eq(back.floor_number, 7)
	assert_eq(back.gold, 321)
	assert_almost_eq(back.hp, 55.5, 0.001)
	assert_eq(back.level_of(&"echo"), 2)
	assert_eq(back.card_order, run.card_order)
	assert_almost_eq(back.biggest_hit, 4.7e6, 1.0)
	assert_eq(back.biggest_hit_tier, 3)
