class_name DebugMenu
extends CanvasLayer
## Debug-only tools (spec §11): god mode, crit override (OVERCRIT test), damage
## multiplier, spawn/kill enemies, gold, FPS + node count, and the Feel Panel.

const CRIT_PRESETS: PackedFloat32Array = [-1.0, 0.5, 1.5, 2.5, 3.5]
const DAMAGE_PRESETS: PackedFloat32Array = [1.0, 1000.0, 1000000.0, 1.0e12]

## TestRoom or RunScene: both offer `player` and `debug_spawn`.
var room: Node
var _stats_label: Label
var _panel: PanelContainer
var _feel_panel: FeelPanel
var _crit_index: int = 0
var _damage_index: int = 0
var _showcase_tier: int = 0
var _showcase_timer: float = 0.0


func _ready() -> void:
	layer = 90
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var top: float = Hud.safe_top_inset(root) + 24.0

	_stats_label = Label.new()
	_stats_label.position = Vector2(470, top + 108)
	var ls := LabelSettings.new()
	ls.font_size = 28
	ls.outline_size = 6
	ls.outline_color = Color.BLACK
	_stats_label.label_settings = ls
	_stats_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_stats_label)

	var toggle := _button("DEBUG", func() -> void: _panel.visible = not _panel.visible)
	toggle.custom_minimum_size = Vector2(200, 100)
	toggle.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toggle.anchor_left = 1.0
	toggle.anchor_right = 1.0
	toggle.offset_left = -230.0
	toggle.offset_right = -30.0
	toggle.offset_top = top
	toggle.offset_bottom = top + 100.0
	toggle.add_to_group(TouchControls.BLOCKER_GROUP)
	root.add_child(toggle)

	_panel = PanelContainer.new()
	_panel.position = Vector2(40, top + 120)
	_panel.custom_minimum_size = Vector2(1000, 0)
	_panel.visible = false
	_panel.add_to_group(TouchControls.BLOCKER_GROUP)
	root.add_child(_panel)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 16)
	_panel.add_child(grid)

	grid.add_child(_button(_god_text(), _toggle_god))
	grid.add_child(_button(_crit_text(), _cycle_crit))
	grid.add_child(_button(_damage_text(), _cycle_damage))
	grid.add_child(_button("Pokaz tierów", _start_showcase))
	grid.add_child(_button("+ Manekin", func() -> void: room.call(&"debug_spawn", &"goblin_dummy")))
	grid.add_child(_button("+ Goblin", func() -> void: room.call(&"debug_spawn", &"goblin_warrior")))
	grid.add_child(_button("+ Łucznik", func() -> void: room.call(&"debug_spawn", &"goblin_archer")))
	grid.add_child(_button("Zabij wszystkich", room_kill_all))
	grid.add_child(_button("+1000 złota", func() -> void: GameState.add_gold(1000)))
	grid.add_child(_button(_density_text(), _cycle_density))
	grid.add_child(_button(_shake_text(), _cycle_shake))
	grid.add_child(_button("Feel Panel", _toggle_feel))
	if room.has_method(&"debug_goto_floor"):
		grid.add_child(_button("+ Bombowiec", func() -> void: room.call(&"debug_spawn", &"goblin_bomber")))
		grid.add_child(_button("+ Nietoperz", func() -> void: room.call(&"debug_spawn", &"cave_bat")))
		grid.add_child(_button("Następne piętro", func() -> void: room.call(&"debug_goto_floor", int(GameState.current_run.floor_number) + 1)))
		grid.add_child(_button("Piętro 5 (mini-boss)", func() -> void: room.call(&"debug_goto_floor", 5)))
		grid.add_child(_button("Piętro 10 (boss)", func() -> void: room.call(&"debug_goto_floor", 10)))
		grid.add_child(_button("Losowa karta", func() -> void: room.call(&"debug_random_card")))
		grid.add_child(_button("God build", func() -> void: room.call(&"debug_god_build")))
		grid.add_child(_button("Pełny ULT", func() -> void: (room.get("player") as Player).add_ult_charge(1.0)))

	_feel_panel = FeelPanel.new()
	_feel_panel.position = Vector2(40, top + 120)
	_feel_panel.visible = false
	_feel_panel.add_to_group(TouchControls.BLOCKER_GROUP)
	root.add_child(_feel_panel)

	# Dev shortcut for automated captures: godot -- --showcase
	if "--showcase" in OS.get_cmdline_user_args():
		_crit_index = CRIT_PRESETS.size() - 1
		GameState.debug_crit_chance = CRIT_PRESETS[_crit_index]
		_damage_index = 2
		GameState.debug_damage_mult = DAMAGE_PRESETS[_damage_index]
		_refresh_labels()
		_start_showcase()


