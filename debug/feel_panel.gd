class_name FeelPanel
extends PanelContainer
## Live sliders for "feel" values (spec §11). Edits the loaded data resources in
## memory, so changes apply instantly; copy good values back into the .tres files.

var _list: VBoxContainer


func _ready() -> void:
	custom_minimum_size = Vector2(1000, 1250)
	var outer := VBoxContainer.new()
	add_child(outer)
	var close := Button.new()
	close.text = "Zamknij Feel Panel"
	close.custom_minimum_size = Vector2(0, 100)
	close.add_theme_font_size_override(&"font_size", 34)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: visible = false)
	outer.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_build()


func _build() -> void:
	var c: ControlsConfig = GameState.controls
	var f: FeelConfig = GameState.feel
	_header("Sterowanie")
	_slider("Martwa strefa (px)", 0, 60, 1, func() -> float: return c.deadzone_px, func(v: float) -> void: c.deadzone_px = v)
	_slider("Pełna prędkość (px)", 20, 200, 1, func() -> float: return c.full_speed_px, func(v: float) -> void: c.full_speed_px = v)
	_slider("Tap maks. (ms)", 60, 400, 5, func() -> float: return c.tap_max_ms, func(v: float) -> void: c.tap_max_ms = v)
	_slider("Tap maks. ruch (px)", 4, 60, 1, func() -> float: return c.tap_max_move_px, func(v: float) -> void: c.tap_max_move_px = v)
	_slider("Coyote (s)", 0, 0.3, 0.01, func() -> float: return c.coyote_time, func(v: float) -> void: c.coyote_time = v)
	_slider("Jump buffer (s)", 0, 0.3, 0.01, func() -> float: return c.jump_buffer_time, func(v: float) -> void: c.jump_buffer_time = v)
	_slider("Bezruch do ataku (s)", 0, 0.4, 0.01, func() -> float: return c.still_time_for_attack, func(v: float) -> void: c.still_time_for_attack = v)
	_slider("Min. siła skoku", 0.3, 1.0, 0.01, func() -> float: return c.min_jump_strength, func(v: float) -> void: c.min_jump_strength = v)

	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		var cd: ClassData = player.class_data
		_header("Postać")
		_slider("Grawitacja", 1000, 9000, 50, func() -> float: return cd.gravity, func(v: float) -> void: cd.gravity = v)
		_slider("Siła skoku", 600, 3000, 10, func() -> float: return player.stats.get_value(Stats.JUMP_POWER),
			func(v: float) -> void: player.stats.set_base(Stats.JUMP_POWER, v))
		_slider("Prędkość ruchu", 200, 1400, 10, func() -> float: return player.stats.get_value(Stats.MOVE_SPEED),
			func(v: float) -> void: player.stats.set_base(Stats.MOVE_SPEED, v))
		_slider("Ataki / s", 0.5, 10, 0.1, func() -> float: return player.stats.get_value(Stats.ATTACK_SPEED),
			func(v: float) -> void: player.stats.set_base(Stats.ATTACK_SPEED, v))

	_header("Hitstop (ms)")
	for t: int in range(1, f.hitstop_ms_by_tier.size()):
		var tier: int = t
		_slider(GameState.crit.tier_names[tier], 0, 300, 5, func() -> float: return f.hitstop_ms_by_tier[tier],
			func(v: float) -> void:
				var arr: PackedFloat32Array = f.hitstop_ms_by_tier
				arr[tier] = v
				f.hitstop_ms_by_tier = arr)

	_header("Wstrząs")
	_slider("Intensywność (ustawienie)", 0, 1, 0.05, func() -> float: return Settings.shake_intensity, func(v: float) -> void: Settings.shake_intensity = v)
	_slider("Maks. przesunięcie (px)", 0, 120, 1, func() -> float: return f.shake_max_offset_px, func(v: float) -> void: f.shake_max_offset_px = v)
	for t: int in range(f.trauma_by_tier.size()):
		var tier: int = t
		var title: String = "Trauma: zwykłe" if tier == 0 else "Trauma: " + GameState.crit.tier_names[tier]
		_slider(title, 0, 1, 0.01, func() -> float: return f.trauma_by_tier[tier],
			func(v: float) -> void:
				var arr: PackedFloat32Array = f.trauma_by_tier
				arr[tier] = v
				f.trauma_by_tier = arr)

	_header("Liczby obrażeń")
	_slider("Rozmiar czcionki", 24, 140, 1, func() -> float: return float(f.number_font_size), func(v: float) -> void: f.number_font_size = int(v))
	_slider("Skala krytyka", 1, 3, 0.05, func() -> float: return f.number_crit_scale, func(v: float) -> void: f.number_crit_scale = v)
	_slider("Uniesienie (px)", 0, 200, 1, func() -> float: return f.number_rise_px, func(v: float) -> void: f.number_rise_px = v)
	_slider("Czas widoczności (s)", 0.1, 2, 0.05, func() -> float: return f.number_hold_time, func(v: float) -> void: f.number_hold_time = v)


func _header(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", 38)
	l.add_theme_color_override(&"font_color", Color(1, 0.85, 0.2))
	_list.add_child(l)


func _slider(title: String, min_v: float, max_v: float, step: float, getter: Callable, setter: Callable) -> void:
	var row := VBoxContainer.new()
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", 30)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.custom_minimum_size = Vector2(0, 70)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value = getter.call()
	label.text = "%s: %s" % [title, _fmt(slider.value)]
	slider.value_changed.connect(func(v: float) -> void:
		setter.call(v)
		label.text = "%s: %s" % [title, _fmt(v)])
	row.add_child(slider)
	_list.add_child(row)


func _fmt(v: float) -> String:
	return str(snappedf(v, 0.01))
