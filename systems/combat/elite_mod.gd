class_name EliteMod
extends RefCounted
## Elite modifiers (spec §7.1). Numbers live in GameConfig ("Elites").

const FAST: int = 0
const SHIELDED: int = 1
const EXPLOSIVE: int = 2
const VAMPIRIC: int = 3
const SPLITTING: int = 4
const TELEPORTING: int = 5
const COUNT: int = 6

const NAMES: PackedStringArray = ["Szybki", "Tarcza", "Wybuchowy", "Wampir", "Dzielący się", "Teleportujący"]
const SHORT: PackedStringArray = ["SZ", "TA", "WY", "WA", "DZ", "TP"]
