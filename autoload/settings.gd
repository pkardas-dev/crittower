extends Node
## Player-facing settings. Persisted through SaveManager from Stage 7.

enum NumberDensity { FULL, GROUPED, OFF }

## 0..1 multiplier for screen shake.
var shake_intensity: float = 1.0
var number_density: NumberDensity = NumberDensity.FULL
var vibration_enabled: bool = true
var sfx_volume_db: float = 0.0
var music_volume_db: float = 0.0


func vibrate(duration_ms: int) -> void:
	if vibration_enabled and duration_ms > 0:
		Input.vibrate_handheld(duration_ms)
