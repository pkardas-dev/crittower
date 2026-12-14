extends Node
## App-wide state and shared data handles.

enum Mode { BOOT, MENU, RUN }

const BALANCE_PATH: String = "res://data/balance.tres"
const CRIT_PATH: String = "res://data/config/crit.tres"
const FEEL_PATH: String = "res://data/config/feel.tres"
const CONTROLS_PATH: String = "res://data/config/controls.tres"
const STATUS_PATH: String = "res://data/config/status.tres"

var mode: Mode = Mode.BOOT
var config: GameConfig
var crit: CritConfig
var feel: FeelConfig
var controls: ControlsConfig
var status: StatusConfig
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
const META_PATH: String = "res://data/meta/meta.tres"
const ITEMS_PATH: String = "res://data/meta/items.tres"
const TALENTS_PATH: String = "res://data/meta/talents.tres"
const CLASS_IDS: Array[StringName] = [&"knight", &"ranger", &"mage"]

var meta: MetaConfig
var items: ItemCatalog
var talent_tree: TalentTree
## Persistent progress (currencies, talents, equipment, bestiary…).
var profile: Profile
var _meta_specials: Dictionary = {}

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
	status = load(STATUS_PATH) as StatusConfig
	upgrade_pool = load(UPGRADE_POOL_PATH) as UpgradePool
	biome = load(START_BIOME_PATH) as BiomeData
	meta = load(META_PATH) as MetaConfig
	items = load(ITEMS_PATH) as ItemCatalog
	talent_tree = load(TALENTS_PATH) as TalentTree
	profile = SaveManager.load_profile()
	fx_rng.randomize()
	start_run(randi())


func start_run(run_seed: int) -> void:
	run_rng.seed = run_seed
	run_gold = 0


## Creates a fresh run (new seed). The menu then switches to the run scene.
func new_run(class_id: StringName = &"knight") -> RunState:
	var run := RunState.new()
	run.class_id = class_id
	for card_id: String in talent_tree.granted_cards(profile, class_id):
		if upgrade_pool.find(StringName(card_id)) and upgrade_pool.find(StringName(card_id)).allows_class(class_id):
			run.add_card(StringName(card_id))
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


## Adds permanent bonuses (talents, equipment, set bonuses) to a hero's
## stats. Card-like effects from equipment are kept for meta_specials().
func apply_meta_bonuses(stats: StatBlock, class_id: StringName) -> void:
	_meta_specials.clear()
	if profile == null:
		return
	talent_tree.apply(profile, stats, class_id)
	var worn: Array[Dictionary] = profile.equipped_items()
	for item: Dictionary in worn:
		ItemGenerator.apply_rows(ItemGenerator.effects(item, items, meta), stats, _meta_specials)
	ItemGenerator.apply_rows(ItemGenerator.set_bonus_rows(worn, items), stats, _meta_specials)


## Card specials granted by equipment (computed by apply_meta_bonuses).
func meta_specials() -> Dictionary:
	return _meta_specials


func account_level() -> int:
	return meta.level_for_xp(profile.xp)


## Damage multiplier against an enemy type from the bestiary.
func bestiary_mult(enemy_id: StringName) -> float:
	var kills: int = int(profile.bestiary.get(String(enemy_id), 0))
	var reached: int = 0
	for t: int in meta.bestiary_thresholds:
		if kills >= t:
			reached += 1
	return 1.0 + meta.bestiary_bonus * float(reached)


func discover_evolution(card_id: StringName) -> void:
	if current_run:
		current_run.evolutions_taken += 1
	if not profile.evolutions.has(String(card_id)):
		profile.evolutions.append(String(card_id))
		save_profile()


## Pays a finished run into the profile; returns the rewards for the summary.
func finish_run(run: RunState) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(run.run_seed) + ":end")
	var rewards: Dictionary = RunRewards.compute(run, biome, meta, items, rng)
	RunRewards.apply(rewards, run, profile)
	save_profile()
	return rewards


func save_profile() -> void:
	SaveManager.save_profile(profile)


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
