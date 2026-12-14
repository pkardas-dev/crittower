class_name ClassSelectPanel
extends CampPanel
## Pick the hero for the next run.

signal chosen(class_id: StringName)


func _init() -> void:
	title_text = "Wybierz bohatera"


func _build_content() -> void:
	for id: StringName in GameState.CLASS_IDS:
		var data: ClassData = load("res://data/classes/%s.tres" % id) as ClassData
		var panel := UiKit.panel(Color(0.14, 0.12, 0.2, 0.98), data.color, 24)
		var v := VBoxContainer.new()
		v.add_theme_constant_override(&"separation", 8)
		panel.add_child(v)
		v.add_child(UiKit.label(data.display_name, 58, data.color.lightened(0.3), 10))
		v.add_child(wrap_label("Atak: " + data.attack_text, 32, Color.WHITE, WIDTH - 70))
		v.add_child(wrap_label("Pasywka: " + data.passive_text, 32, Color(0.8, 1.0, 0.8), WIDTH - 70))
		v.add_child(wrap_label("Ultimate — %s: %s" % [data.ultimate_name, data.ultimate_text], 32, Color(0.7, 0.85, 1.0), WIDTH - 70))
		var go := UiKit.button("WYRUSZ", Vector2(WIDTH - 70, 120), 52, data.color.darkened(0.3))
		go.pressed.connect(func() -> void: chosen.emit(id))
		v.add_child(go)
		content.add_child(panel)
