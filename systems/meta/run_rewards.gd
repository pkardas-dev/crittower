class_name RunRewards
extends RefCounted
## What a finished run (won or lost) pays into the profile (spec §8.1).
## Losing still pays: every run makes the hero a bit stronger.


## Returns {xp, gold, soul_shards, ore, essence, items: Array[Dictionary]}.
static func compute(run: RunState, biome: BiomeData, meta: MetaConfig, catalog: ItemCatalog,
		rng: RandomNumberGenerator) -> Dictionary:
	var floors_cleared: int = run.floor_number - (0 if run.victory else 1)
	var shards: int = int(floor(meta.shards_per_floor * float(floors_cleared)))
	if run.floor_number > biome.miniboss_floor or run.victory:
		shards += meta.shards_miniboss
	if run.victory:
		shards += meta.shards_boss
	var ore: int = int(floor(meta.ore_per_floor * float(floors_cleared))) + meta.ore_per_elite * run.elite_kills
	var essence: int = meta.essence_per_evolution * run.evolutions_taken + (meta.essence_boss if run.victory else 0)
	var xp: int = meta.xp_per_floor * floors_cleared + meta.xp_per_kill * run.kills + (meta.xp_victory_bonus if run.victory else 0)
	var items: Array[Dictionary] = []
	for item: Dictionary in run.loot:
		items.append(item)
	if meta.item_every_floors > 0:
		@warning_ignore("integer_division")
		var end_items: int = run.floor_number / meta.item_every_floors
		for i: int in range(end_items):
			items.append(ItemGenerator.roll(catalog, meta, meta.drop_weights_run_end, rng))
	return {"xp": xp, "gold": run.gold, "soul_shards": shards, "ore": ore, "essence": essence, "items": items}


## Pays the rewards into the profile and updates records and the bestiary.
static func apply(rewards: Dictionary, run: RunState, profile: Profile) -> void:
	profile.xp += int(rewards["xp"])
	for c: String in ["gold", "soul_shards", "ore", "essence"]:
		profile.add_currency(c, int(rewards[c]))
	for item: Variant in rewards["items"]:
		profile.add_item(item as Dictionary)
	profile.runs += 1
	if run.victory:
		profile.wins += 1
	profile.best_floor = maxi(profile.best_floor, run.floor_number)
	profile.total_kills += run.kills
	profile.biggest_hit = maxf(profile.biggest_hit, run.biggest_hit)
	for enemy_id: String in run.kills_by_type:
		profile.bestiary[enemy_id] = int(profile.bestiary.get(enemy_id, 0)) + int(run.kills_by_type[enemy_id])
