extends GutTest
## Stage 0 smoke tests: project settings and autoload wiring.

const AUTOLOADS: Array[String] = [
	"EventBus", "GameState", "SaveManager", "AudioManager",
	"Settings", "Analytics", "AdsService", "IAPService",
]


func test_base_resolution_is_portrait_1080x1920() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1080)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1920)
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), DisplayServer.SCREEN_PORTRAIT)


func test_stretch_settings() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand")


func test_renderer_is_compatibility() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility")


func test_all_autoloads_present() -> void:
	for autoload_name: String in AUTOLOADS:
		assert_not_null(get_tree().root.get_node_or_null(autoload_name), "Missing autoload: " + autoload_name)


func test_mock_services_active_on_desktop() -> void:
	assert_true(AdsService.is_rewarded_ready(), "Mock ads backend should report ready")
	assert_true(IAPService.is_available(), "Mock IAP backend should report available")


func test_balance_config_loads() -> void:
	var config: GameConfig = load("res://data/balance.tres") as GameConfig
	assert_not_null(config)
	assert_gt(config.target_fps, 0)
