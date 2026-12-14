class_name UiKit
extends RefCounted
## Small helpers for code-built UI with a consistent chunky style.

const GOLD: Color = Color(1, 0.82, 0.2)
const PANEL_BG: Color = Color(0.1, 0.08, 0.14, 0.94)
const RARITY_COLORS: Array[Color] = [Color(0.75, 0.78, 0.82), Color(0.3, 0.6, 1.0), Color(0.7, 0.35, 1.0), Color(1.0, 0.75, 0.15)]
const RARITY_NAMES: PackedStringArray = ["Zwykła", "Rzadka", "Epicka", "Legendarna"]
const CURSED_COLOR: Color = Color(0.75, 0.2, 0.9)


static func label(text: String, size: int, color: Color = Color.WHITE, outline: int = 8) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font_size = size
	s.font_color = color
	s.outline_size = outline
	s.outline_color = UnitVisual.OUTLINE_COLOR
	l.label_settings = s
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, size: Vector2, font_size: int = 44, color: Color = Color(0.25, 0.55, 0.3)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.button_down.connect(func() -> void: AudioManager.play(&"click"))
	b.add_theme_font_size_override(&"font_size", font_size)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color
		if state == &"hover":
			sb.bg_color = color.lightened(0.1)
		elif state == &"pressed":
			sb.bg_color = color.darkened(0.2)
		elif state == &"disabled":
			sb.bg_color = color.darkened(0.5)
		sb.border_color = UnitVisual.OUTLINE_COLOR
		sb.set_border_width_all(6)
		sb.set_corner_radius_all(18)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override(&"font_color", Color.WHITE)
	b.add_theme_color_override(&"font_outline_color", UnitVisual.OUTLINE_COLOR)
	b.add_theme_constant_override(&"outline_size", 8)
	return b


static func panel(color: Color = PANEL_BG, border: Color = UnitVisual.OUTLINE_COLOR, radius: int = 24) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = border
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(28)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


static func full_rect_control() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func tier_color(tier: int) -> Color:
	return GameState.crit.tier_colors[clampi(tier, 0, GameState.crit.tier_colors.size() - 1)]
