class_name DamageCalculator
extends RefCounted
## Single source of truth for damage math. Pure and deterministic for a given RNG seed.
##
## dmg = attacker DAMAGE stat (base * (1 + %dmg)) * weapon * element * vs_type
##       * tier multiplier, then reduced by target armor.


static func compute(
		attacker: StatBlock,
		target_armor: float,
		crit: CritConfig,
		rng: RandomNumberGenerator,
		is_weak_point: bool = false,
		weapon_mult: float = 1.0,
		element_mult: float = 1.0,
		vs_type_mult: float = 1.0,
		min_tier: int = 0) -> DamageResult:
	var result := DamageResult.new()
	result.is_weak_point = is_weak_point
	var chance: float = attacker.get_value(Stats.CRIT_CHANCE)
	result.tier = maxi(roll_tier(chance, crit.max_tier, rng, is_weak_point), mini(min_tier, crit.max_tier))
	result.overflow = overflow_steps(chance + (1.0 if is_weak_point else 0.0), crit.max_tier)
	var step: float = crit.tier_step_multiplier + attacker.get_value(Stats.CRIT_STEP)
	var dmg: float = attacker.get_value(Stats.DAMAGE) * weapon_mult * element_mult * vs_type_mult
	dmg *= tier_multiplier(result.tier, attacker.get_value(Stats.CRIT_DAMAGE), step)
	if result.tier == crit.max_tier:
		dmg *= pow(step, float(result.overflow))
	dmg *= 1.0 - armor_reduction(target_armor, crit.armor_constant)
	result.amount = maxf(dmg, 0.0)
	return result


## crit_chance is a fraction (1.0 = 100%). Every full 100% guarantees one tier,
## the remainder is the chance for the next one. Weak points add +100% and
## always give at least a CRIT.
static func roll_tier(crit_chance: float, max_tier: int, rng: RandomNumberGenerator, is_weak_point: bool = false) -> int:
	var chance: float = maxf(crit_chance, 0.0)
	if is_weak_point:
		chance += 1.0
	var tier: int = int(floor(chance))
	var remainder: float = chance - float(tier)
	if remainder > 0.0 and rng.randf() < remainder:
		tier += 1
	if is_weak_point:
		tier = maxi(tier, 1)
	return clampi(tier, 0, max_tier)


## Full 100%s of crit chance above what the highest tier needs.
static func overflow_steps(crit_chance: float, max_tier: int) -> int:
	return maxi(int(floor(crit_chance)) - max_tier, 0)


static func tier_multiplier(tier: int, crit_damage: float, step: float) -> float:
	if tier <= 0:
		return 1.0
	return crit_damage * pow(step, float(tier - 1))


static func armor_reduction(armor: float, armor_constant: float) -> float:
	if armor <= 0.0:
		return 0.0
	return armor / (armor + armor_constant)
