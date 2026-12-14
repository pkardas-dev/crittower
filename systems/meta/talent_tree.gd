class_name TalentTree
extends Resource
## Talent trees (spec §8.3): a global tree plus one per class, each with
## three branches. A node is a dictionary:
## {id, tree, branch, tier, name, max_rank, cost, stat, kind, value, grant_card}
## Every rank adds `value` to `stat`. Keystones (last tier) grant a card at
## the start of every run. A node needs one rank in the node below it.

@export var branch_names: Dictionary[String, PackedStringArray] = {}
@export var talents: Array[Dictionary] = []


func get_talent(id: String) -> Dictionary:
	for t: Dictionary in talents:
		if t["id"] == id:
			return t
	return {}


func tree_nodes(tree: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t: Dictionary in talents:
		if t["tree"] == tree:
			out.append(t)
	return out


func prerequisite(t: Dictionary) -> Dictionary:
	if int(t["tier"]) == 0:
		return {}
	for o: Dictionary in talents:
		if o["tree"] == t["tree"] and int(o["branch"]) == int(t["branch"]) and int(o["tier"]) == int(t["tier"]) - 1:
			return o
	return {}


## Soul shards for the next rank.
static func cost(t: Dictionary, current_rank: int) -> int:
	return int(t["cost"]) * (current_rank + 1)


func can_buy(t: Dictionary, profile: Profile) -> bool:
	var rank: int = profile.talent_rank(t["id"])
	if rank >= int(t["max_rank"]):
		return false
	var pre: Dictionary = prerequisite(t)
	if not pre.is_empty() and profile.talent_rank(pre["id"]) <= 0:
		return false
	return profile.get_currency("soul_shards") >= cost(t, rank)


## Applies the global tree and the class tree to `stats`.
func apply(profile: Profile, stats: StatBlock, class_id: StringName) -> void:
	for t: Dictionary in talents:
		if t["tree"] != "global" and t["tree"] != String(class_id):
			continue
		var rank: int = profile.talent_rank(t["id"])
		if rank <= 0 or str(t["stat"]) == "":
			continue
		var stat := StringName(str(t["stat"]))
		var v: float = float(t["value"]) * rank
		match int(t["kind"]):
			UpgradeData.StatKind.FLAT:
				stats.add_flat(stat, v)
			UpgradeData.StatKind.PERCENT:
				stats.add_percent(stat, v)
			UpgradeData.StatKind.MULTIPLIER:
				stats.add_multiplier(stat, pow(float(t["value"]), rank))


## Cards granted by owned keystones for this class.
func granted_cards(profile: Profile, class_id: StringName) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in talents:
		if (t["tree"] == "global" or t["tree"] == String(class_id)) and str(t.get("grant_card", "")) != "" \
				and profile.talent_rank(t["id"]) > 0:
			out.append(str(t["grant_card"]))
	return out


static func describe(t: Dictionary) -> String:
	if str(t.get("grant_card", "")) != "":
		return str(t["desc"])
	return ItemGenerator.row_text({"stat": t["stat"], "kind": t["kind"], "value": t["value"]}) + " / poz."
