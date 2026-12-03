class_name Player
extends ArenaPlayer
## The chain binder: the basic player plus the chain, the shield and the purge.
## For a moment after the shield blocks something, the next attack is the stronger retribution.

enum Skill { THROW = 100, MISS, LEAP, RAISE, PURGE, PURGE_RECOVERY }

var _retribution_left: float = 0.0
var _game: CombatRoom:
	get:
		return _main as CombatRoom


func ready_retribution() -> void:
	_retribution_left = _main.balance.retribution.window


## From 1 to 0 while the next attack would be a retribution.
func retribution_fraction() -> float:
	return _retribution_left / float(_main.balance.retribution.window)


## Scars lower the maximum to a fraction of the starting one.
func limit_health(fraction: float) -> void:
	max_health = roundi(float(_data.maxHealth) * fraction)
	health = mini(health, max_health)


func enter_throw(duration: float) -> void:
	_enter(Skill.THROW, duration)


func enter_miss(duration: float) -> void:
	_enter(Skill.MISS, duration)


func leap(motion: Vector2, duration: float) -> void:
	_step_velocity = motion / duration
	_enter(Skill.LEAP, duration)


func _actions() -> Array[String]:
	return ["attack", "dodge", "chain", "shield", "purge"]


func _tick(delta: float) -> void:
	_retribution_left = maxf(_retribution_left - delta, 0.0)


func _use_skill(action: String) -> bool:
	if state != State.FREE:
		return false
	match action:
		"chain":
			_game.chain.press()
		"shield" when _game.shield.can_raise():
			_enter(Skill.RAISE, _main.balance.shield.windup)
		"purge" when _game.heat.can_purge():
			_enter(Skill.PURGE, _main.balance.heat.purge.windup)
		_:
			return false
	return true


func _finish_skill(finished: int) -> void:
	_enter(State.FREE, 0.0)
	match finished:
		Skill.THROW:
			_game.chain.finish_throw()
		Skill.RAISE:
			_game.shield.raise(global_position + facing * float(_main.balance.shield.distance), facing)
			_game.heat.add(int(_main.balance.heat.perShield))
		Skill.PURGE:
			_resolve_purge()
			_enter(Skill.PURGE_RECOVERY, _main.balance.heat.purge.recovery)


func _can_dodge() -> bool:
	return super() or state in [Skill.THROW, Skill.RAISE]


func _on_dodge() -> void:
	_game.chain.cancel_throw()


func _is_stepping() -> bool:
	return super() or state == Skill.LEAP


func _next_hit() -> Dictionary:
	if _retribution_left <= 0.0:
		return super()
	_retribution_left = 0.0
	_combo_step = 0
	return _main.balance.retribution


func _is_retribution() -> bool:
	return _hit == _main.balance.retribution


func _damage_scale() -> float:
	return _game.heat.multiplier()


func _swing_color() -> Color:
	return Color(_main.balance.palette.retribution) if _is_retribution() else super()


func _hit_enemy(enemy: ArenaEnemy, damage: int) -> void:
	(enemy as Enemy).take_hit(damage, _hit.armorScale, global_position, _hit.interrupts, Enemy.HIT_PUSH, _is_retribution())


func _after_swing(struck: Array[ArenaEnemy]) -> void:
	if struck.is_empty() or _is_retribution():
		return
	var gained := int(_main.balance.heat.perSwing)
	if struck.any(func(enemy: ArenaEnemy) -> bool: return enemy.type == "ember"):
		gained += int(_main.balance.heat.perEmberHit)
	_game.heat.add(gained)


func _resolve_purge() -> void:
	var purge: Dictionary = _main.balance.heat.purge
	var damage := roundi(float(purge.damage) * _damage_scale())
	MeleeSwing.spawn(_main.effects, global_position, purge.radius, 360.0, facing, Color(_main.balance.palette.purge))
	for enemy in _main.living_enemies():
		if MeleeSwing.reaches(purge.radius, 360.0, facing, enemy.global_position - global_position, enemy.radius):
			(enemy as Enemy).take_hit(damage, 1.0, global_position, true, purge.push)
	heal(_game.heat.purge())


func _body_color() -> Color:
	return _game.heat_color(_color)


func _draw_under() -> void:
	if state == Skill.PURGE:
		var purge: Dictionary = _main.balance.heat.purge
		var grown := 1.0 - clampf(_timer / float(purge.windup), 0.0, 1.0)
		draw_arc(Vector2.ZERO, float(purge.radius) * grown, 0.0, TAU, 32, Color(_main.balance.palette.purge), 1.0)
	if _retribution_left > 0.0:
		draw_circle(Vector2.ZERO, RADIUS + 5.0, Color(_main.balance.palette.retribution, 0.45))
