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
var gold_multiplier: float = 1.0
var _gold_fraction: float = 0.0
## The run being played (null in the test room). Set by the menu.
var current_run: RunState
var upgrade_pool: UpgradePool
var biome: BiomeData

const UPGRADE_POOL_PATH: String = "res://data/upgrades/upgrade_pool.tres"
const START_BIOME_PATH: String = "res://data/biomes/goblin_caves.tres"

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
	upgrade_pool = load(UPGRADE_POOL_PATH) as UpgradePool
	biome = load(START_BIOME_PATH) as BiomeData
	fx_rng.randomize()
	start_run(randi())


func start_run(run_seed: int) -> void:
	run_rng.seed = run_seed
	run_gold = 0


## Creates a fresh run (new seed). The menu then switches to the run scene.
func new_run() -> RunState:
	var run := RunState.new()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	run.run_seed = rng.randi()
	run.free_rerolls = config.free_rerolls_per_run
	run_rng.seed = run.run_seed
	run.rng_state = run_rng.state
	current_run = run
	run_gold = 0
	return run


func resume_run(run: RunState) -> void:
	current_run = run
	run_rng.seed = run.run_seed
	run_rng.state = run.rng_state
	run_gold = run.gold


func add_gold(amount: int) -> void:
	_gold_fraction += float(amount) * gold_multiplier
	var whole: int = int(_gold_fraction)
	_gold_fraction -= float(whole)
	run_gold += whole
	if current_run:
		current_run.gold = run_gold
	EventBus.gold_changed.emit(run_gold)


func spend_gold(amount: int) -> bool:
	if run_gold < amount:
		return false
	run_gold -= amount
	if current_run:
		current_run.gold = run_gold
	EventBus.gold_changed.emit(run_gold)
	return true


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			EventBus.app_paused.emit()
		NOTIFICATION_APPLICATION_RESUMED:
			EventBus.app_resumed.emit()
