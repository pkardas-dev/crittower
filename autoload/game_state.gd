extends Node
## Holds the high-level state of the app (which screen/mode is active).
## Run and profile state will live in dedicated objects added in later stages.

enum Mode { BOOT, MENU, RUN }

var mode: Mode = Mode.BOOT


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			EventBus.app_paused.emit()
		NOTIFICATION_APPLICATION_RESUMED:
			EventBus.app_resumed.emit()
