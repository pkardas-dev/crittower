class_name DoorType
extends RefCounted
## What waits behind a door between floors (spec §7.1).

const FIGHT: int = 0
const ELITE: int = 1
const TREASURE: int = 2
const SHRINE: int = 3
const SHOP: int = 4
const COUNT: int = 5

const NAMES: PackedStringArray = ["Walka", "Elita", "Skarb", "Kapliczka", "Sklep"]
const GLYPHS: PackedStringArray = ["⚔", "♛", "✦", "✟", "$"]
const HINTS: PackedStringArray = [
	"Zwykłe piętro.",
	"Elitarni wrogowie. Lepsze karty i pewny łup.",
	"Skrzynia: złoto i rzadka karta.",
	"Błogosławieństwo… albo z klątwą.",
	"Kup karty i leczenie za złoto.",
]
const COLORS: Array[Color] = [Color(0.6, 0.6, 0.7), Color(1.0, 0.75, 0.2), Color(0.3, 0.8, 1.0), Color(0.8, 0.5, 1.0), Color(0.4, 0.85, 0.4)]


## `count` distinct door types drawn by weight.
static func roll(weights: PackedFloat32Array, count: int, rng: RandomNumberGenerator) -> PackedInt32Array:
	var types: Array[int] = []
	var w: PackedFloat32Array = weights.duplicate()
	for i: int in range(COUNT):
		types.append(i)
	var out := PackedInt32Array()
	while out.size() < count and not types.is_empty():
		var total: float = 0.0
		for x: float in w:
			total += x
		var r: float = rng.randf() * total
		var pick: int = types.size() - 1
		for i: int in range(types.size()):
			r -= w[i]
			if r <= 0.0:
				pick = i
				break
		out.append(types[pick])
		types.remove_at(pick)
		w.remove_at(pick)
	return out
