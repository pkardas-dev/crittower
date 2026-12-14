extends Node
## App-wide state and shared data handles.

enum Mode { BOOT, MENU, RUN }

const BALANCE_PATH: String = "res://data/balance.tres"
const CRIT_PATH: String = "res://data/config/crit.tres"
const FEEL_PATH: String = "res://data/config/feel.tres"
const CONTROLS_PATH: String = "res://data/config/controls.tres"

var mode: Mode = Mode.BOOT
var config: GameConfig
var crit: CritConfig
var feel: FeelConfig
var controls: ControlsConfig
## One seeded RNG per run: gameplay rolls only (crits, drops). FX use their own.
var run_rng := RandomNumberGenerator.new()
var fx_rng := RandomNumberGenerator.new()
var run_gold: int = 0

## Debug overrides (only used in debug builds).
var debug_god_mode: bool = false
## Negative = no override.
var debug_crit_chance: float = -1.0
var debug_damage_mult: float = 1.0


func _ready() -> void:
	config = load(BALANCE_PATH) as GameConfig
	crit = load(CRIT_PATH) as CritConfig
	feel = load(FEEL_PATH) as FeelConfig
	controls = load(CONTROLS_PATH) as ControlsConfig
	fx_rng.randomize()
	start_run(randi())


func start_run(run_seed: int) -> void:
	run_rng.seed = run_seed
	run_gold = 0


func add_gold(amount: int) -> void:
	run_gold += amount
	EventBus.gold_changed.emit(run_gold)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			EventBus.app_paused.emit()
		NOTIFICATION_APPLICATION_RESUMED:
			EventBus.app_resumed.emit()
