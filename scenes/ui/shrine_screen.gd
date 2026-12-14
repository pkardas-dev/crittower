class_name ShrineScreen
extends CanvasLayer
## Shrine: a plain blessing, or a stronger blessing that comes with a curse.

signal closed

var run: RunState
var pool: UpgradePool
var player: Player
var _blessing: int = 0
var _strong: UpgradeData
var _curse: UpgradeData
var _rare: UpgradeData


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var rng: RandomNumberGenerator = GameState.run_rng
	_blessing = rng.randi_range(0, 2)
	var rares: Array[UpgradeData] = CardPicker.offer(pool, run.card_levels, 0.0, rng, 1, run.class_id, UpgradeData.Rarity.RARE)
	_rare = rares[0] if not rares.is_empty() else null
	if _rare == null and _blessing == 2:
		_blessing = 0
	var strong: Array[UpgradeData] = CardPicker.offer(pool, run.card_levels, 3.0, rng, 1, run.class_id, UpgradeData.Rarity.EPIC)
	_strong = strong[0] if not strong.is_empty() else null
	var curses: Array[UpgradeData] = []
	for c: UpgradeData in pool.cards:
		if c.cursed and run.level_of(c.id) < c.max_level and c.allows_class(run.class_id):
			curses.append(c)
	_curse = curses[rng.randi_range(0, curses.size() - 1)] if not curses.is_empty() else null

	var root := UiKit.full_rect_control()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.0, 0.1, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(960, 0)
	box.position = Vector2(-480, -560)
	box.add_theme_constant_override(&"separation", 34)
	root.add_child(box)
	var title := UiKit.label("✟ Kapliczka", 72, Color(0.85, 0.6, 1.0), 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(_option("Błogosławieństwo", _blessing_text(), Color(0.3, 0.6, 0.4), _take_blessing))
	if _strong and _curse:
		var text: String = "Dostajesz %s, ale też klątwę %s." % [_strong.display_name, _curse.display_name]
		box.add_child(_option("Dar z klątwą", text, Color(0.5, 0.2, 0.6), _take_cursed))
	var leave := UiKit.button("Odejdź", Vector2(960, 100), 40, Color(0.3, 0.3, 0.4))
	leave.pressed.connect(func() -> void: closed.emit())
	box.add_child(leave)


func _blessing_text() -> String:
	match _blessing:
		0:
			return "Leczy %d%% HP." % int(GameState.config.shrine_heal_ratio * 100.0)
		1:
			return "+1 darmowe przelosowanie kart."
	return "Karta: %s." % _rare.display_name


func _option(title: String, text: String, color: Color, action: Callable) -> Control:
	var b := UiKit.button("", Vector2(960, 200), 40, color)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := UiKit.label(title, 46, Color.WHITE, 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := UiKit.label(text, 30, Color(0.95, 0.95, 1.0), 6)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(900, 0)
	v.add_child(d)
	b.pressed.connect(action)
	return b


func _take_blessing() -> void:
	match _blessing:
		0:
			player.heal_hp(player.stats.get_value(Stats.MAX_HP) * GameState.config.shrine_heal_ratio)
		1:
			run.free_rerolls += 1
		2:
			run.add_card(_rare.id)
			player.apply_run(run, pool)
	AudioManager.play(&"pick")
	closed.emit()


func _take_cursed() -> void:
	run.add_card(_strong.id)
	run.add_card(_curse.id)
	player.apply_run(run, pool)
	AudioManager.play(&"legendary")
	closed.emit()
