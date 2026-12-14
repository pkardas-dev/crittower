extends Control
## Stage 0 test screen: confirms the build runs in portrait, reports screen
## metrics and gives visual feedback for touches.

const TOUCH_MARKER_SECONDS: float = 0.6

@onready var _info_label: Label = %InfoLabel
@onready var _touch_label: Label = %TouchLabel
@onready var _touch_layer: Control = %TouchLayer

var _touch_count: int = 0


func _ready() -> void:
	GameState.mode = GameState.Mode.MENU
	_touch_label.text = "Dotknij ekranu"


func _process(_delta: float) -> void:
	var window_size: Vector2i = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	_info_label.text = "\n".join([
		"v%s  |  Godot %s" % [ProjectSettings.get_setting("application/config/version", "?"), Engine.get_version_info().string],
		"OS: %s  |  %s" % [OS.get_name(), "DEBUG" if OS.is_debug_build() else "RELEASE"],
		"Okno: %dx%d" % [window_size.x, window_size.y],
		"Viewport: %dx%d" % [int(get_viewport_rect().size.x), int(get_viewport_rect().size.y)],
		"Safe area: %s" % [safe],
		"FPS: %d" % Engine.get_frames_per_second(),
	])


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var touch: InputEventScreenTouch = event
		_touch_count += 1
		_touch_label.text = "Dotknięcia: %d" % _touch_count
		_spawn_marker(touch.position)


func _spawn_marker(screen_pos: Vector2) -> void:
	var marker := ColorRect.new()
	marker.color = Color(1.0, 0.85, 0.2)
	marker.size = Vector2(80, 80)
	marker.pivot_offset = marker.size * 0.5
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_layer.add_child(marker)
	marker.global_position = get_canvas_transform().affine_inverse() * screen_pos - marker.size * 0.5
	var tween: Tween = marker.create_tween().set_parallel()
	tween.tween_property(marker, "scale", Vector2(2.0, 2.0), TOUCH_MARKER_SECONDS)
	tween.tween_property(marker, "modulate:a", 0.0, TOUCH_MARKER_SECONDS)
	tween.chain().tween_callback(marker.queue_free)
