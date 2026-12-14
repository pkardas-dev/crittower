class_name ForgePanel
extends CampPanel
## Forge (spec §8.5): upgrade an item with gold and ore, merge three identical
## items into a higher rarity, reroll one affix with essence.

var _selected: int = -1


func _init() -> void:
	title_text = "Kuźnia"


static func upgrade_cost(item: Dictionary, meta: MetaConfig) -> Dictionary:
	var level: int = int(item["level"])
	return {
		"gold": int(meta.upgrade_gold_base * pow(meta.upgrade_gold_growth, float(level)) * (1.0 + 0.5 * float(item["rarity"]))),
		"ore": meta.upgrade_ore_per_level * (level + 1),
	}


## Other unequipped items with the same base and rarity.
static func merge_partners(item: Dictionary, p: Profile) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for other: Dictionary in p.items:
		if int(other["uid"]) != int(item["uid"]) and other["base"] == item["base"] and int(other["rarity"]) == int(item["rarity"]) \
				and str(other["unique"]) == "" and not p.is_equipped(int(other["uid"])):
			out.append(other)
	return out


## Upgrades in place; false when maxed or unaffordable.
static func upgrade(item: Dictionary, p: Profile, meta: MetaConfig) -> bool:
	if int(item["level"]) >= meta.max_item_level or not p.spend(upgrade_cost(item, meta)):
		return false
	item["level"] = int(item["level"]) + 1
	return true


## Consumes `item` and two partners; returns the new item (or {}).
static func merge(item: Dictionary, p: Profile, catalog: ItemCatalog, meta: MetaConfig, rng: RandomNumberGenerator) -> Dictionary:
	var rarity: int = int(item["rarity"])
	var partners: Array[Dictionary] = merge_partners(item, p)
	if rarity >= catalog.rarity_names.size() - 1 or partners.size() < 2 or str(item["unique"]) != "":
		return {}
	if not p.spend({"gold": meta.merge_gold[clampi(rarity, 0, meta.merge_gold.size() - 1)]}):
		return {}
	var was_equipped: bool = p.is_equipped(int(item["uid"]))
	var level: int = maxi(int(item["level"]), maxi(int(partners[0]["level"]), int(partners[1]["level"])))
	var base_id: String = str(item["base"])
	var slot: String = str(item["slot"])
	var set_id: String = str(item["set"])
	p.remove_item(int(item["uid"]))
	p.remove_item(int(partners[0]["uid"]))
	p.remove_item(int(partners[1]["uid"]))
	var weights := PackedFloat32Array()
	weights.resize(catalog.rarity_names.size())
	weights[rarity + 1] = 1.0
	var made: Dictionary = ItemGenerator.roll(catalog, meta, weights, rng, slot)
	made["base"] = base_id
	made["unique"] = ""
	made["set"] = set_id
	made["level"] = level
	made = p.add_item(made)
	if was_equipped:
		p.equipped[slot] = int(made["uid"])
	return made


func _build_content() -> void:
	var p: Profile = GameState.profile
	var meta: MetaConfig = GameState.meta
	if _selected >= 0 and not p.find_item(_selected).is_empty():
		content.add_child(_actions(p.find_item(_selected), p, meta))
	content.add_child(UiKit.label("Wybierz przedmiot:", 36, Color.WHITE, 6))
	if p.items.is_empty():
		content.add_child(wrap_label("Brak przedmiotów.", 30, Color(0.75, 0.75, 0.8), WIDTH))
	var bag: Array[Dictionary] = p.items.duplicate()
	bag.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rarity"]) > int(b["rarity"]))
	for item: Dictionary in bag:
		var uid: int = int(item["uid"])
		var b: Button = ItemView.row(item, WIDTH, p.is_equipped(uid))
		b.pressed.connect(func() -> void:
			_selected = uid
			refresh())
		content.add_child(b)


func _actions(item: Dictionary, p: Profile, meta: MetaConfig) -> Control:
	var panel := UiKit.panel(Color(0.16, 0.1, 0.08, 0.99), Color(1.0, 0.55, 0.2), 22)
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 12)
	panel.add_child(v)
	v.add_child(ItemView.details(item, WIDTH - 70))
	# Upgrade
	var cost: Dictionary = upgrade_cost(item, meta)
	var maxed: bool = int(item["level"]) >= meta.max_item_level
	var up := UiKit.button("Ulepsz (● %d  ▲ %d)" % [int(cost["gold"]), int(cost["ore"])] if not maxed else "Maks. poziom", Vector2(WIDTH - 70, 110), 38, Color(0.55, 0.35, 0.15))
	up.disabled = maxed or not p.can_afford(cost)
	up.pressed.connect(func() -> void:
		if upgrade(item, p, meta):
			GameState.save_profile()
			AudioManager.play(&"crit")
			refresh())
	v.add_child(up)
	# Merge
	var partners: int = merge_partners(item, p).size()
	var rarity: int = int(item["rarity"])
	var top: bool = rarity >= GameState.items.rarity_names.size() - 1
	var merge_text: String = "Połącz 3 → %s (%d/2 pasujące, ● %d)" % [GameState.items.rarity_names[mini(rarity + 1, GameState.items.rarity_names.size() - 1)], partners, meta.merge_gold[clampi(rarity, 0, meta.merge_gold.size() - 1)]]
	var merge_button := UiKit.button(merge_text if not top else "Najwyższa rzadkość", Vector2(WIDTH - 70, 110), 30, Color(0.35, 0.25, 0.55))
	merge_button.disabled = top or partners < 2 or str(item["unique"]) != "" or p.get_currency("gold") < meta.merge_gold[clampi(rarity, 0, meta.merge_gold.size() - 1)]
	merge_button.pressed.connect(func() -> void:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var made: Dictionary = merge(item, p, GameState.items, meta, rng)
		if not made.is_empty():
			_selected = int(made["uid"])
			GameState.save_profile()
			AudioManager.play(&"legendary")
			refresh())
	v.add_child(merge_button)
	# Reroll affixes
	var affixes: Array = item["affixes"]
	for i: int in range(affixes.size()):
		var index: int = i
		var rr := UiKit.button("Przerzuć afiks %d (✧ %d)" % [i + 1, meta.reroll_essence], Vector2(WIDTH - 70, 96), 32, Color(0.2, 0.4, 0.55))
		rr.disabled = p.get_currency("essence") < meta.reroll_essence
		rr.pressed.connect(func() -> void:
			if p.spend({"essence": meta.reroll_essence}):
				var rng := RandomNumberGenerator.new()
				rng.randomize()
				ItemGenerator.reroll_one(item, index, GameState.items, rng)
				GameState.save_profile()
				AudioManager.play(&"card_flip")
				refresh())
		v.add_child(rr)
	var close := UiKit.button("Zamknij", Vector2(WIDTH - 70, 96), 36, Color(0.3, 0.3, 0.4))
	close.pressed.connect(func() -> void:
		_selected = -1
		refresh())
	v.add_child(close)
	return panel
