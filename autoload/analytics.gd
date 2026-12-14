extends Node
## Analytics facade. Game code calls this; the backend is swapped per platform.

var _backend: AnalyticsBackend = MockAnalyticsBackend.new()


func log_event(event_name: StringName, params: Dictionary = {}) -> void:
	_backend.log_event(event_name, params)
