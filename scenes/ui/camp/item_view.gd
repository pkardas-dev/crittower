class_name ItemView
extends RefCounted
## Shared item widgets for the inventory and the forge.


static func rarity_color(item: Dictionary) -> Color:
	return GameState.items.rarity_colors[clampi(int(item["rarity"]), 0, GameState.items.rarity_colors.size() - 1)]


## A full-width row button: glyph, name, slot and first effects.
static func row(item: Dictionary, width: float, equipped: bool) -> Button:
	var cat: ItemCatalog = GameState.items
	var color: Color = rarity_color(item)
	var b := UiKit.button("", Vector2(width, 128), 30, Color(0.16, 0.14, 0.22) if not equipped else Color(0.18, 0.3, 0.2))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 18
	h.offset_right = -18
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override(&"separation", 18)
	b.add_child(h)
	var g := UiKit.label(ItemGenerator.glyph(item, cat), 64, color, 8)
	g.custom_minimum_size = Vector2(80, 0)
	g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(g)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UiKit.label(ItemGenerator.display_name(item, cat) + ("  ✔" if equipped else ""), 36, color, 6))
	var rows: Array[Dictionary] = ItemGenerator.effects(item, cat, GameState.meta)
	var first: PackedStringArray = []
	for i: int in range(mini(rows.size(), 2)):
		first.append(ItemGenerator.row_text(rows[i]))
	v.add_child(UiKit.label("%s · %s" % [ItemCatalog.SLOT_NAMES.get(str(item["slot"]), ""), ", ".join(first)], 26, Color(0.85, 0.85, 0.9), 4))
	return b


## Detail block: every effect line plus set and unique texts.
static func details(item: Dictionary, width: float) -> VBoxContainer:
	var cat: ItemCatalog = GameState.items
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 6)
	v.add_child(UiKit.label("%s  %s" % [ItemGenerator.glyph(item, cat), ItemGenerator.display_name(item, cat)], 44, rarity_color(item), 8))
	v.add_child(UiKit.label("%s · %s · poziom %d/%d" % [cat.rarity_names[int(item["rarity"])], ItemCatalog.SLOT_NAMES.get(str(item["slot"]), ""), int(item["level"]), GameState.meta.max_item_level], 28, Color(0.8, 0.8, 0.85), 4))
	for r: Dictionary in ItemGenerator.effects(item, cat, GameState.meta):
		v.add_child(CampPanel.wrap_label("• " + ItemGenerator.row_text(r), 32, Color.WHITE, width))
	if str(item["unique"]) != "":
		v.add_child(CampPanel.wrap_label("★ " + str(cat.unique(item["unique"]).get("text", "")), 30, Color(1.0, 0.8, 0.3), width))
	if str(item["set"]) != "":
		var s: Dictionary = cat.set_data(item["set"])
		var count: int = int(ItemGenerator.set_counts(GameState.profile.equipped_items()).get(item["set"], 0))
		var col := Color.html(str(s.get("color", "#ffffff")))
		v.add_child(UiKit.label("Zestaw: %s (%d/4 założone)" % [s.get("name", ""), count], 30, col, 5))
		v.add_child(CampPanel.wrap_label("2 części: " + str(s.get("text2", "")), 28, col if count >= 2 else Color(0.6, 0.6, 0.65), width))
		v.add_child(CampPanel.wrap_label("4 części: " + str(s.get("text4", "")), 28, col if count >= 4 else Color(0.6, 0.6, 0.65), width))
	return v
