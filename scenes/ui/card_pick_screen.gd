class_name CardPickScreen
extends CanvasLayer
## "Choose 1 of 3" upgrade screen (spec §6). Runs while the game is paused.
## Cards flip in one by one; legendaries glow gold; reroll is free once per run.

signal card_chosen(card: UpgradeData)

const CARD_SIZE: Vector2 = Vector2(320, 560)

var run: RunState
var pool: UpgradePool
var luck: float = 0.0
## Treasure chests offer only this rarity and up.
var min_rarity: int = 0
var title_text: String = "Wybierz ulepszenie"
var _row: HBoxContainer
var _reroll: Button
var _cards: Array[Control] = []
var _offer: Array[UpgradeData] = []
var _t: float = 0.0
var _locked: bool = false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := UiKit.full_rect_control()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 40)
	box.custom_minimum_size = Vector2(1040, 0)
	box.position = Vector2(-520, -480)
	root.add_child(box)
	var title := UiKit.label(title_text, 64, UiKit.GOLD, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 18)
	box.add_child(_row)
	_reroll = UiKit.button("", Vector2(560, 110), 40, Color(0.45, 0.35, 0.6))
	_reroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll.pressed.connect(_on_reroll)
	box.add_child(_reroll)
	_deal(_roll())


func _roll() -> Array[UpgradeData]:
	return CardPicker.offer(pool, run.card_levels, luck, GameState.run_rng, -1, run.class_id, min_rarity)


func _reroll_cost() -> int:
	if run.free_rerolls > 0:
		return 0
	return GameState.config.reroll_gold_cost + GameState.config.reroll_cost_growth * run.paid_rerolls


func _update_reroll() -> void:
	var cost: int = _reroll_cost()
	_reroll.text = "Przelosuj (darmowe)" if cost == 0 else "Przelosuj (● %d)" % cost
	_reroll.disabled = cost > GameState.run_gold


func _on_reroll() -> void:
	if _locked:
		return
	var cost: int = _reroll_cost()
	if cost == 0:
		run.free_rerolls -= 1
	elif GameState.spend_gold(cost):
		run.paid_rerolls += 1
	else:
		return
	AudioManager.play(&"card_flip", 0.8)
	_deal(_roll())


func _deal(offer: Array[UpgradeData]) -> void:
	_offer = offer
	for c: Control in _cards:
		c.queue_free()
	_cards.clear()
	for i: int in range(offer.size()):
		var card: Control = _build_card(offer[i])
		_row.add_child(card)
		_cards.append(card)
		card.scale = Vector2(0.0, 1.0)
		var tween: Tween = card.create_tween()
		tween.tween_interval(0.12 * i)
		tween.tween_callback(func() -> void: AudioManager.play(&"card_flip", 1.0 + 0.1 * i))
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if offer[i].rarity == UpgradeData.Rarity.LEGENDARY or offer[i].is_evolution:
			tween.tween_callback(func() -> void: AudioManager.play(&"legendary"))
	_update_reroll()
	if offer.is_empty():
		card_chosen.emit(null)


func _build_card(card: UpgradeData) -> Control:
	var level: int = run.level_of(card.id) + 1
	var frame: Color = UiKit.CURSED_COLOR if card.cursed else UiKit.RARITY_COLORS[card.rarity]
	if card.is_evolution:
		frame = Color(1.0, 0.9, 0.5)
	var p := UiKit.panel(Color(0.13, 0.11, 0.18, 0.98), frame, 26)
	p.custom_minimum_size = CARD_SIZE
	p.pivot_offset = CARD_SIZE * 0.5
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 14)
	p.add_child(v)
	var rarity_text: String = "PRZEKLĘTA" if card.cursed else UiKit.RARITY_NAMES[card.rarity]
	if card.is_evolution:
		rarity_text = "EWOLUCJA!"
	var rarity := UiKit.label(rarity_text, 26, frame, 6)
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rarity)
	var glyph := UiKit.label(card.glyph, 110, card.color, 12)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(glyph)
	var name_label := UiKit.label(card.display_name, 36, Color.WHITE, 8)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(CARD_SIZE.x - 60, 0)
	v.add_child(name_label)
	var lvl_text: String = "NOWA" if level == 1 else "Poz. %d/%d" % [level, card.max_level]
	if card.is_evolution:
		var names: PackedStringArray = []
		for req: String in card.requires:
			var r: UpgradeData = pool.find(StringName(req))
			names.append(r.display_name if r else req)
		lvl_text = " + ".join(names)
	var lvl := UiKit.label(lvl_text, 28, UiKit.GOLD if level == 1 else Color(0.7, 0.9, 1.0), 6)
	lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lvl)
	var desc := UiKit.label(card.describe(level), 28, Color(0.9, 0.9, 0.95), 4)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(CARD_SIZE.x - 60, 0)
	v.add_child(desc)
	var pick := UiKit.button("WEŹ", Vector2(0, 96), 40, frame.darkened(0.35))
	pick.pressed.connect(func() -> void: _choose(card, p))
	v.add_child(pick)
	p.set_meta(&"legendary", card.rarity == UpgradeData.Rarity.LEGENDARY)
	p.set_meta(&"evolution", card.is_evolution)
	return p


func _choose(card: UpgradeData, node: Control) -> void:
	if _locked:
		return
	_locked = true
	AudioManager.play(&"victory" if card.is_evolution else &"pick")
	if card.is_evolution:
		GameState.discover_evolution(card.id)
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * 1.12, 0.1)
	tween.tween_property(node, "scale", Vector2.ONE, 0.1)
	tween.tween_callback(func() -> void: card_chosen.emit(card))


func _process(delta: float) -> void:
	_t += delta
	for c: Control in _cards:
		if c.get_meta(&"evolution", false):
			c.modulate = Color.from_hsv(fmod(_t * 0.5, 1.0), 0.35, 1.3)
		elif c.get_meta(&"legendary", false):
			c.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.4, 1.2, 0.6), 0.5 + 0.5 * sin(_t * 6.0))
