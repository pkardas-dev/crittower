class_name InventoryPanel
extends CampPanel
## Equipment: six slots on top, the bag below. Tap an item to see every
## line and to equip or take it off. Big rows for small phones.

var _selected: int = -1


func _init() -> void:
	title_text = "Ekwipunek"


func _build_content() -> void:
	var p: Profile = GameState.profile
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	content.add_child(grid)
	for slot: String in ItemCatalog.SLOTS:
		var item: Dictionary = p.find_item(int(p.equipped.get(slot, -1)))
		var color: Color = ItemView.rarity_color(item) if not item.is_empty() else Color(0.4, 0.4, 0.45)
		var b := UiKit.button("", Vector2((WIDTH - 24) / 3.0, 140), 28, Color(0.16, 0.14, 0.22))
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var g := UiKit.label(ItemGenerator.glyph(item, GameState.items) if not item.is_empty() else "—", 54, color, 8)
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(g)
		var n := UiKit.label(ItemCatalog.SLOT_NAMES[slot], 26, Color(0.85, 0.85, 0.9), 4)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		if not item.is_empty():
			var uid: int = int(item["uid"])
			b.pressed.connect(func() -> void:
				_selected = uid
				refresh())
		grid.add_child(b)

	if _selected >= 0:
		var item: Dictionary = p.find_item(_selected)
		if not item.is_empty():
			content.add_child(_detail(item, p))

	var bag: Array[Dictionary] = p.items.duplicate()
	bag.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["rarity"]) != int(b["rarity"]):
			return int(a["rarity"]) > int(b["rarity"])
		return str(a["slot"]) < str(b["slot"]))
	content.add_child(UiKit.label("Plecak (%d)" % bag.size(), 40, Color.WHITE, 6))
	if bag.is_empty():
		content.add_child(wrap_label("Pusto. Przedmioty wypadają z elit, skrzyń i bossów, a każdy run daje coś na koniec.", 30, Color(0.75, 0.75, 0.8), WIDTH))
	for item: Dictionary in bag:
		var uid: int = int(item["uid"])
		var b: Button = ItemView.row(item, WIDTH, p.is_equipped(uid))
		b.pressed.connect(func() -> void:
			_selected = uid
			refresh())
		content.add_child(b)


func _detail(item: Dictionary, p: Profile) -> Control:
	var panel := UiKit.panel(Color(0.12, 0.1, 0.18, 0.99), ItemView.rarity_color(item), 22)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	panel.add_child(v)
	v.add_child(ItemView.details(item, WIDTH - 70))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	v.add_child(row)
	var uid: int = int(item["uid"])
	var slot: String = str(item["slot"])
	if p.is_equipped(uid):
		var off := UiKit.button("Zdejmij", Vector2(300, 110), 40, Color(0.5, 0.3, 0.3))
		off.pressed.connect(func() -> void:
			p.equipped.erase(slot)
			GameState.save_profile()
			refresh())
		row.add_child(off)
	else:
		var on := UiKit.button("Załóż", Vector2(300, 110), 40, Color(0.25, 0.55, 0.3))
		on.pressed.connect(func() -> void:
			p.equipped[slot] = uid
			GameState.save_profile()
			AudioManager.play(&"pick")
			refresh())
		row.add_child(on)
	var close := UiKit.button("Zamknij", Vector2(260, 110), 40, Color(0.3, 0.3, 0.4))
	close.pressed.connect(func() -> void:
		_selected = -1
		refresh())
	row.add_child(close)
	return panel
