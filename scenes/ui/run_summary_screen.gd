class_name RunSummaryScreen
extends CanvasLayer
## End of run: victory or defeat, biggest hit, stats, build — and a big PLAY AGAIN.

signal play_again
signal to_menu

var run: RunState
var pool: UpgradePool
var victory: bool = false
## From RunRewards.compute (empty in tests that skip it).
var rewards: Dictionary = {}


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := UiKit.full_rect_control()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.06, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(960, 0)
	box.position = Vector2(-480, -900)
	box.add_theme_constant_override(&"separation", 26)
	root.add_child(box)

	var title := UiKit.label("ZWYCIĘSTWO!" if victory else "POLEGŁEŚ", 110, UiKit.GOLD if victory else Color(1, 0.35, 0.3), 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var floor_text: String = "Goblin King pokonany!" if victory else "Piętro %d / %d" % [run.floor_number, GameState.biome.floor_count]
	var sub := UiKit.label(floor_text, 48, Color.WHITE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var hit_panel := UiKit.panel(Color(0.15, 0.1, 0.2, 0.95), UiKit.tier_color(run.biggest_hit_tier))
	box.add_child(hit_panel)
	var hit_box := VBoxContainer.new()
	hit_panel.add_child(hit_box)
	var hit_caption := UiKit.label("NAJWIĘKSZE TRAFIENIE", 34, Color(0.85, 0.85, 0.9))
	hit_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hit_box.add_child(hit_caption)
	var hit := UiKit.label(NumberFormatter.format(run.biggest_hit), 100, UiKit.tier_color(run.biggest_hit_tier), 16)
	hit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hit_box.add_child(hit)
	if run.biggest_hit_tier > 0:
		var tier := UiKit.label(GameState.crit.tier_names[run.biggest_hit_tier], 48, UiKit.tier_color(run.biggest_hit_tier), 10)
		tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hit_box.add_child(tier)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 60)
	grid.add_theme_constant_override(&"v_separation", 10)
	box.add_child(grid)
	var minutes: int = int(run.elapsed / 60.0)
	for row: Array in [
		["Zadane obrażenia", NumberFormatter.format(run.total_damage)],
		["Zabójstwa", str(run.kills)],
		["Złoto", NumberFormatter.format(float(run.gold))],
		["Czas", "%d:%02d" % [minutes, int(run.elapsed) % 60]],
	]:
		grid.add_child(UiKit.label(str(row[0]), 40, Color(0.8, 0.8, 0.85), 6))
		grid.add_child(UiKit.label(str(row[1]), 40, Color.WHITE, 6))

	var build_caption := UiKit.label("Build:", 36, Color(0.8, 0.8, 0.85), 6)
	box.add_child(build_caption)
	var build := HFlowContainer.new()
	build.add_theme_constant_override(&"h_separation", 14)
	build.add_theme_constant_override(&"v_separation", 10)
	box.add_child(build)
	for card_id: StringName in run.card_order:
		var card: UpgradeData = pool.find(card_id)
		if card:
			var chip := UiKit.label("%s %s %d" % [card.glyph, card.display_name, run.level_of(card_id)], 30, card.color, 6)
			build.add_child(chip)
	if run.card_order.is_empty():
		build.add_child(UiKit.label("—", 30))

	if not rewards.is_empty():
		var reward_panel := UiKit.panel(Color(0.1, 0.12, 0.1, 0.95), UiKit.GOLD, 20)
		box.add_child(reward_panel)
		var rv := VBoxContainer.new()
		reward_panel.add_child(rv)
		var parts: PackedStringArray = ["+%d XP" % int(rewards["xp"])]
		for c: String in ["gold", "soul_shards", "ore", "essence"]:
			if int(rewards.get(c, 0)) > 0:
				parts.append("%s %d" % [Profile.CURRENCY_GLYPHS[c], int(rewards[c])])
		var line := UiKit.label("Nagrody:  " + "   ".join(parts), 34, UiKit.GOLD, 6)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(line)
		var loot: Array = rewards.get("items", [])
		for i: int in range(mini(loot.size(), 4)):
			var item: Dictionary = loot[i]
			rv.add_child(UiKit.label("%s %s" % [ItemGenerator.glyph(item, GameState.items), ItemGenerator.display_name(item, GameState.items)], 30, GameState.items.rarity_colors[int(item["rarity"])], 6))
		if loot.size() > 4:
			rv.add_child(UiKit.label("…i %d więcej" % (loot.size() - 4), 28, Color(0.85, 0.85, 0.9), 4))

	var again := UiKit.button("GRAJ PONOWNIE", Vector2(960, 170), 64, Color(0.2, 0.6, 0.3))
	again.pressed.connect(func() -> void: play_again.emit())
	box.add_child(again)
	var menu := UiKit.button("Obóz", Vector2(960, 100), 40, Color(0.3, 0.3, 0.4))
	menu.pressed.connect(func() -> void: to_menu.emit())
	box.add_child(menu)
	AudioManager.play(&"victory" if victory else &"defeat")
