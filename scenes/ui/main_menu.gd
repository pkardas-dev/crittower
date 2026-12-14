extends Control
## Camp (hub): account level, currencies, start a run (class select),
## continue a saved run, and the meta screens: talents, equipment, forge,
## bestiary, evolution book. Locked features show the level they need.

const RUN_SCENE: String = "res://scenes/run/run.tscn"
const TEST_ROOM: String = "res://scenes/rooms/test_room.tscn"

var _hub: Control
var _panel: CampPanel


func _ready() -> void:
	GameState.mode = GameState.Mode.MENU
	AudioManager.play_music(StringName(GameState.biome.music_hint))
	get_tree().paused = false
	Engine.time_scale = 1.0
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.08, 0.16)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if OS.is_debug_build() and args.has("--dev-rich"):
		_dev_rich_profile()
	_build_hub()
	if OS.is_debug_build():
		for arg: String in args:
			if arg.begins_with("--dev-panel="):
				_open_panel(arg.get_slice("=", 1))


func _build_hub() -> void:
	if _hub:
		_hub.queue_free()
	var p: Profile = GameState.profile
	var meta: MetaConfig = GameState.meta
	var level: int = GameState.account_level()
	_hub = UiKit.full_rect_control()
	add_child(_hub)
	var box := VBoxContainer.new()
	box.position = Vector2(60, Hud.safe_top_inset(self) + 60)
	box.custom_minimum_size = Vector2(960, 0)
	box.add_theme_constant_override(&"separation", 26)
	_hub.add_child(box)
	var title := UiKit.label("CRIT TOWER", 120, UiKit.GOLD, 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var camp := UiKit.label("Obóz u stóp wieży", 40, Color(0.85, 0.85, 0.95), 8)
	camp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(camp)

	var progress: Vector2i = meta.level_progress(p.xp)
	box.add_child(UiKit.label("Poziom konta %d   ·   %d / %d XP" % [level, progress.x, progress.y], 38, Color.WHITE, 6))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(960, 30)
	bar.show_percentage = false
	bar.value = 100.0 * float(progress.x) / maxf(float(progress.y), 1.0)
	box.add_child(bar)
	var parts: PackedStringArray = []
	for c: String in ["gold", "soul_shards", "ore", "essence"]:
		parts.append("%s %s" % [Profile.CURRENCY_GLYPHS[c], NumberFormatter.format(float(p.get_currency(c)))])
	box.add_child(UiKit.label("   ".join(parts), 38, Color(0.95, 0.9, 0.7), 6))

	if SaveManager.has_run():
		var saved: RunState = SaveManager.load_run()
		if saved:
			var cont := UiKit.button("KONTYNUUJ (%s, piętro %d)" % [String(saved.class_id).capitalize(), saved.floor_number], Vector2(960, 150), 46, Color(0.2, 0.55, 0.85))
			cont.pressed.connect(func() -> void:
				GameState.resume_run(saved)
				get_tree().change_scene_to_file(RUN_SCENE))
			box.add_child(cont)
	var play := UiKit.button("WYPRAWA", Vector2(960, 170), 64, Color(0.2, 0.6, 0.3))
	play.pressed.connect(func() -> void: _open_panel("classes"))
	box.add_child(play)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 20)
	grid.add_theme_constant_override(&"v_separation", 20)
	box.add_child(grid)
	_add_feature(grid, "Talenty", "talents", meta.unlock_talents_level, level)
	_add_feature(grid, "Ekwipunek", "inventory", meta.unlock_equipment_level, level)
	_add_feature(grid, "Kuźnia", "forge", meta.unlock_forge_level, level)
	_add_feature(grid, "Bestiariusz", "bestiary", 1, level)
	_add_feature(grid, "Księga Ewolucji", "evolutions", 1, level)
	if OS.is_debug_build():
		var test := UiKit.button("Pokój testowy", Vector2(470, 120), 34, Color(0.35, 0.3, 0.4))
		test.pressed.connect(func() -> void:
			GameState.current_run = null
			get_tree().change_scene_to_file(TEST_ROOM))
		grid.add_child(test)
		var rich := UiKit.button("Debug: +waluty, +XP", Vector2(470, 120), 30, Color(0.35, 0.3, 0.4))
		rich.pressed.connect(func() -> void:
			for c: String in ["gold", "soul_shards", "ore", "essence"]:
				p.add_currency(c, 500)
			p.xp += 2000
			GameState.save_profile()
			_build_hub())
		grid.add_child(rich)
		var sounds := UiKit.button("Debug: test dźwięków", Vector2(470, 120), 30, Color(0.35, 0.3, 0.4))
		sounds.pressed.connect(func() -> void: _open_panel("sounds"))
		grid.add_child(sounds)
	box.add_child(UiKit.label("Runy: %d   ·   Zwycięstwa: %d   ·   Najwyżej: piętro %d" % [p.runs, p.wins, p.best_floor], 30, Color(0.75, 0.75, 0.8), 4))
	var ver := UiKit.label("v" + str(ProjectSettings.get_setting("application/config/version", "")), 30, Color(1, 1, 1, 0.5), 4)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(30, -60)
	_hub.add_child(ver)


## Screenshot helper: a well-progressed profile kept in memory only.
func _dev_rich_profile() -> void:
	var p := Profile.new()
	for c: String in Profile.CURRENCIES:
		p.add_currency(c, 1250)
	p.xp = 4000
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i: int in range(14):
		var item: Dictionary = p.add_item(ItemGenerator.roll(GameState.items, GameState.meta, GameState.meta.drop_weights_boss, rng))
		if not p.equipped.has(str(item["slot"])):
			p.equipped[str(item["slot"])] = int(item["uid"])
	p.bestiary["goblin_warrior"] = 64
	p.bestiary["goblin_archer"] = 12
	p.evolutions.append("aegis")
	p.evolutions.append("phoenix_volley")
	p.talents["global_0_0"] = 3
	p.talents["global_0_1"] = 1
	p.runs = 9
	GameState.profile = p


func _add_feature(grid: GridContainer, text: String, panel_id: String, need: int, level: int) -> void:
	var unlocked: bool = level >= need
	var b := UiKit.button(text if unlocked else "%s 🔒 poz. %d" % [text, need], Vector2(470, 120), 36, Color(0.3, 0.3, 0.5) if unlocked else Color(0.2, 0.2, 0.25))
	b.disabled = not unlocked
	b.pressed.connect(func() -> void: _open_panel(panel_id))
	grid.add_child(b)


func _open_panel(id: String) -> void:
	match id:
		"classes":
			var cs := ClassSelectPanel.new()
			cs.chosen.connect(_start_run)
			_panel = cs
		"talents":
			_panel = TalentPanel.new()
		"inventory":
			_panel = InventoryPanel.new()
		"forge":
			_panel = ForgePanel.new()
		"bestiary":
			_panel = BestiaryPanel.new()
		"evolutions":
			_panel = EvolutionBookPanel.new()
		"sounds":
			_panel = SoundTestPanel.new()
		_:
			return
	_hub.visible = false
	_panel.back.connect(_close_panel)
	add_child(_panel)


func _close_panel() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	_build_hub()


func _start_run(class_id: StringName) -> void:
	SaveManager.clear_run()
	GameState.new_run(class_id)
	get_tree().change_scene_to_file(RUN_SCENE)
