extends Control
## Title screen: new run / continue (if a run is saved) / debug test room.

const RUN_SCENE: String = "res://scenes/run/run.tscn"
const TEST_ROOM: String = "res://scenes/rooms/test_room.tscn"


func _ready() -> void:
	GameState.mode = GameState.Mode.MENU
	get_tree().paused = false
	Engine.time_scale = 1.0
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.08, 0.16)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(800, 0)
	box.position = Vector2(-400, -600)
	box.add_theme_constant_override(&"separation", 40)
	add_child(box)
	var title := UiKit.label("CRIT TOWER", 150, UiKit.GOLD, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var tag := UiKit.label("Climb. Crit. Repeat.", 56, Color.WHITE, 10)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tag)
	box.add_child(Control.new())
	if SaveManager.has_run():
		var saved: RunState = SaveManager.load_run()
		if saved:
			var cont := UiKit.button("KONTYNUUJ (piętro %d)" % saved.floor_number, Vector2(800, 170), 56, Color(0.2, 0.55, 0.85))
			cont.pressed.connect(func() -> void:
				GameState.resume_run(saved)
				get_tree().change_scene_to_file(RUN_SCENE))
			box.add_child(cont)
	var play := UiKit.button("NOWY RUN", Vector2(800, 170), 64, Color(0.2, 0.6, 0.3))
	play.pressed.connect(func() -> void:
		SaveManager.clear_run()
		GameState.new_run()
		get_tree().change_scene_to_file(RUN_SCENE))
	box.add_child(play)
	if OS.is_debug_build():
		var test := UiKit.button("Pokój testowy (debug)", Vector2(800, 110), 40, Color(0.35, 0.3, 0.4))
		test.pressed.connect(func() -> void:
			GameState.current_run = null
			get_tree().change_scene_to_file(TEST_ROOM))
		box.add_child(test)
	var ver := UiKit.label("v" + str(ProjectSettings.get_setting("application/config/version", "")), 30, Color(1, 1, 1, 0.5), 4)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(30, -60)
	add_child(ver)
