class_name ItemGenerator
extends RefCounted
## Rolls, describes and applies equipment items. An item is a Dictionary:
## {uid, base, slot, rarity, level, affixes: [{id, value}], set, unique}.

## Kind 3 = card special (added to the hero's card values, e.g. "fire").
const KIND_SPECIAL: int = 3


static func roll(catalog: ItemCatalog, meta: MetaConfig, weights: PackedFloat32Array, rng: RandomNumberGenerator,
		forced_slot: String = "") -> Dictionary:
	var rarity: int = _weighted(weights, rng)
	var slot: String = forced_slot if forced_slot != "" else ItemCatalog.SLOTS[rng.randi_range(0, ItemCatalog.SLOTS.size() - 1)]
	var bases: Array[Dictionary] = catalog.bases_for_slot(slot)
	var b: Dictionary = bases[rng.randi_range(0, bases.size() - 1)]
	var item: Dictionary = {
		"uid": 0, "base": b["id"], "slot": slot, "rarity": rarity, "level": 0,
		"affixes": [] as Array[Dictionary], "set": "", "unique": "",
	}
	if rarity >= 4 and rng.randf() < meta.unique_chance:
		var options: Array[Dictionary] = []
		for u: Dictionary in catalog.uniques:
			if u["slot"] == slot:
				options.append(u)
		if not options.is_empty():
			var u: Dictionary = options[rng.randi_range(0, options.size() - 1)]
			item["unique"] = u["id"]
			item["base"] = u["base"]
	if item["unique"] == "" and rarity >= 2 and rng.randf() < meta.set_chance:
		var sets: Array[Dictionary] = []
		for s: Dictionary in catalog.sets:
			if (s["slots"] as Array).has(slot):
				sets.append(s)
		if not sets.is_empty():
			item["set"] = sets[rng.randi_range(0, sets.size() - 1)]["id"]
	reroll_affixes(item, catalog, rng)
	return item


static func reroll_affixes(item: Dictionary, catalog: ItemCatalog, rng: RandomNumberGenerator) -> void:
	var count: int = catalog.affix_counts[clampi(int(item["rarity"]), 0, catalog.affix_counts.size() - 1)]
	var list: Array[Dictionary] = []
	var used: Array[String] = []
	for i: int in range(count):
		var a: Dictionary = roll_affix(catalog, rng, used)
		used.append(a["id"])
		list.append(a)
	item["affixes"] = list


static func roll_affix(catalog: ItemCatalog, rng: RandomNumberGenerator, exclude: Array[String]) -> Dictionary:
	var options: Array[Dictionary] = []
	for a: Dictionary in catalog.affixes:
		if not exclude.has(a["id"]):
			options.append(a)
	var a: Dictionary = options[rng.randi_range(0, options.size() - 1)]
	var v: float = rng.randf_range(float(a["min"]), float(a["max"]))
	return {"id": a["id"], "value": snappedf(v, 0.001)}


## Rerolls one affix in place (forge).
static func reroll_one(item: Dictionary, index: int, catalog: ItemCatalog, rng: RandomNumberGenerator) -> void:
	var list: Array = item["affixes"]
	if index < 0 or index >= list.size():
		return
	var used: Array[String] = []
	for i: int in range(list.size()):
		if i != index:
			used.append(str((list[i] as Dictionary)["id"]))
	list[index] = roll_affix(catalog, rng, used)


static func value_mult(item: Dictionary, catalog: ItemCatalog, meta: MetaConfig) -> float:
	var r: int = clampi(int(item["rarity"]), 0, catalog.rarity_mults.size() - 1)
	return catalog.rarity_mults[r] * (1.0 + meta.item_level_bonus * float(item["level"]))


## Every effect of the item as rows {stat, kind, value} (kind 3 = special).
static func effects(item: Dictionary, catalog: ItemCatalog, meta: MetaConfig) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var mult: float = value_mult(item, catalog, meta)
	var b: Dictionary = catalog.base(item["base"])
	if not b.is_empty():
		out.append({"stat": b["stat"], "kind": int(b["kind"]), "value": float(b["value"]) * mult})
	for a: Variant in item["affixes"]:
		var ad: Dictionary = a as Dictionary
		var data: Dictionary = catalog.affix(str(ad["id"]))
		if not data.is_empty():
			out.append({"stat": data["stat"], "kind": int(data["kind"]), "value": float(ad["value"]) * mult})
	if str(item["unique"]) != "":
		var u: Dictionary = catalog.unique(item["unique"])
		if not u.is_empty():
			out.append({"stat": u["stat"], "kind": int(u["kind"]), "value": float(u["value"])})
	return out


