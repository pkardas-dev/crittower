extends GutTest
## Recorded sounds and music load, and every id the game plays exists.

const USED: Array[StringName] = [&"swing", &"hit", &"crit", &"mega", &"ultra", &"godlike", &"overkill", &"coin",
	&"jump", &"hurt", &"enemy_die", &"shoot", &"shoot_orb", &"telegraph", &"boom", &"roar", &"card_flip", &"pick",
	&"legendary", &"portal", &"victory", &"defeat", &"click"]


func test_bank_files_load() -> void:
	var bank: SoundBank = load(AudioManager.BANK_PATH) as SoundBank
	assert_not_null(bank)
	for key: Variant in bank.sounds:
		var def: Dictionary = bank.sounds[key]
		assert_gt((def["files"] as Array).size(), 0, str(key))
		for path: Variant in def["files"]:
			assert_not_null(load(str(path)) as AudioStream, str(path))
		for layer: Variant in def.get("layers", []):
			assert_true(bank.sounds.has(layer), "%s layer %s" % [key, layer])
	for key: Variant in bank.music:
		assert_not_null(load(str((bank.music[key] as Dictionary)["file"])) as AudioStream, str(key))
	assert_true(bank.music.has(GameState.biome.music_hint), "biome music")
	assert_true(bank.music.has("boss"))


func test_every_used_sound_exists() -> void:
	for id: StringName in USED:
		assert_true(AudioManager.has_sound(id), String(id))
	assert_true(AudioManager.is_recorded(&"crit"), "crit is a recorded, layered sound")


func test_music_switches() -> void:
	AudioManager.play_music(&"boss")
	assert_eq(AudioManager.current_music(), &"boss")
	AudioManager.stop_music()
	assert_eq(AudioManager.current_music(), &"")