func _process(delta: float) -> void:
	var crit_text: String = "domyślny" if GameState.debug_crit_chance < 0.0 else "%d%%" % int(GameState.debug_crit_chance * 100.0)
	_stats_label.text = "FPS %d  ·  węzły %d  ·  crit %s" % [Engine.get_frames_per_second(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), crit_text]
	if _showcase_tier > 0:
		_showcase_timer -= delta
		if _showcase_timer <= 0.0:
			(room.get("player") as Player).debug_forced_hit(_showcase_tier)
			_showcase_tier = _showcase_tier + 1 if _showcase_tier < GameState.crit.max_tier else 0
			_showcase_timer = 0.6


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(480, 100)
	b.add_theme_font_size_override(&"font_size", 34)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		action.call()
		_refresh_labels())
	return b


func _refresh_labels() -> void:
	var grid: GridContainer = _panel.get_child(0) as GridContainer
	(grid.get_child(0) as Button).text = _god_text()
	(grid.get_child(1) as Button).text = _crit_text()
	(grid.get_child(2) as Button).text = _damage_text()
	(grid.get_child(9) as Button).text = _density_text()
	(grid.get_child(10) as Button).text = _shake_text()


func _god_text() -> String:
	return "God mode: " + ("ON" if GameState.debug_god_mode else "OFF")


func _toggle_god() -> void:
	GameState.debug_god_mode = not GameState.debug_god_mode


func _crit_text() -> String:
	var v: float = CRIT_PRESETS[_crit_index]
	return "Crit: " + ("domyślny" if v < 0.0 else "%d%%" % int(v * 100.0))


func _cycle_crit() -> void:
	_crit_index = (_crit_index + 1) % CRIT_PRESETS.size()
	GameState.debug_crit_chance = CRIT_PRESETS[_crit_index]


func _damage_text() -> String:
	return "Obrażenia ×" + NumberFormatter.format(DAMAGE_PRESETS[_damage_index])


func _cycle_damage() -> void:
	_damage_index = (_damage_index + 1) % DAMAGE_PRESETS.size()
	GameState.debug_damage_mult = DAMAGE_PRESETS[_damage_index]


func _density_text() -> String:
	return "Liczby: " + ["pełne", "zgrupowane", "wyłączone"][Settings.number_density]


func _cycle_density() -> void:
	Settings.number_density = ((Settings.number_density + 1) % 3) as Settings.NumberDensity


func _shake_text() -> String:
	return "Wstrząs: %d%%" % int(Settings.shake_intensity * 100.0)


func _cycle_shake() -> void:
	Settings.shake_intensity = 0.0 if Settings.shake_intensity >= 1.0 else minf(Settings.shake_intensity + 0.5, 1.0)


func _start_showcase() -> void:
	_showcase_tier = 1
	_showcase_timer = 0.0
	_panel.visible = false


func _toggle_feel() -> void:
	_feel_panel.visible = not _feel_panel.visible
	_panel.visible = false


func room_kill_all() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		(node as Enemy).debug_kill()
