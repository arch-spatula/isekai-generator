class_name DamageRoll
extends RefCounted
## Turns an attack's base damage into the damage dealt, by who deals it. Each fighter's data may carry:
## - `spread`: how far a hit strays from the base either way, as a part of it. A steady fighter has a small one.
## - `critChance`: the chance of a critical hit, from 0 to 1.
## - `critScale`: what a critical hit multiplies the damage by.
## A critical hit can also be forced (`force_critical`), for skills that make the next hit one.

const DEFAULT_CRIT_SCALE := 1.5


## { amount: int, critical: bool }. The amount is at least 1.
static func roll(base: float, fighter: Dictionary, force_critical: bool = false) -> Dictionary:
	var spread := float(fighter.get("spread", 0.0))
	var critical := force_critical or randf() < float(fighter.get("critChance", 0.0))
	var amount := base * (1.0 + randf_range(-spread, spread))
	if critical:
		amount *= float(fighter.get("critScale", DEFAULT_CRIT_SCALE))
	return { "amount": maxi(roundi(amount), 1), "critical": critical }
