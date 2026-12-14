class_name ItemCatalog
extends Resource
## Equipment data (spec §8.4): bases per slot, rarities, affixes, sets and
## legendary uniques. Rows are dictionaries so the table stays readable.

const SLOTS: PackedStringArray = ["weapon", "helmet", "armor", "boots", "ring", "amulet"]
const SLOT_NAMES: Dictionary[String, String] = {
	"weapon": "Broń", "helmet": "Hełm", "armor": "Zbroja", "boots": "Buty", "ring": "Pierścień", "amulet": "Amulet",
}

@export var rarity_names: PackedStringArray
@export var rarity_colors: PackedColorArray
## Random affixes per rarity.
@export var affix_counts: PackedInt32Array
## Multiplier for base and affix values per rarity.
@export var rarity_mults: PackedFloat32Array
## {id, slot, name, glyph, stat, kind, value}
@export var bases: Array[Dictionary] = []
## {id, stat, kind, min, max, text} — `stat` may be a card special (kind 3).
@export var affixes: Array[Dictionary] = []
## {id, name, color, slots, bonus2, bonus4, text2, text4}; bonus = [{stat, kind, value}]
@export var sets: Array[Dictionary] = []
## {id, name, slot, base, stat, kind, value, text}
@export var uniques: Array[Dictionary] = []


func base(id: String) -> Dictionary:
	for b: Dictionary in bases:
		if b["id"] == id:
			return b
	return {}


func affix(id: String) -> Dictionary:
	for a: Dictionary in affixes:
		if a["id"] == id:
			return a
	return {}


func set_data(id: String) -> Dictionary:
	for s: Dictionary in sets:
		if s["id"] == id:
			return s
	return {}


func unique(id: String) -> Dictionary:
	for u: Dictionary in uniques:
		if u["id"] == id:
			return u
	return {}


func bases_for_slot(slot: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in bases:
		if b["slot"] == slot:
			out.append(b)
	return out
