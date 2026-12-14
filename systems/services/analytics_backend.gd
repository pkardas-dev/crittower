class_name AnalyticsBackend
extends RefCounted
## Interface for analytics providers. Override in platform implementations.


func log_event(_event_name: StringName, _params: Dictionary) -> void:
	pass
