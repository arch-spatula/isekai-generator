class_name Enemy
extends CharacterBody2D
## One enemy. It shows a white outline before it attacks: most walk up and strike an area they show,
## one with a `shotSpeed` keeps its distance and shoots. The raised shield stops both.
## Direct hits wear down armor first; damage shared through a bond goes straight to health.

enum State { CHASE, TELEGRAPH, RECOVER, STAGGER, PULLED, DEAD }

const FLASH_TIME := 0.1
const HIT_PUSH := 9.0
const ARMORED_PUSH_SCALE := 1.0 / 3.0
const KNOCKBACK_TIME := 0.1
const SEPARATION := 16.0
const SEPARATION_SPEED := 40.0
const SPAWN_PAUSE := 0.5
## Walking this directly into a wall starts a detour around it.
const HEAD_ON := -0.5
## The detour ends once this many px toward the player are free.
const CLEAR_STEP := 2.0
const BAR_HEIGHT := 2.0

var type: String
var heavy: bool
var radius: float
var health: int
var max_health: int
var armor: int
var max_armor: int
var state: State = State.RECOVER
var facing: Vector2 = Vector2.LEFT

var _main: CombatRoom
var _data: Dictionary
var _palette: Dictionary
var _timer: float = SPAWN_PAUSE
var _flash: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _knockback_left: float = 0.0
var _pull_velocity: Vector2 = Vector2.ZERO
var _burn: float = 0.0
var _detour: Vector2 = Vector2.ZERO
var _detour_left: float = 0.0


func setup(main: CombatRoom, enemy_type: String, balance: Dictionary) -> void:
	_main = main
	type = enemy_type
	_data = balance.enemies[enemy_type]
	_palette = balance.palette
	heavy = _data.heavy
	radius = _data.radius
	max_health = int(_data.health)
	health = max_health
	max_armor = int(_data.armor)
	armor = max_armor
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2.ONE * radius * 2.0
	shape.shape = rect
	add_child(shape)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | EarthShield.LAYER


func is_alive() -> bool:
	return state != State.DEAD


## A hit dealt by the player, pushing `push` px away. Armor absorbs all of it while any is left.
func take_hit(damage: int, armor_scale: float, from: Vector2, interrupts: bool, push: float = HIT_PUSH, interrupts_heavy: bool = false) -> void:
	if not is_alive():
		return
	var away := (global_position - from).normalized()
	var armored := armor > 0
	if armored:
		armor = maxi(armor - roundi(damage * armor_scale), 0)
	else:
		health = maxi(health - damage, 0)
	if not _main.chain.is_rooted(self):
		_knockback = away * push * (ARMORED_PUSH_SCALE if armored else 1.0) / KNOCKBACK_TIME
		_knockback_left = KNOCKBACK_TIME
	if interrupts and (not heavy or interrupts_heavy) and state == State.TELEGRAPH:
		_enter(State.STAGGER, _main.balance.interruptStagger)
	_main.show_hit(global_position, away)
	_after_damage()
	_main.chain.share(self, damage)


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
	_enter(State.PULLED, duration)


## Moves without the enemy's own will, sliding along walls.
func drag(motion: Vector2) -> void:
	var collision := move_and_collide(motion)
	if collision != null:
		move_and_collide(collision.get_remainder().slide(collision.get_normal()))


func _after_damage() -> void:
	_flash = FLASH_TIME
	if health == 0:
		state = State.DEAD
		collision_layer = 0
	queue_redraw()


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	if not is_alive():
		if _flash <= 0.0:
			queue_free()
		return
	var to_player := _main.player.global_position - global_position
	var direction := to_player.normalized()
	velocity = Vector2.ZERO
	match state:
		State.CHASE:
			facing = direction
			if not _main.player.is_alive():
				pass
			elif _can_attack():
				_enter(State.TELEGRAPH, _data.telegraph)
			else:
				velocity = _chase_velocity(direction, delta)
		State.TELEGRAPH:
			if _shoots():
				facing = direction
		State.RECOVER:
			if _shoots() and to_player.length() < float(_data.keepDistance):
				velocity = -direction * float(_data.moveSpeed)
		State.PULLED:
			velocity = _pull_velocity * minf(_timer / delta, 1.0)
	if _knockback_left > 0.0:
		velocity += _knockback * minf(_knockback_left / delta, 1.0)
		_knockback_left -= delta
	if _main.chain.is_rooted(self):
		velocity = Vector2.ZERO
	move_and_slide()
	_timer -= delta
	if state != State.CHASE and _timer <= 0.0:
		_advance()
	queue_redraw()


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
		var blocked: Variant = _main.shield.crossing(global_position, target)
		if blocked != null:
			target = blocked
	return global_position.distance_to(target) <= float(_data.attackRange)


