class_name RunState
extends RefCounted
## Everything needed to resume a run. Serialised to JSON by SaveManager.
## A resumed run restarts the floor it was on (floor layouts are seeded, so
## the floor is identical).

var class_id: StringName = &"knight"
var run_seed: int = 0
var floor_number: int = 1
var hp: float = -1.0
var gold: int = 0
var card_levels: Dictionary[StringName, int] = {}
var card_order: Array[StringName] = []
var free_rerolls: int = 0
var paid_rerolls: int = 0
var second_wind_used: bool = false
var elite_kills: int = 0
var evolutions_taken: int = 0
## Enemy id -> kills this run (bestiary).
var kills_by_type: Dictionary[String, int] = {}
## Equipment found during the run, granted at the end.
var loot: Array[Dictionary] = []
## Next floor's door type (DoorType) and the doors already taken.
var next_door: int = 0
var ult_charge: float = 0.0
var rng_state: int = 0
var elapsed: float = 0.0

# Summary stats
var biggest_hit: float = 0.0
var biggest_hit_tier: int = 0
var total_damage: float = 0.0
var kills: int = 0
var finished: bool = false
var victory: bool = false


func level_of(card_id: StringName) -> int:
	return card_levels.get(card_id, 0)


func record_kill(enemy_id: StringName, elite: bool) -> void:
	kills += 1
	kills_by_type[String(enemy_id)] = int(kills_by_type.get(String(enemy_id), 0)) + 1
	if elite:
		elite_kills += 1


func add_card(card_id: StringName) -> void:
	card_levels[card_id] = level_of(card_id) + 1
	if not card_order.has(card_id):
		card_order.append(card_id)


func record_hit(result: DamageResult) -> void:
	total_damage += result.amount
	if result.amount > biggest_hit:
		biggest_hit = result.amount
		biggest_hit_tier = result.tier


## Builds the player's stats: class base + every card at its level.
func build_stats(class_data: ClassData, pool: UpgradePool) -> StatBlock:
	var stats: StatBlock = class_data.build_stats()
	for card_id: StringName in card_order:
		var card: UpgradeData = pool.find(card_id)
		if card:
			card.apply(stats, level_of(card_id))
	return stats


## Value of a special mechanic for the cards held (0 = not owned).
func special(pool: UpgradePool, special_id: StringName) -> float:
	for card_id: StringName in card_order:
		var card: UpgradeData = pool.find(card_id)
		if card and card.special == special_id:
			return card.special_value(level_of(card_id))
	return 0.0


func to_dict() -> Dictionary:
	var levels: Dictionary = {}
	for k: StringName in card_levels:
		levels[String(k)] = card_levels[k]
	var order: Array[String] = []
	for k: StringName in card_order:
		order.append(String(k))
	return {
		"class_id": String(class_id),
		# 64-bit values are stored as strings: JSON numbers lose precision above 2^53.
		"run_seed": str(run_seed),
		"rng_state": str(rng_state),
		"floor_number": floor_number,
		"hp": hp,
		"gold": gold,
		"card_levels": levels,
		"card_order": order,
		"free_rerolls": free_rerolls,
		"paid_rerolls": paid_rerolls,
		"second_wind_used": second_wind_used,
		"next_door": next_door,
		"ult_charge": ult_charge,
		"elapsed": elapsed,
		"biggest_hit": biggest_hit,
		"biggest_hit_tier": biggest_hit_tier,
		"total_damage": total_damage,
		"kills": kills,
		"elite_kills": elite_kills,
		"evolutions_taken": evolutions_taken,
		"kills_by_type": kills_by_type.duplicate(),
		"loot": loot.duplicate(true),
	}


static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.new()
	r.class_id = StringName(str(d.get("class_id", "knight")))
	r.run_seed = str(d.get("run_seed", "0")).to_int()
	r.rng_state = str(d.get("rng_state", "0")).to_int()
	r.floor_number = int(d.get("floor_number", 1))
	r.hp = float(d.get("hp", -1.0))
	r.gold = int(d.get("gold", 0))
	var levels: Dictionary = d.get("card_levels", {})
	for k: Variant in levels:
		r.card_levels[StringName(str(k))] = int(levels[k])
	var order: Array = d.get("card_order", [])
	for k: Variant in order:
		r.card_order.append(StringName(str(k)))
	r.free_rerolls = int(d.get("free_rerolls", 0))
	r.paid_rerolls = int(d.get("paid_rerolls", 0))
	r.second_wind_used = bool(d.get("second_wind_used", false))
	r.next_door = int(d.get("next_door", 0))
	r.ult_charge = float(d.get("ult_charge", 0.0))
	r.elapsed = float(d.get("elapsed", 0.0))
	r.biggest_hit = float(d.get("biggest_hit", 0.0))
	r.biggest_hit_tier = int(d.get("biggest_hit_tier", 0))
	r.total_damage = float(d.get("total_damage", 0.0))
	r.kills = int(d.get("kills", 0))
	r.elite_kills = int(d.get("elite_kills", 0))
	r.evolutions_taken = int(d.get("evolutions_taken", 0))
	var kbt: Dictionary = d.get("kills_by_type", {})
	for k: Variant in kbt:
		r.kills_by_type[str(k)] = int(kbt[k])
	for item: Variant in d.get("loot", []):
		if item is Dictionary:
			r.loot.append(Profile._normalise_item(item as Dictionary))
	return r
