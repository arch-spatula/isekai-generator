class_name Enemy
extends ArenaEnemy
## The binder's enemies. Armor wears down before health, but damage shared through a bond and fire pass
## it. One with a `shotSpeed` keeps its distance and shoots. The raised shield stops them and their attacks.

enum Skill { PULLED = 100 }

const ARMORED_PUSH_SCALE := 1.0 / 3.0

var heavy: bool
var armor: int
var max_armor: int

var _burn: float = 0.0
var _pull_velocity: Vector2 = Vector2.ZERO
var _game: CombatRoom:
	get:
		return _main as CombatRoom


func setup(main: Arena, enemy_type: String, balance: Dictionary) -> void:
	super(main, enemy_type, balance)
	heavy = _data.heavy
	max_armor = int(_data.armor)
	armor = max_armor
	collision_mask = 1 | EarthShield.LAYER


## A hit dealt by the player. Armor absorbs all of it while any is left; a bound enemy gets its share.
func take_hit(damage: int, armor_scale: float, from: Vector2, interrupts: bool, push: float = HIT_PUSH, interrupts_heavy: bool = false) -> void:
	if not is_alive():
		return
	var breaks := interrupts and (not heavy or interrupts_heavy)
	if armor > 0:
		armor = maxi(armor - roundi(damage * armor_scale), 0)
		hurt(0, from, breaks, push * ARMORED_PUSH_SCALE)
	else:
		hurt(damage, from, breaks, push)
	_game.chain.share(self, damage)


## Damage that did not come from a direct hit on this enemy. It ignores armor and is never shared again.
func take_shared(amount: int) -> void:
	if not is_alive():
		return
	health = maxi(health - amount, 0)
	_after_damage()


## Fire works in whole points of health, past armor, without the flash of a hit.
func burn(amount: float) -> void:
	_burn += amount
	var points := floori(_burn)
	if points == 0 or not is_alive():
		return
	_burn -= points
	health = maxi(health - points, 0)
	if health == 0:
		_after_damage()


func pull_to(target: Vector2, duration: float) -> void:
	_pull_velocity = (target - global_position) / duration
	_enter(Skill.PULLED, duration)


## Moves without the enemy's own will, sliding along walls.
func drag(motion: Vector2) -> void:
	var collision := move_and_collide(motion)
	if collision != null:
		move_and_collide(collision.get_remainder().slide(collision.get_normal()))


func _is_rooted() -> bool:
	return _game.chain.is_rooted(self)


func _widest_obstacle() -> float:
	return maxf(super(), _main.balance.shield.width)


func _shoots() -> bool:
	return _data.has("shotSpeed")


## In range of the player, or of the shield standing in the way.
func _can_attack() -> bool:
	var target := _main.player.global_position
	if _shoots():
		var query := PhysicsRayQueryParameters2D.create(global_position, target, 1)
		if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			return false
	else:
		var blocked: Variant = _game.shield.crossing(global_position, target)
		if blocked != null:
			target = blocked
	return global_position.distance_to(target) <= float(_data.attackRange)


func _act(direction: Vector2, distance: float, delta: float) -> void:
	match state:
		State.TELEGRAPH when _shoots():
			facing = direction
		State.RECOVER when _shoots() and distance < float(_data.keepDistance):
			velocity = -direction * float(_data.moveSpeed)
		Skill.PULLED:
			velocity = _pull_velocity * minf(_timer / delta, 1.0)


func _finish_state(_finished: int) -> void:
	_enter(State.STAGGER, _main.balance.chain.pullStagger)


func _strike() -> void:
	if _shoots():
		EmberShot.spawn(_game, global_position, facing * float(_data.shotSpeed), int(_data.damage), _data.shotRadius, Color(_data.color))
		return
	var blocked: Variant = _game.shield.crossing(global_position, _main.player.global_position)
	if blocked == null:
		super()
		return
	_show_strike()
	if _strike_reaches(blocked, EarthShield.THICKNESS):
		_game.shield.absorb(int(_data.damage))


func _draw_telegraph() -> void:
	if _shoots():
		draw_line(Vector2.ZERO, facing * float(_data.attackRange), Color(_palette.telegraph, 0.2), 1.0)
	else:
		super()


func _body_color() -> Color:
	var color := super()
	if _game.heat.is_scorching() and self in _game.chain.chained_enemies():
		color = color.lerp(Color(_palette.scorch), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 60.0))
	return color


func _draw_over(body: Rect2) -> void:
	if armor > 0:
		draw_rect(body.grow(-1.0), Color(_palette.armor), false, 2.0)


func _draw_bars(top: float) -> void:
	super(top)
	if max_armor > 0:
		_draw_bar(top - BAR_HEIGHT - 1.0, float(armor) / max_armor, Color(_palette.armor))
