class_name CardPicker
extends RefCounted
## Picks distinct cards for a "choose 1 of N" offer, weighted by rarity and
## luck. Cards of other classes are skipped. When an evolution is ready (both
## required cards at max level) it always takes the first slot.


static func offer(pool: UpgradePool, levels: Dictionary, luck: float, rng: RandomNumberGenerator,
		count: int = -1, class_id: StringName = &"", min_rarity: int = 0) -> Array[UpgradeData]:
	if count < 0:
		count = pool.cards_per_offer
	var result: Array[UpgradeData] = []
	var ready: Array[UpgradeData] = evolutions_ready(pool, levels, class_id)
	if not ready.is_empty():
		result.append(ready[rng.randi_range(0, ready.size() - 1)])
	var candidates: Array[UpgradeData] = []
	var weights: PackedFloat32Array = PackedFloat32Array()
	for card: UpgradeData in pool.cards:
		if card.is_evolution or not card.allows_class(class_id) or card.rarity < min_rarity:
			continue
		var level: int = levels.get(card.id, 0)
		if level >= card.max_level:
			continue
		candidates.append(card)
		weights.append(rarity_weight(pool, card.rarity, luck))
	while result.size() < count and not candidates.is_empty():
		var index: int = _weighted_index(weights, rng)
		result.append(candidates[index])
		candidates.remove_at(index)
		weights.remove_at(index)
	return result


## Evolutions not owned yet whose two required cards are both maxed.
static func evolutions_ready(pool: UpgradePool, levels: Dictionary, class_id: StringName = &"") -> Array[UpgradeData]:
	var out: Array[UpgradeData] = []
	for card: UpgradeData in pool.cards:
		if not card.is_evolution or levels.get(card.id, 0) > 0 or not card.allows_class(class_id):
			continue
		var ok: bool = card.requires.size() > 0
		for req: String in card.requires:
			var needed: UpgradeData = pool.find(StringName(req))
			if needed == null or int(levels.get(needed.id, 0)) < needed.max_level:
				ok = false
		if ok:
			out.append(card)
	return out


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
