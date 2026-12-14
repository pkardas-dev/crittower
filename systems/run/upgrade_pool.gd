class_name UpgradePool
extends Resource
## All cards available in a run plus rarity odds.

@export var cards: Array[UpgradeData] = []
## Base weight per rarity (Common, Rare, Epic, Legendary).
@export var rarity_weights: PackedFloat32Array
## Each point of luck multiplies a rarity's weight by (1 + luck * shift * rarity_index).
@export var luck_shift: float
@export var cards_per_offer: int


func find(card_id: StringName) -> UpgradeData:
	for c: UpgradeData in cards:
		if c.id == card_id:
			return c
	return null
