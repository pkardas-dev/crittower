class_name CampPanel
extends Control
## Base for camp sub-screens: header with title, back button and currencies,
## and a scrolling content column sized for portrait phones.

signal back

const WIDTH: float = 1000.0

var title_text: String = ""
var content: VBoxContainer
var _currency_label: Label
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.07, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top: float = Hud.safe_top_inset(self) + 24.0
	var header := HBoxContainer.new()
	header.position = Vector2(40, top)
	header.custom_minimum_size = Vector2(WIDTH, 110)
	header.add_theme_constant_override(&"separation", 20)
	add_child(header)
	var back_button := UiKit.button("←", Vector2(130, 110), 56, Color(0.3, 0.3, 0.42))
	back_button.pressed.connect(func() -> void: back.emit())
	header.add_child(back_button)
	var title := UiKit.label(title_text, 58, UiKit.GOLD, 10)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	_currency_label = UiKit.label("", 34, Color(0.95, 0.9, 0.7), 6)
	_currency_label.position = Vector2(44, top + 120)
	add_child(_currency_label)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(40, top + 180)
	_scroll.size = Vector2(WIDTH, get_viewport_rect().size.y - top - 220)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	content = VBoxContainer.new()
	content.custom_minimum_size = Vector2(WIDTH, 0)
	content.add_theme_constant_override(&"separation", 18)
	_scroll.add_child(content)
	refresh()


## Rebuilds the content. Subclasses override _build_content().
func refresh() -> void:
	var p: Profile = GameState.profile
	var parts: PackedStringArray = []
	for c: String in ["gold", "soul_shards", "ore", "essence"]:
		parts.append("%s %s" % [Profile.CURRENCY_GLYPHS[c], NumberFormatter.format(float(p.get_currency(c)))])
	_currency_label.text = "   ".join(parts)
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()
	_build_content()


func _build_content() -> void:
	pass


static func wrap_label(text: String, font_size: int, color: Color, width: float) -> Label:
	var l := UiKit.label(text, font_size, color, 5)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l
