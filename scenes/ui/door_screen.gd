class_name DoorScreen
extends CanvasLayer
## Choose the next door: Fight / Elite / Treasure / Shrine / Shop.

signal door_chosen(door: int)

var doors: PackedInt32Array


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := UiKit.full_rect_control()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(1000, 0)
	box.position = Vector2(-500, -560)
	box.add_theme_constant_override(&"separation", 30)
	root.add_child(box)
	var title := UiKit.label("Wybierz drzwi", 64, UiKit.GOLD, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for d: int in doors:
		var panel := UiKit.panel(Color(0.13, 0.11, 0.18, 0.98), DoorType.COLORS[d], 26)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 24)
		panel.add_child(row)
		var glyph := UiKit.label(DoorType.GLYPHS[d], 96, DoorType.COLORS[d], 10)
		glyph.custom_minimum_size = Vector2(120, 0)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(glyph)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		texts.add_child(UiKit.label(DoorType.NAMES[d], 50, Color.WHITE, 8))
		var hint := UiKit.label(DoorType.HINTS[d], 30, Color(0.85, 0.85, 0.9), 4)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(hint)
		var go := UiKit.button("Wejdź", Vector2(200, 110), 40, DoorType.COLORS[d].darkened(0.4))
		go.pressed.connect(func() -> void:
			AudioManager.play(&"portal")
			door_chosen.emit(d))
		row.add_child(go)
		box.add_child(panel)
