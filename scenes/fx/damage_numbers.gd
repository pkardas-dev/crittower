class_name DamageNumbers
extends Node2D
## Pooled floating damage numbers (spec §4). 200 labels created up front;
## spawning only reuses them, so combat allocates nothing here.

const POOL_SIZE: int = 200
const LABEL_SIZE: Vector2 = Vector2(900, 160)
const RAINBOW: Shader = preload("res://assets/shaders/rainbow.gdshader")

var _labels: Array[Label] = []
var _tier_labels: Array[Label] = []
var _active: PackedByteArray = PackedByteArray()
var _age: PackedFloat32Array = PackedFloat32Array()
var _origin: PackedVector2Array = PackedVector2Array()
var _base_scale: PackedFloat32Array = PackedFloat32Array()
var _amount: PackedFloat64Array = PackedFloat64Array()
var _tier: PackedInt32Array = PackedInt32Array()
var _target_id: PackedInt64Array = PackedInt64Array()
var _number_styles: Array[LabelSettings] = []
var _tier_styles: Array[LabelSettings] = []
var _text_style: LabelSettings
var _rainbow_material: ShaderMaterial
var _font: SystemFont
var _styled_font_size: int = -1


func _ready() -> void:
	z_index = 100
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Arial Black", "Impact", "Roboto Black", "sans-serif"])
	_font.font_weight = 900
	_rainbow_material = ShaderMaterial.new()
	_rainbow_material.shader = RAINBOW
	_refresh_styles()
	_active.resize(POOL_SIZE)
	_age.resize(POOL_SIZE)
	_origin.resize(POOL_SIZE)
	_base_scale.resize(POOL_SIZE)
	_amount.resize(POOL_SIZE)
	_tier.resize(POOL_SIZE)
	_target_id.resize(POOL_SIZE)
	for i: int in range(POOL_SIZE):
		var label := Label.new()
		label.size = LABEL_SIZE
		label.pivot_offset = LABEL_SIZE * 0.5
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.visible = false
		var tier_label := Label.new()
		tier_label.size = LABEL_SIZE
		tier_label.position = Vector2(0, -LABEL_SIZE.y * 0.42)
		tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tier_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tier_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_child(tier_label)
		add_child(label)
		_labels.append(label)
		_tier_labels.append(tier_label)


func _refresh_styles() -> void:
	var feel: FeelConfig = GameState.feel
	if _styled_font_size == feel.number_font_size:
		return
	_styled_font_size = feel.number_font_size
	_number_styles.clear()
	_tier_styles.clear()
	for t: int in range(GameState.crit.tier_colors.size()):
		var s := LabelSettings.new()
		s.font = _font
		s.font_size = feel.number_font_size
		s.font_color = GameState.crit.tier_colors[t]
		s.outline_size = maxi(int(feel.number_font_size * 0.2), 4)
		s.outline_color = UnitVisual.OUTLINE_COLOR
		_number_styles.append(s)
		var ts: LabelSettings = s.duplicate() as LabelSettings
		ts.font_size = int(feel.number_font_size * 0.5)
		ts.outline_size = maxi(int(ts.font_size * 0.25), 3)
		_tier_styles.append(ts)
	_text_style = LabelSettings.new()
	_text_style.font = _font
	_text_style.font_size = feel.number_font_size
	_text_style.outline_size = maxi(int(feel.number_font_size * 0.2), 4)
	_text_style.outline_color = UnitVisual.OUTLINE_COLOR
	for i: int in range(_labels.size()):
		if _active[i] != 0:
			_labels[i].label_settings = _number_styles[clampi(_tier[i], 0, _number_styles.size() - 1)]


