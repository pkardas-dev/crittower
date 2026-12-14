class_name Profile
extends RefCounted
## Everything that persists between runs (spec §8). Serialised to
## user://profile.json by SaveManager.

const CURRENCIES: PackedStringArray = ["gold", "soul_shards", "gems", "ore", "essence"]
const CURRENCY_NAMES: Dictionary[String, String] = {
	"gold": "Złoto", "soul_shards": "Odłamki dusz", "gems": "Klejnoty", "ore": "Ruda", "essence": "Esencja",
}
const CURRENCY_GLYPHS: Dictionary[String, String] = {
	"gold": "●", "soul_shards": "◆", "gems": "♦", "ore": "▲", "essence": "✧",
}

var currencies: Dictionary[String, int] = {}
var xp: int = 0
## Talent id -> rank.
var talents: Dictionary[String, int] = {}
## Equipment items (see ItemGenerator for the shape).
var items: Array[Dictionary] = []
## Slot -> item uid.
var equipped: Dictionary[String, int] = {}
var next_uid: int = 1
## Enemy id -> kills.
var bestiary: Dictionary[String, int] = {}
var evolutions: Array[String] = []
var runs: int = 0
var wins: int = 0
var best_floor: int = 0
var total_kills: int = 0
var biggest_hit: float = 0.0


func _init() -> void:
	for c: String in CURRENCIES:
		currencies[c] = 0


func get_currency(id: String) -> int:
	return currencies.get(id, 0)


func add_currency(id: String, amount: int) -> void:
	currencies[id] = get_currency(id) + amount


func spend(cost: Dictionary) -> bool:
	for id: String in cost:
		if get_currency(id) < int(cost[id]):
			return false
	for id: String in cost:
		currencies[id] = get_currency(id) - int(cost[id])
	return true


func can_afford(cost: Dictionary) -> bool:
	for id: String in cost:
		if get_currency(id) < int(cost[id]):
			return false
	return true


func talent_rank(id: String) -> int:
	return talents.get(id, 0)


func add_item(item: Dictionary) -> Dictionary:
	item["uid"] = next_uid
	next_uid += 1
	items.append(item)
	return item


func find_item(uid: int) -> Dictionary:
	for item: Dictionary in items:
		if int(item["uid"]) == uid:
			return item
	return {}


func remove_item(uid: int) -> void:
	for i: int in range(items.size()):
		if int(items[i]["uid"]) == uid:
			items.remove_at(i)
			break
	for slot: String in equipped.keys():
		if equipped[slot] == uid:
			equipped.erase(slot)


func equipped_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot: String in equipped:
		var item: Dictionary = find_item(equipped[slot])
		if not item.is_empty():
			out.append(item)
	return out


func is_equipped(uid: int) -> bool:
	return equipped.values().has(uid)


func to_dict() -> Dictionary:
	var eq: Dictionary = {}
	for slot: String in equipped:
		eq[slot] = equipped[slot]
	return {
		"currencies": currencies.duplicate(),
		"xp": xp,
		"talents": talents.duplicate(),
		"items": items.duplicate(true),
		"equipped": eq,
		"next_uid": next_uid,
		"bestiary": bestiary.duplicate(),
		"evolutions": evolutions.duplicate(),
		"runs": runs,
		"wins": wins,
		"best_floor": best_floor,
		"total_kills": total_kills,
		"biggest_hit": biggest_hit,
	}


static func from_dict(d: Dictionary) -> Profile:
	var p := Profile.new()
	var cur: Dictionary = d.get("currencies", {})
	for k: Variant in cur:
		p.currencies[str(k)] = int(cur[k])
	p.xp = int(d.get("xp", 0))
	var tal: Dictionary = d.get("talents", {})
	for k: Variant in tal:
		p.talents[str(k)] = int(tal[k])
	for item: Variant in d.get("items", []):
		if item is Dictionary:
			p.items.append(_normalise_item(item as Dictionary))
	var eq: Dictionary = d.get("equipped", {})
	for k: Variant in eq:
		p.equipped[str(k)] = int(eq[k])
	p.next_uid = int(d.get("next_uid", 1))
	var best: Dictionary = d.get("bestiary", {})
	for k: Variant in best:
		p.bestiary[str(k)] = int(best[k])
	for e: Variant in d.get("evolutions", []):
		p.evolutions.append(str(e))
	p.runs = int(d.get("runs", 0))
	p.wins = int(d.get("wins", 0))
	p.best_floor = int(d.get("best_floor", 0))
	p.total_kills = int(d.get("total_kills", 0))
	p.biggest_hit = float(d.get("biggest_hit", 0.0))
	return p


## JSON turns ints into floats; put the item back into its typed shape.
static func _normalise_item(raw: Dictionary) -> Dictionary:
	var affixes: Array[Dictionary] = []
	for a: Variant in raw.get("affixes", []):
		var ad: Dictionary = a as Dictionary
		affixes.append({"id": str(ad.get("id", "")), "value": float(ad.get("value", 0.0))})
	return {
		"uid": int(raw.get("uid", 0)),
		"base": str(raw.get("base", "")),
		"slot": str(raw.get("slot", "")),
		"rarity": int(raw.get("rarity", 0)),
		"level": int(raw.get("level", 0)),
		"affixes": affixes,
		"set": str(raw.get("set", "")),
		"unique": str(raw.get("unique", "")),
	}