## Applies stat rows; specials are summed into `specials`.
static func apply_rows(rows: Array, stats: StatBlock, specials: Dictionary) -> void:
	for r: Variant in rows:
		var row: Dictionary = r as Dictionary
		var stat := StringName(str(row["stat"]))
		var v: float = float(row["value"])
		match int(row["kind"]):
			UpgradeData.StatKind.FLAT:
				stats.add_flat(stat, v)
			UpgradeData.StatKind.PERCENT:
				stats.add_percent(stat, v)
			UpgradeData.StatKind.MULTIPLIER:
				stats.add_multiplier(stat, v)
			KIND_SPECIAL:
				specials[stat] = float(specials.get(stat, 0.0)) + v


## Set id -> pieces equipped.
static func set_counts(items: Array[Dictionary]) -> Dictionary:
	var counts: Dictionary = {}
	for item: Dictionary in items:
		var s: String = str(item["set"])
		if s != "":
			counts[s] = int(counts.get(s, 0)) + 1
	return counts


## Active set bonus rows for the equipped items.
static func set_bonus_rows(items: Array[Dictionary], catalog: ItemCatalog) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var counts: Dictionary = set_counts(items)
	for s: String in counts:
		var data: Dictionary = catalog.set_data(s)
		if data.is_empty():
			continue
		if int(counts[s]) >= 2:
			for r: Variant in data["bonus2"]:
				out.append(r as Dictionary)
		if int(counts[s]) >= 4:
			for r: Variant in data["bonus4"]:
				out.append(r as Dictionary)
	return out


static func display_name(item: Dictionary, catalog: ItemCatalog) -> String:
	if str(item["unique"]) != "":
		return str(catalog.unique(item["unique"]).get("name", "?"))
	var b: Dictionary = catalog.base(item["base"])
	var name: String = "%s %s" % [catalog.rarity_names[int(item["rarity"])], b.get("name", "?")]
	if str(item["set"]) != "":
		name = "%s (%s)" % [b.get("name", "?"), catalog.set_data(item["set"]).get("name", "?")]
	if int(item["level"]) > 0:
		name += " +%d" % int(item["level"])
	return name


static func glyph(item: Dictionary, catalog: ItemCatalog) -> String:
	return str(catalog.base(item["base"]).get("glyph", "?"))


## Human-readable line for one effect row.
static func row_text(row: Dictionary) -> String:
	var stat: String = str(row["stat"])
	var v: float = float(row["value"])
	var label: String = STAT_LABELS.get(stat, stat)
	match int(row["kind"]):
		UpgradeData.StatKind.PERCENT:
			return "+%s%% %s" % [_num(v * 100.0), label]
		UpgradeData.StatKind.MULTIPLIER:
			return "×%s %s" % [_num(v), label]
		KIND_SPECIAL:
			if SPECIAL_FORMATS.has(stat):
				var fmt: String = SPECIAL_FORMATS[stat]
				return fmt % _num(v) if fmt.contains("%s") else fmt
			return "%s %s" % [label, _num(v)]
	if UpgradeData.FRACTION_STATS.has(StringName(stat)):
		return "+%s%% %s" % [_num(v * 100.0), label]
	return "+%s %s" % [_num(v), label]


static func _num(v: float) -> String:
	if absf(v - roundf(v)) < 0.05:
		return str(int(roundf(v)))
	return str(snappedf(v, 0.1))


const STAT_LABELS: Dictionary[String, String] = {
	"max_hp": "HP", "damage": "obrażeń", "attack_speed": "szybkości ataku", "crit_chance": "szansy na krytyka",
	"crit_damage": "obrażeń krytycznych", "move_speed": "prędkości ruchu", "jump_power": "skoku", "armor": "pancerza",
	"lifesteal": "kradzieży życia", "area": "obszaru", "projectile_count": "pocisk", "pierce": "przebicia",
	"knockback": "odrzutu", "luck": "szczęścia", "gold_gain": "złota", "crit_step": "mnożnika tierów",
}


## Card-like effects from equipment: "%s" takes the value.
const SPECIAL_FORMATS: Dictionary[String, String] = {
	"fire": "Podpalenie: %s%% szansy", "frost": "Mróz: +%s na trafienie", "storm": "Porażenie: %s%% szansy",
	"venom": "Trucizna: +%s na trafienie", "echo": "Echo: %s%% szansy", "dodge": "Unik: %s%% szansy",
	"thorns": "Ciernie: %s%% obrażeń", "second_wind": "Drugi oddech", "air_dash": "Zryw w powietrzu",
	"double_jump": "Podwójny skok", "crit_explosion": "Wybuch krytyka: %s%%", "soul_harvest": "Żniwa dusz: %s%%",
	"divine_shield": "Boska tarcza co %s s",
}


static func _weighted(weights: PackedFloat32Array, rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += w
	var r: float = rng.randf() * total
	for i: int in range(weights.size()):
		r -= weights[i]
		if r <= 0.0:
			return i
	return weights.size() - 1
