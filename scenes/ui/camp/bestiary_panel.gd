class_name BestiaryPanel
extends CampPanel
## Bestiary: kills per enemy type give a permanent damage bonus against it
## and unlock its description.

const ENEMY_IDS: PackedStringArray = ["goblin_warrior", "goblin_archer", "goblin_bomber", "cave_bat", "goblin_shaman", "goblin_king"]


func _init() -> void:
	title_text = "Bestiariusz"


func _build_content() -> void:
	var meta: MetaConfig = GameState.meta
	for id: String in ENEMY_IDS:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
		if data == null:
			continue
		var kills: int = int(GameState.profile.bestiary.get(id, 0))
		var known: bool = kills > 0
		var panel := UiKit.panel(Color(0.14, 0.12, 0.2, 0.98), data.body_color if known else Color(0.3, 0.3, 0.35), 22)
		var v := VBoxContainer.new()
		panel.add_child(v)
		v.add_child(UiKit.label(data.display_name if known else "???", 44, Color.WHITE, 8))
		var next: int = -1
		for t: int in meta.bestiary_thresholds:
			if kills < t:
				next = t
				break
		var bonus: int = int(round((GameState.bestiary_mult(StringName(id)) - 1.0) * 100.0))
		var line: String = "Zabici: %d   ·   +%d%% obrażeń" % [kills, bonus]
		if next > 0:
			line += "   ·   następny próg: %d" % next
		v.add_child(UiKit.label(line, 30, UiKit.GOLD, 5))
		var lore: String = data.lore if kills >= meta.bestiary_thresholds[0] else "Zabij %d, aby poznać opis." % meta.bestiary_thresholds[0]
		v.add_child(wrap_label(lore, 30, Color(0.85, 0.85, 0.9), WIDTH - 70))
		content.add_child(panel)
