class_name TouchControls
extends Control
## One-thumb input (spec §2):
## - drag in the bottom part of the screen = floating horizontal joystick,
## - quick tap anywhere (also with a second finger) = jump, longer tap = higher,
## - keyboard fallback for desktop testing (A/D or arrows, Space/W/Up).

signal jump_requested(strength: float)
signal jump_released

const BLOCKER_GROUP: StringName = &"touch_blocker"

class TouchInfo:
	var start_pos: Vector2
	var pos: Vector2
	var start_ms: int
	var max_displacement: float = 0.0
	var is_move_finger: bool = false

var _touches: Dictionary[int, TouchInfo] = {}
var _move_index: int = -1
var _keyboard_jump_down: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func get_axis() -> float:
	var cfg: ControlsConfig = GameState.controls
	var key_axis: float = 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		key_axis -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		key_axis += 1.0
	if key_axis != 0.0:
		return key_axis
	if _move_index >= 0 and _touches.has(_move_index):
		var t: TouchInfo = _touches[_move_index]
		return TouchGesture.joystick_axis(t.pos.x - t.start_pos.x, cfg)
	return 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_on_press(touch.index, touch.position)
		else:
			_on_release(touch.index, touch.position)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if _touches.has(drag.index):
			var t: TouchInfo = _touches[drag.index]
			t.pos = drag.position
			t.max_displacement = maxf(t.max_displacement, t.pos.distance_to(t.start_pos))
			if t.is_move_finger:
				queue_redraw()
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.echo:
			return
		if key.physical_keycode in [KEY_SPACE, KEY_W, KEY_UP]:
			if key.pressed and not _keyboard_jump_down:
				_keyboard_jump_down = true
				jump_requested.emit(1.0)
			elif not key.pressed and _keyboard_jump_down:
				_keyboard_jump_down = false
				jump_released.emit()


func _on_press(index: int, pos: Vector2) -> void:
	if _is_blocked(pos):
		return
	var t := TouchInfo.new()
	t.start_pos = pos
	t.pos = pos
	t.start_ms = Time.get_ticks_msec()
	var screen_h: float = get_viewport_rect().size.y
	if _move_index < 0 and TouchGesture.is_in_move_zone(pos.y, screen_h, GameState.controls):
		t.is_move_finger = true
		_move_index = index
	_touches[index] = t
	queue_redraw()


func _on_release(index: int, pos: Vector2) -> void:
	if not _touches.has(index):
		return
	var t: TouchInfo = _touches[index]
	t.pos = pos
	var duration: float = float(Time.get_ticks_msec() - t.start_ms)
	if TouchGesture.is_tap(duration, maxf(t.max_displacement, pos.distance_to(t.start_pos)), GameState.controls):
		jump_requested.emit(TouchGesture.jump_strength(duration, GameState.controls))
	_touches.erase(index)
	if index == _move_index:
		_move_index = -1
	queue_redraw()


func _is_blocked(pos: Vector2) -> bool:
	for node: Node in get_tree().get_nodes_in_group(BLOCKER_GROUP):
		var c: Control = node as Control
		if c and c.is_visible_in_tree() and c.get_global_rect().has_point(pos):
			return true
	return false


func _draw() -> void:
	if _move_index < 0 or not _touches.has(_move_index):
		return
	var t: TouchInfo = _touches[_move_index]
	var cfg: ControlsConfig = GameState.controls
	var knob_x: float = clampf(t.pos.x - t.start_pos.x, -cfg.full_speed_px, cfg.full_speed_px)
	draw_line(t.start_pos + Vector2(-cfg.full_speed_px, 0), t.start_pos + Vector2(cfg.full_speed_px, 0), Color(1, 1, 1, 0.18), 10.0)
	draw_circle(t.start_pos, 14.0, Color(1, 1, 1, 0.25))
	draw_circle(t.start_pos + Vector2(knob_x, 0), 30.0, Color(1, 1, 1, 0.35))
