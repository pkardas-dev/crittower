class_name SoundTestPanel
extends CampPanel
## Debug: play every sound and music track, to judge them by ear.


func _init() -> void:
	title_text = "Test dźwięków"


func _build_content() -> void:
	content.add_child(wrap_label("Złote = nagrane (CC0), szare = generowane. Napisz, które brzmią źle, podmienię je.", 30, Color(0.85, 0.85, 0.9), WIDTH))
	var music := HBoxContainer.new()
	music.add_theme_constant_override(&"separation", 12)
	content.add_child(music)
	for id: StringName in AudioManager.music_ids():
		var b := UiKit.button("♪ " + String(id), Vector2(320, 100), 30, Color(0.3, 0.3, 0.55))
		b.pressed.connect(func() -> void: AudioManager.play_music(id))
		music.add_child(b)
	var stop := UiKit.button("■ cisza", Vector2(240, 100), 30, Color(0.4, 0.25, 0.25))
	stop.pressed.connect(func() -> void: AudioManager.stop_music())
	music.add_child(stop)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	content.add_child(grid)
	for id: StringName in AudioManager.sound_ids():
		var recorded: bool = AudioManager.is_recorded(id)
		var b := UiKit.button(String(id), Vector2((WIDTH - 24) / 3.0, 96), 30, Color(0.55, 0.42, 0.15) if recorded else Color(0.3, 0.3, 0.35))
		b.pressed.connect(func() -> void: AudioManager.play(id))
		grid.add_child(b)
