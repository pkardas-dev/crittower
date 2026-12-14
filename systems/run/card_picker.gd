class_name CardPicker
extends RefCounted
## Picks distinct cards for a "choose 1 of N" offer, weighted by rarity and luck.


static func offer(pool: UpgradePool, levels: Dictionary, luck: float, rng: RandomNumberGenerator,
		count: int = -1) -> Array[UpgradeData]:
	if count < 0:
		count = pool.cards_per_offer
	var candidates: Array[UpgradeData] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for card: UpgradeData in pool.cards:
		var level: int = levels.get(card.id, 0)
		if level >= card.max_level:
			continue
		candidates.append(card)
		weights.append(rarity_weight(pool, card.rarity, luck))
	var result: Array[UpgradeData] = []
	while result.size() < count and not candidates.is_empty():
		var index: int = _weighted_index(weights, rng)
		result.append(candidates[index])
		candidates.remove_at(index)
		weights.remove_at(index)
	return result


static func rarity_weight(pool: UpgradePool, rarity: int, luck: float) -> float:
	var base: float = pool.rarity_weights[clampi(rarity, 0, pool.rarity_weights.size() - 1)]
	return base * maxf(1.0 + luck * pool.luck_shift * float(rarity), 0.0)


static func _weighted_index(weights: PackedFloat32Array, rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = rng.randf() * total
	for i: int in range(weights.size()):
		roll -= weights[i]
		if roll <= 0.0:
			return i
	return weights.size() - 1
