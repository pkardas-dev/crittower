class_name ShopScreen
extends CanvasLayer
## Shop between floors: three cards and a heal for run gold.

signal closed

var run: RunState
var pool: UpgradePool
var player: Player
var _list: VBoxContainer
var _gold: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := UiKit.full_rect_control()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.06, 0.03, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(980, 0)
	box.position = Vector2(-490, -700)
	box.add_theme_constant_override(&"separation", 24)
	root.add_child(box)
	var title := UiKit.label("$ Sklep", 72, Color(0.5, 1.0, 0.5), 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_gold = UiKit.label("", 48, UiKit.GOLD, 8)
	_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_gold)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 18)
	box.add_child(_list)
	var cfg: GameConfig = GameState.config
	var price_mult: float = 1.0 + cfg.shop_price_growth * float(run.floor_number)
	for card: UpgradeData in CardPicker.offer(pool, run.card_levels, 0.5, GameState.run_rng, 3, run.class_id):
		var price: int = int(cfg.shop_card_prices[clampi(card.rarity, 0, cfg.shop_card_prices.size() - 1)] * price_mult)
		_add_item("%s %s" % [card.glyph, card.display_name], card.describe(run.level_of(card.id) + 1), price, card.color,
			func() -> void:
				run.add_card(card.id)
				player.apply_run(run, pool))
	var heal_price: int = int(cfg.shop_heal_price * price_mult)
	_add_item("♥ Mikstura", "Leczy %d%% HP." % int(cfg.shop_heal_ratio * 100.0), heal_price, Color(1, 0.4, 0.45),
		func() -> void: player.heal_hp(player.stats.get_value(Stats.MAX_HP) * cfg.shop_heal_ratio))
	var leave := UiKit.button("Wyjdź", Vector2(980, 110), 44, Color(0.3, 0.3, 0.4))
	leave.pressed.connect(func() -> void: closed.emit())
	box.add_child(leave)
	_refresh()


func _add_item(title: String, text: String, price: int, color: Color, effect: Callable) -> void:
	var panel := UiKit.panel(Color(0.12, 0.12, 0.16, 0.98), color, 20)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	panel.add_child(row)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.label(title, 40, color, 8))
	var d := UiKit.label(text, 28, Color(0.9, 0.9, 0.95), 4)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var buy := UiKit.button("● %d" % price, Vector2(230, 110), 40, Color(0.25, 0.5, 0.25))
	buy.set_meta(&"price", price)
	buy.pressed.connect(func() -> void:
		if GameState.spend_gold(price):
			effect.call()
			AudioManager.play(&"coin")
			buy.disabled = true
			buy.set_meta(&"sold", true)
			buy.text = "Kupione"
			_refresh())
	row.add_child(buy)
	_list.add_child(panel)


func _refresh() -> void:
	_gold.text = "● %s" % NumberFormatter.format(float(GameState.run_gold))
	for panel: Node in _list.get_children():
		for b: Node in panel.get_child(0).get_children():
			var button: Button = b as Button
			if button and not button.get_meta(&"sold", false):
				button.disabled = int(button.get_meta(&"price", 0)) > GameState.run_gold
