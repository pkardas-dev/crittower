class_name StatusEffects
extends RefCounted
## Status effects on one enemy: burn, freeze, shock (stun), poison, bleed,
## curse. Pure state + maths; the enemy calls tick() and applies the damage.

var cfg: StatusConfig

var burn_stacks: int = 0
var burn_time: float = 0.0
var burn_dps_per_stack: float = 0.0
var freeze_stacks: float = 0.0
var frozen_time: float = 0.0
var stun_time: float = 0.0
var poison_stacks: int = 0
var poison_time: float = 0.0
var poison_dps_per_stack: float = 0.0
var bleed_stacks: int = 0
var bleed_time: float = 0.0
var bleed_per_100px: float = 0.0
var curse_stacks: int = 0
var curse_time: float = 0.0

var _tick: float = 0.0
var _moved: float = 0.0


func _init(config: StatusConfig) -> void:
	cfg = config


func clear() -> void:
	burn_stacks = 0
	freeze_stacks = 0.0
	frozen_time = 0.0
	stun_time = 0.0
	poison_stacks = 0
	bleed_stacks = 0
	curse_stacks = 0


## Adds `stacks` of `element`. `hit_damage` is the damage of the applying hit.
## Returns true when this application froze the target.
func apply(element: int, stacks: int, hit_damage: float) -> bool:
	if stacks <= 0:
		return false
	match element:
		Element.FIRE:
			burn_stacks = mini(burn_stacks + stacks, cfg.burn_max_stacks)
			burn_time = cfg.burn_duration
			burn_dps_per_stack = maxf(burn_dps_per_stack, hit_damage * cfg.burn_dps_ratio)
		Element.FROST:
			if frozen_time > 0.0:
				return false
			freeze_stacks += float(stacks)
			if freeze_stacks >= float(cfg.freeze_stacks_to_freeze):
				freeze_stacks = 0.0
				frozen_time = cfg.freeze_duration
				return true
		Element.SHOCK:
			stun_time = maxf(stun_time, cfg.shock_stun)
		Element.POISON:
			poison_stacks += stacks
			poison_time = cfg.poison_duration
			poison_dps_per_stack = maxf(poison_dps_per_stack, hit_damage * cfg.poison_dps_ratio)
		Element.BLEED:
			bleed_stacks = mini(bleed_stacks + stacks, cfg.bleed_max_stacks)
			bleed_time = cfg.bleed_duration
			bleed_per_100px = maxf(bleed_per_100px, hit_damage * cfg.bleed_ratio_per_100px)
		Element.CURSE:
			curse_stacks = mini(curse_stacks + stacks, cfg.curse_max_stacks)
			curse_time = cfg.curse_duration
	return false


## Advances timers. Returns DoT damage per element for this frame as
## [fire, poison, bleed] (0 when nothing ticks this frame).
func tick(delta: float, moved_px: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 0.0, 0.0])
	frozen_time = maxf(frozen_time - delta, 0.0)
	stun_time = maxf(stun_time - delta, 0.0)
	freeze_stacks = maxf(freeze_stacks - cfg.freeze_stack_decay * delta, 0.0)
	if curse_stacks > 0:
		curse_time -= delta
		if curse_time <= 0.0:
			curse_stacks = 0
	if bleed_stacks > 0:
		_moved += moved_px
	_tick += delta
	if _tick < cfg.tick_interval:
		return out
	var step: float = _tick
	_tick = 0.0
	if burn_stacks > 0:
		out[0] = burn_dps_per_stack * float(burn_stacks) * step
		burn_time -= step
		if burn_time <= 0.0:
			burn_stacks = 0
			burn_dps_per_stack = 0.0
	if poison_stacks > 0:
		out[1] = poison_dps_per_stack * float(poison_stacks) * step
		poison_time -= step
		if poison_time <= 0.0:
			poison_stacks = 0
			poison_dps_per_stack = 0.0
	if bleed_stacks > 0:
		out[2] = bleed_per_100px * float(bleed_stacks) * _moved / 100.0
		_moved = 0.0
		bleed_time -= step
		if bleed_time <= 0.0:
			bleed_stacks = 0
			bleed_per_100px = 0.0
	return out


func is_frozen() -> bool:
	return frozen_time > 0.0


## Frozen or stunned: no movement, no attacks.
func is_disabled() -> bool:
	return frozen_time > 0.0 or stun_time > 0.0


func speed_mult() -> float:
	if is_disabled():
		return 0.0
	return 1.0 - minf(freeze_stacks * cfg.freeze_slow_per_stack, cfg.freeze_max_slow)


func damage_taken_mult() -> float:
	return 1.0 + cfg.curse_damage_taken * float(curse_stacks)


## Colours of active effects, for the icons above the HP bar.
func active_colors() -> Array[Color]:
	var out: Array[Color] = []
	if burn_stacks > 0:
		out.append(Element.color(Element.FIRE))
	if freeze_stacks > 0.0 or frozen_time > 0.0:
		out.append(Element.color(Element.FROST))
	if stun_time > 0.0:
		out.append(Element.color(Element.SHOCK))
	if poison_stacks > 0:
		out.append(Element.color(Element.POISON))
	if bleed_stacks > 0:
		out.append(Element.color(Element.BLEED))
	if curse_stacks > 0:
		out.append(Element.color(Element.CURSE))
	return out
