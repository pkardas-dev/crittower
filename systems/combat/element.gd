class_name Element
extends RefCounted
## Damage elements / status effects (spec §3.4). Ids are plain ints so they
## can live in data and in packed arrays.

const NONE: int = 0
const FIRE: int = 1
const FROST: int = 2
const SHOCK: int = 3
const POISON: int = 4
const BLEED: int = 5
const CURSE: int = 6
const COUNT: int = 7

const NAMES: PackedStringArray = ["", "Ogień", "Mróz", "Porażenie", "Trucizna", "Krwawienie", "Klątwa"]
const COLORS: Array[Color] = [
	Color(1, 1, 1),
	Color(1.0, 0.55, 0.15),
	Color(0.4, 0.95, 1.0),
	Color(0.65, 0.6, 1.0),
	Color(0.45, 0.95, 0.3),
	Color(0.7, 0.05, 0.12),
	Color(0.75, 0.3, 0.95),
]
## Elements the Mage's passive picks from.
const MAGE_ELEMENTS: PackedInt32Array = [FIRE, FROST, SHOCK, POISON]


static func color(element: int) -> Color:
	return COLORS[clampi(element, 0, COUNT - 1)]
