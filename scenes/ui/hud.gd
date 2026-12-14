class_name Hud
extends CanvasLayer
## Stage 1 HUD: player HP, run gold and a control hint. Respects the safe area.

var touch_controls: TouchControls
var _hp_bar: HpBar
var _gold_label: Label
var _hint: Label
var _hint_time: float = 6.0


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	touch_controls = TouchControls.new()
	root.add_child(touch_controls)
	var top: float = safe_top_inset(root) + 30.0
	_hp_bar = HpBar.new()
	_hp_bar.position = Vector2(40, top)
	_hp_bar.size = Vector2(420, 44)
	root.add_child(_hp_bar)
	_gold_label = _make_label(54, Color(1, 0.82, 0.2))
	_gold_label.position = Vector2(40, top + 60)
	_gold_label.text = "0"
	root.add_child(_gold_label)
	_hint = _make_label(40, Color(1, 1, 1, 0.85))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(40, top + 150)
	_hint.size = Vector2(1000, 120)
	_hint.text = "Przeciągnij na dole = ruch\nTapnij = skok   ·   Stój = atak"
	root.add_child(_hint)
	EventBus.gold_changed.connect(func(total: int) -> void: _gold_label.text = "● " + NumberFormatter.format(total))


func bind_player(player: Player) -> void:
	player.hp_changed.connect(_hp_bar.set_values)
	_hp_bar.set_values(player.hp, player.stats.get_value(Stats.MAX_HP))


func _process(delta: float) -> void:
	if _hint_time > 0.0:
		_hint_time -= delta
		_hint.modulate.a = clampf(_hint_time, 0.0, 1.0)


func _make_label(font_size: int, color: Color) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font_size = font_size
	s.font_color = color
	s.outline_size = 10
	s.outline_color = UnitVisual.OUTLINE_COLOR
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Top safe-area inset (notch / status bar) converted to canvas units.
static func safe_top_inset(node: CanvasItem) -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var window_h: float = float(DisplayServer.window_get_size().y)
	if window_h <= 0.0:
		return 0.0
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	return float(safe.position.y) * node.get_viewport_rect().size.y / window_h
