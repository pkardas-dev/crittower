class_name Hud
extends CanvasLayer
## In-run HUD: HP, run gold, floor, enemies left, ultimate button, boss bar,
## banners and a control hint. Respects the safe area.

signal ultimate_pressed

var touch_controls: TouchControls
var _root: Control
var _hp_bar: HpBar
var _gold_label: Label
var _floor_label: Label
var _enemies_label: Label
var _hint: Label
var _hint_time: float = 6.0
var _ult_button: Button
var _ult_bar: ProgressBar
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _banner: Label
var _banner_time: float = 0.0


func _ready() -> void:
	layer = 10
	_root = UiKit.full_rect_control()
	add_child(_root)
	touch_controls = TouchControls.new()
	_root.add_child(touch_controls)
	var top: float = safe_top_inset(_root) + 30.0

	_hp_bar = HpBar.new()
	_hp_bar.position = Vector2(40, top)
	_hp_bar.size = Vector2(420, 44)
	_root.add_child(_hp_bar)
	_gold_label = UiKit.label("● 0", 50, UiKit.GOLD, 10)
	_gold_label.position = Vector2(40, top + 56)
	_root.add_child(_gold_label)
	_floor_label = UiKit.label("", 44, Color.WHITE, 10)
	_floor_label.position = Vector2(500, top)
	_root.add_child(_floor_label)
	_enemies_label = UiKit.label("", 34, Color(1, 0.7, 0.6), 8)
	_enemies_label.position = Vector2(500, top + 56)
	_root.add_child(_enemies_label)

	_hint = UiKit.label("Przeciągnij na dole = ruch\nTapnij = skok   ·   Stój = atak", 40, Color(1, 1, 1, 0.9))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(40, top + 260)
	_hint.size = Vector2(1000, 120)
	_root.add_child(_hint)

	# Boss bar
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(60, top + 130)
	_boss_box.custom_minimum_size = Vector2(960, 0)
	_boss_box.visible = false
	_root.add_child(_boss_box)
	_boss_name = UiKit.label("", 40, Color(1, 0.85, 0.5))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	_boss_bar = _make_bar(Color(0.85, 0.15, 0.2), Vector2(960, 40))
	_boss_box.add_child(_boss_bar)

	# Banner
	_banner = UiKit.label("", 84, Color.WHITE, 16)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.size = Vector2(1080, 300)
	_banner.position = Vector2(-540, -450)
	_banner.visible = false
	_root.add_child(_banner)

	# Ultimate
	_ult_bar = _make_bar(Color(0.4, 0.8, 1.0), Vector2(240, 26))
	_ult_bar.anchor_left = 1.0
	_ult_bar.anchor_right = 1.0
	_ult_bar.anchor_top = 1.0
	_ult_bar.anchor_bottom = 1.0
	_ult_bar.offset_left = -290
	_ult_bar.offset_right = -50
	_ult_bar.offset_top = -90
	_ult_bar.offset_bottom = -64
	_root.add_child(_ult_bar)
	_ult_button = UiKit.button("ULT!", Vector2(240, 200), 54, Color(0.2, 0.5, 0.9))
	_ult_button.anchor_left = 1.0
	_ult_button.anchor_right = 1.0
	_ult_button.anchor_top = 1.0
	_ult_button.anchor_bottom = 1.0
	_ult_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_ult_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ult_button.offset_left = -290
	_ult_button.offset_right = -50
	_ult_button.offset_top = -320
	_ult_button.offset_bottom = -120
	_ult_button.visible = false
	_ult_button.add_to_group(TouchControls.BLOCKER_GROUP)
	_ult_button.pressed.connect(func() -> void: ultimate_pressed.emit())
	_root.add_child(_ult_button)

	EventBus.gold_changed.connect(func(total: int) -> void: _gold_label.text = "● " + NumberFormatter.format(total))
	EventBus.ultimate_changed.connect(_on_ultimate_changed)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_health_changed.connect(func(r: float) -> void: _boss_bar.value = r * 100.0)
	EventBus.boss_phase_changed.connect(func(_p: int, title: String) -> void: show_banner(title, Color(1, 0.35, 0.25), 1.6))
	EventBus.boss_defeated.connect(func(_b: Node2D) -> void: _boss_box.visible = false)


func _make_bar(color: Color, min_size: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = min_size
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.08, 0.1)
	bg.border_color = UnitVisual.OUTLINE_COLOR
	bg.set_border_width_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override(&"background", bg)
	bar.add_theme_stylebox_override(&"fill", fill)
	return bar


func bind_player(player: Player) -> void:
	player.hp_changed.connect(_hp_bar.set_values)
	_hp_bar.set_values(player.hp, player.stats.get_value(Stats.MAX_HP))
	_on_ultimate_changed(player.ult_charge)


func set_floor(text: String) -> void:
	_floor_label.text = text


func set_enemies_left(count: int) -> void:
	_enemies_label.text = ("Wrogowie: %d" % count) if count > 0 else "Wyjście otwarte! ↑"


func hide_hint() -> void:
	_hint_time = minf(_hint_time, 0.5)


func show_banner(text: String, color: Color, duration: float) -> void:
	_banner.text = text
	_banner.label_settings.font_color = color
	_banner.visible = true
	_banner.scale = Vector2.ONE * 1.4
	_banner.pivot_offset = _banner.size * 0.5
	_banner_time = duration


func _on_ultimate_changed(charge: float) -> void:
	_ult_bar.value = charge * 100.0
	_ult_button.visible = charge >= 1.0


func _on_boss_spawned(_boss: Node2D, title: String) -> void:
	_boss_box.visible = true
	_boss_name.text = title
	_boss_bar.value = 100.0
	show_banner(title, Color(1, 0.8, 0.3), 1.8)


func _process(delta: float) -> void:
	if _hint_time > 0.0:
		_hint_time -= delta
		_hint.modulate.a = clampf(_hint_time, 0.0, 1.0)
	if _banner_time > 0.0:
		_banner_time -= delta
		_banner.scale = _banner.scale.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))
		_banner.modulate.a = clampf(_banner_time * 2.0, 0.0, 1.0)
		if _banner_time <= 0.0:
			_banner.visible = false
	if _ult_button.visible:
		_ult_button.scale = Vector2.ONE * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.01))
		_ult_button.pivot_offset = _ult_button.size * 0.5


## Top safe-area inset (notch / status bar) converted to canvas units.
static func safe_top_inset(node: CanvasItem) -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var window_h: float = float(DisplayServer.window_get_size().y)
	if window_h <= 0.0:
		return 0.0
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	return float(safe.position.y) * node.get_viewport_rect().size.y / window_h
