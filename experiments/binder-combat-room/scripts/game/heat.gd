class_name Heat
extends Node
## The player's heat. Fighting raises it and nothing lowers it by itself. From `scorchAt` on direct
## damage grows and chained enemies burn; at 100 a rampage starts, and its end leaves a scar.

const FULL := 100

var value: int = 0
var rampage_left: float = 0.0
var scars: int = 0

var _main: CombatRoom
var _data: Dictionary


func setup(main: CombatRoom, balance: Dictionary) -> void:
	_main = main
	_data = balance.heat


func is_rampaging() -> bool:
	return rampage_left > 0.0


func is_scorching() -> bool:
	return value >= int(_data.scorchAt)


func multiplier() -> float:
	if is_rampaging():
		return _data.rampageDamage
	return _data.scorchDamage if is_scorching() else 1.0


func add(amount: int) -> void:
	if is_rampaging():
		return
	value = mini(value + amount, FULL)
	if value == FULL:
		rampage_left = _data.rampageTime


func can_purge() -> bool:
	return value >= int(_data.purge.minimum) and not is_rampaging()


## Empties the heat and returns how much health that gives back.
func purge() -> int:
	var share := float(_data.purge.scorchHeal if is_scorching() else _data.purge.heal)
	var healed := roundi(value * share)
	value = 0
	return healed


func _physics_process(delta: float) -> void:
	if is_rampaging() and _main.binder.is_alive():
		rampage_left -= delta
		if rampage_left <= 0.0:
			rampage_left = 0.0
			value = 0
			scars = mini(scars + 1, int(_data.maxScars))
			_main.binder.limit_health(1.0 - float(_data.scarHealth) * scars)
	if is_scorching():
		for enemy in _main.chain.chained_enemies():
			enemy.burn(float(_data.burnPerSecond) * delta)
