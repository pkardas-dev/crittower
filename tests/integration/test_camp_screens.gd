extends GutTest
## Every camp screen builds without errors, with an empty and a rich profile,
## and fits a small phone's width.

const MENU: PackedScene = preload("res://scenes/ui/main_menu.tscn")

var _saved: Profile
var _menu: Control


func before_each() -> void:
	_saved = GameState.profile
	GameState.profile = Profile.new()


func after_each() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	GameState.profile = _saved


func _rich_profile() -> void:
	var p: Profile = GameState.profile
	for c: String in Profile.CURRENCIES:
		p.add_currency(c, 5000)
	p.xp = 100000
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i: int in range(30):
		var item: Dictionary = p.add_item(ItemGenerator.roll(GameState.items, GameState.meta, GameState.meta.drop_weights_boss, rng))
		p.equipped[str(item["slot"])] = int(item["uid"])
	p.bestiary["goblin_warrior"] = 300
	p.evolutions.append("aegis")
	p.talents["global_0_0"] = 3


func _open_all() -> void:
	_menu = MENU.instantiate() as Control
	get_tree().root.add_child(_menu)
	await wait_process_frames(2)
	for id: String in ["classes", "talents", "inventory", "forge", "bestiary", "evolutions"]:
		_menu.call(&"_open_panel", id)
		await wait_process_frames(2)
		var panel: CampPanel = _menu.get(&"_panel") as CampPanel
		assert_not_null(panel, id)
		assert_gt(panel.content.get_child_count(), 0, "%s has content" % id)
		# Nothing wider than the 1080 design width (readable on a small phone).
		assert_lte(panel.content.get_combined_minimum_size().x, 1080.0 - 80.0 + 1.0, "%s fits the width" % id)
		_menu.call(&"_close_panel")
		await wait_process_frames(1)


func test_camp_with_empty_profile() -> void:
	await _open_all()


func test_camp_with_rich_profile() -> void:
	_rich_profile()
	await _open_all()


func test_inventory_select_and_forge_actions() -> void:
	_rich_profile()
	_menu = MENU.instantiate() as Control
	get_tree().root.add_child(_menu)
	await wait_process_frames(2)
	_menu.call(&"_open_panel", "forge")
	var forge: ForgePanel = _menu.get(&"_panel") as ForgePanel
	forge._selected = int(GameState.profile.items[0]["uid"])
	forge.refresh()
	await wait_process_frames(2)
	assert_lte(forge.content.get_combined_minimum_size().x, 1001.0)
	_menu.call(&"_close_panel")
	_menu.call(&"_open_panel", "inventory")
	var inv: InventoryPanel = _menu.get(&"_panel") as InventoryPanel
	inv._selected = int(GameState.profile.items[0]["uid"])
	inv.refresh()
	await wait_process_frames(2)
	assert_lte(inv.content.get_combined_minimum_size().x, 1001.0)
