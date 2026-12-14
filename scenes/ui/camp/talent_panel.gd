class_name TalentPanel
extends CampPanel
## Talent trees: global + one per class, three branches each. Ranks cost
## soul shards; a node needs one rank in the node below it.

const TREES: PackedStringArray = ["global", "knight", "ranger", "mage"]
const TREE_NAMES: PackedStringArray = ["Ogólne", "Knight", "Ranger", "Mage"]

var _tree: String = "global"


func _init() -> void:
	title_text = "Talenty"


func _build_content() -> void:
	var tt: TalentTree = GameState.talent_tree
	var p: Profile = GameState.profile
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 10)
	content.add_child(tabs)
	for i: int in range(TREES.size()):
		var t: String = TREES[i]
		var b := UiKit.button(TREE_NAMES[i], Vector2(240, 96), 36, Color(0.45, 0.35, 0.7) if t == _tree else Color(0.25, 0.25, 0.32))
		b.pressed.connect(func() -> void:
			_tree = t
			refresh())
		tabs.add_child(b)
	content.add_child(wrap_label("Każdy węzeł wymaga 1 poziomu węzła pod nim. Ostatni węzeł gałęzi daje kartę na start każdego runu.", 28, Color(0.8, 0.8, 0.85), WIDTH))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 14)
	content.add_child(columns)
	var names: PackedStringArray = tt.branch_names.get(_tree, PackedStringArray())
	for branch: int in range(3):
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 10)
		col.custom_minimum_size = Vector2((WIDTH - 28) / 3.0, 0)
		columns.add_child(col)
		col.add_child(UiKit.label(names[branch] if branch < names.size() else "", 36, UiKit.GOLD, 6))
		var nodes: Array[Dictionary] = []
		for t: Dictionary in tt.tree_nodes(_tree):
			if int(t["branch"]) == branch:
				nodes.append(t)
		nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) > int(b["tier"]))
		for t: Dictionary in nodes:
			col.add_child(_node_button(t, p, tt))


func _node_button(t: Dictionary, p: Profile, tt: TalentTree) -> Control:
	var rank: int = p.talent_rank(t["id"])
	var maxed: bool = rank >= int(t["max_rank"])
	var key: bool = str(t.get("grant_card", "")) != ""
	var pre: Dictionary = tt.prerequisite(t)
	var locked: bool = not pre.is_empty() and p.talent_rank(pre["id"]) <= 0
	var color := Color(0.2, 0.45, 0.3) if maxed else (Color(0.25, 0.25, 0.3) if locked else Color(0.3, 0.3, 0.5))
	if key and not locked:
		color = Color(0.6, 0.45, 0.15) if not maxed else Color(0.7, 0.55, 0.2)
	var b := UiKit.button("", Vector2((WIDTH - 28) / 3.0, 150), 28, color)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var desc: String = TalentTree.describe(t)
	var l1 := wrap_label(desc, 24, Color.WHITE, (WIDTH - 28) / 3.0 - 20)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l1)
	var status: String = "%d/%d" % [rank, int(t["max_rank"])]
	if not maxed:
		status += "   ◆ %d" % TalentTree.cost(t, rank)
	var l2 := UiKit.label(status, 26, UiKit.GOLD if not maxed else Color(0.7, 1.0, 0.7), 5)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l2)
	b.disabled = maxed or not tt.can_buy(t, p)
	b.pressed.connect(func() -> void:
		if tt.can_buy(t, p) and p.spend({"soul_shards": TalentTree.cost(t, p.talent_rank(t["id"]))}):
			p.talents[t["id"]] = p.talent_rank(t["id"]) + 1
			GameState.save_profile()
			AudioManager.play(&"pick")
			refresh())
	return b