## A damage number for a hit on `target_id` (instance id; 0 = no grouping).
func show_damage(pos: Vector2, amount: float, tier: int, target_id: int, overflow: int = 0) -> void:
	if Settings.number_density == Settings.NumberDensity.OFF:
		return
	_refresh_styles()
	var feel: FeelConfig = GameState.feel
	if Settings.number_density == Settings.NumberDensity.GROUPED and tier == 0 and target_id != 0:
		for i: int in range(POOL_SIZE):
			if _active[i] != 0 and _tier[i] == 0 and _target_id[i] == target_id and _age[i] < feel.number_group_window:
				_amount[i] += amount
				_labels[i].text = NumberFormatter.format(_amount[i])
				_age[i] = feel.number_pop_time * 0.5
				return
	var i: int = _acquire()
	var style_index: int = clampi(tier, 0, _number_styles.size() - 1)
	var label: Label = _labels[i]
	label.text = NumberFormatter.format(amount)
	label.label_settings = _number_styles[style_index]
	label.material = _rainbow_material if tier >= 4 else null
	label.z_index = tier
	var tier_label: Label = _tier_labels[i]
	if tier > 0:
		tier_label.text = GameState.crit.tier_names[style_index]
		if overflow > 0:
			tier_label.text += " ×%d" % (overflow + 1)
		tier_label.label_settings = _tier_styles[style_index]
		tier_label.visible = true
		tier_label.material = _rainbow_material if tier >= 4 else null
		tier_label.use_parent_material = false
	else:
		tier_label.visible = false
	var scale_mult: float = 1.0
	if tier > 0:
		scale_mult = feel.number_crit_scale * (1.0 + feel.number_tier_scale_step * float(tier - 1))
	_start(i, pos, scale_mult, amount, tier, target_id)


## Free text (OVERKILL, player damage, ...).
func show_text(pos: Vector2, text: String, color: Color, scale_mult: float = 1.0) -> void:
	if Settings.number_density == Settings.NumberDensity.OFF:
		return
	_refresh_styles()
	var i: int = _acquire()
	var label: Label = _labels[i]
	label.text = text
	label.label_settings = _text_style
	label.modulate = color
	label.material = null
	label.z_index = 10
	_tier_labels[i].visible = false
	_start(i, pos, scale_mult, 0.0, -1, 0)


func _start(i: int, pos: Vector2, scale_mult: float, amount: float, tier: int, target_id: int) -> void:
	var feel: FeelConfig = GameState.feel
	_active[i] = 1
	_age[i] = 0.0
	_origin[i] = pos + Vector2(GameState.fx_rng.randf_range(-feel.number_x_jitter_px, feel.number_x_jitter_px), 0.0)
	_base_scale[i] = scale_mult
	_amount[i] = amount
	_tier[i] = tier
	_target_id[i] = target_id
	var label: Label = _labels[i]
	if tier >= 0:
		label.modulate = Color.WHITE
	label.scale = Vector2.ZERO
	label.position = _origin[i] - LABEL_SIZE * 0.5
	label.visible = true


func _acquire() -> int:
	var oldest: int = 0
	var oldest_age: float = -1.0
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			return i
		if _age[i] > oldest_age:
			oldest_age = _age[i]
			oldest = i
	return oldest


func _process(delta: float) -> void:
	var feel: FeelConfig = GameState.feel
	var life: float = feel.number_hold_time + feel.number_fade_time
	for i: int in range(POOL_SIZE):
		if _active[i] == 0:
			continue
		_age[i] += delta
		var t: float = _age[i]
		if t >= life:
			_active[i] = 0
			_labels[i].visible = false
			continue
		var label: Label = _labels[i]
		var pop: float
		if t < feel.number_pop_time * 0.5:
			pop = lerpf(0.0, feel.number_pop_scale, t / (feel.number_pop_time * 0.5))
		elif t < feel.number_pop_time:
			pop = lerpf(feel.number_pop_scale, 1.0, (t - feel.number_pop_time * 0.5) / (feel.number_pop_time * 0.5))
		else:
			pop = 1.0
		label.scale = Vector2.ONE * pop * _base_scale[i]
		var rise: float = ease(clampf(t / life, 0.0, 1.0), 0.35) * feel.number_rise_px * maxf(_base_scale[i], 1.0)
		label.position = _origin[i] - LABEL_SIZE * 0.5 - Vector2(0.0, rise)
		var alpha: float = 1.0
		if t > feel.number_hold_time:
			alpha = 1.0 - (t - feel.number_hold_time) / maxf(feel.number_fade_time, 0.001)
		label.modulate.a = alpha