func _chase_velocity(direction: Vector2, delta: float) -> Vector2:
	var speed := float(_data.moveSpeed)
	_detour_left -= delta
	if _detour_left > 0.0 and not test_move(global_transform, direction * CLEAR_STEP):
		_detour_left = 0.0
	if _detour_left <= 0.0 and is_on_wall() and direction.dot(get_wall_normal()) < HEAD_ON:
		# Keep one way around until the pillar is cleared; choosing again halfway would jitter in place.
		_detour = get_wall_normal().orthogonal()
		if _detour.dot(direction) < 0.0:
			_detour = -_detour
		_detour_left = (maxf(Room.TILE, _main.balance.shield.width) + radius * 2.0) / speed
	var result := (_detour if _detour_left > 0.0 else direction) * speed
	for other in _main.living_enemies():
		var gap := global_position - other.global_position
		if other != self and gap.length() < SEPARATION:
			result += gap.normalized() * SEPARATION_SPEED
	return result


func _advance() -> void:
	match state:
		State.TELEGRAPH:
			_strike()
			_enter(State.RECOVER, _data.recovery)
		State.PULLED:
			_enter(State.STAGGER, _main.balance.chain.pullStagger)
		_:
			_enter(State.CHASE, 0.0)


func _strike() -> void:
	var player := _main.player
	if _shoots():
		EmberShot.spawn(_main, global_position, facing * float(_data.shotSpeed), int(_data.damage), _data.shotRadius, Color(_data.color))
		return
	MeleeSwing.spawn(_main.effects, global_position, _data.attackRange, _data.attackDegrees, facing, Color(_data.color).lightened(0.3))
	var blocked: Variant = _main.shield.crossing(global_position, player.global_position)
	if blocked != null:
		if MeleeSwing.reaches(_data.attackRange, _data.attackDegrees, facing, blocked - global_position, EarthShield.THICKNESS):
			_main.shield.absorb(int(_data.damage))
	elif MeleeSwing.reaches(_data.attackRange, _data.attackDegrees, facing, player.global_position - global_position, Player.RADIUS):
		player.take_hit(int(_data.damage))


func _enter(next: State, duration: float) -> void:
	state = next
	_timer = duration


func _draw() -> void:
	if state == State.TELEGRAPH and _shoots():
		draw_line(Vector2.ZERO, facing * float(_data.attackRange), Color(_palette.telegraph, 0.2), 1.0)
	elif state == State.TELEGRAPH:
		MeleeSwing.draw_area(self, _data.attackRange, _data.attackDegrees, facing, Color(_palette.telegraph, 0.15))
	var body := Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var color := Color(_data.color)
	if state == State.STAGGER:
		color = color.darkened(0.35)
	if _main.heat.is_scorching() and self in _main.chain.chained_enemies():
		color = color.lerp(Color(_palette.scorch), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 60.0))
	draw_rect(body, Color.WHITE if _flash > 0.0 else color)
	if armor > 0:
		draw_rect(body.grow(-1.0), Color(_palette.armor), false, 2.0)
	if state == State.TELEGRAPH:
		draw_rect(body.grow(2.0), Color(_palette.telegraph), false, 1.0)
	var top := -radius - 7.0
	_draw_bar(top, float(health) / max_health, Color(_palette.ui))
	if max_armor > 0:
		_draw_bar(top - BAR_HEIGHT - 1.0, float(armor) / max_armor, Color(_palette.armor))


func _draw_bar(y: float, fraction: float, color: Color) -> void:
	var width := radius * 2.0 + 2.0
	var bar := Rect2(-width / 2.0, y, width, BAR_HEIGHT)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(width * fraction, BAR_HEIGHT)), color)
