class_name EvolutionBookPanel
extends CampPanel
## Księga Ewolucji: discovered evolutions, empty "???" slots for the rest.


func _init() -> void:
	title_text = "Księga Ewolucji"


func _build_content() -> void:
	var pool: UpgradePool = GameState.upgrade_pool
	var found: int = 0
	var total: int = 0
	for card: UpgradeData in pool.cards:
		if not card.is_evolution:
			continue
		total += 1
		var known: bool = GameState.profile.evolutions.has(String(card.id))
		if known:
			found += 1
		var panel := UiKit.panel(Color(0.14, 0.12, 0.2, 0.98), Color(1.0, 0.85, 0.4) if known else Color(0.3, 0.3, 0.35), 22)
		var v := VBoxContainer.new()
		panel.add_child(v)
		if known:
			v.add_child(UiKit.label("✪ " + card.display_name, 44, card.color, 8))
			var names: PackedStringArray = []
			for req: String in card.requires:
				var r: UpgradeData = pool.find(StringName(req))
				names.append(r.display_name if r else req)
			v.add_child(UiKit.label(" + ".join(names) + " (maks. poziom)", 30, UiKit.GOLD, 5))
			v.add_child(wrap_label(card.describe(1), 30, Color(0.9, 0.9, 0.95), WIDTH - 70))
		else:
			v.add_child(UiKit.label("✪ ???", 44, Color(0.5, 0.5, 0.55), 8))
			v.add_child(UiKit.label("??? + ???", 30, Color(0.45, 0.45, 0.5), 5))
		content.add_child(panel)
	content.add_child(UiKit.label("Odkryte: %d / %d" % [found, total], 36, Color.WHITE, 6))
	content.move_child(content.get_child(content.get_child_count() - 1), 0)
