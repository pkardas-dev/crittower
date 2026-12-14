class_name MockAnalyticsBackend
extends AnalyticsBackend
## Desktop/debug backend: prints events instead of sending them.


func log_event(event_name: StringName, params: Dictionary) -> void:
	if OS.is_debug_build():
		print_verbose("[Analytics] %s %s" % [event_name, params])
