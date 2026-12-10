class_name ArenaEnemy
extends CharacterBody2D
## The enemy every game starts from: it walks up to the player around pillars, shows its attack area
## under a white outline, then strikes there. Hits flash it and push it back; a bar shows its health.
## One with a `shotSpeed` keeps its distance and shoots instead; a bar over its head fills until the shot leaves.
## One with `guardDegrees` raises a shield over that much of its front: the player's direct hits from there only
## nudge it and light the shield up. The shield is down while it is in any state but CHASE and TELEGRAPH, and for a
## while after `lower_guard()`. One with `turnDegrees` turns only that fast and attacks once it nearly faces its target.
## A game extends this with its own states, numbered from 100, and overrides the functions marked "Game:".

enum State { CHASE, TELEGRAPH, RECOVER, STAGGER, DEAD }

const FLASH_TIME := 0.1
const HIT_PUSH := 9.0
const KNOCKBACK_TIME := 0.1
const SEPARATION := 16.0
const SEPARATION_SPEED := 40.0
const SPAWN_PAUSE := 0.5
## Walking this directly into a wall starts a detour around it.
const HEAD_ON := -0.5
## The detour ends once this many px toward the player are free.
const CLEAR_STEP := 2.0
const BAR_HEIGHT := 2.0
const CAST_WIDTH := 22.0
## The cast bar is white for this long before the shot.
const CAST_WARN := 0.2
const BLOCKED_PUSH := 3.0
const BLOCK_SHOW := 0.25
## One that turns slowly attacks once it faces its target this closely, in degrees.
const AIM := 20.0

var type: String
var radius: float
var health: int
var max_health: int
var state: int = State.RECOVER
var facing: Vector2 = Vector2.LEFT

var _main: Arena
var _data: Dictionary
var _palette: Dictionary
var _timer: float = SPAWN_PAUSE
var _flash: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _knockback_left: float = 0.0
var _detour: Vector2 = Vector2.ZERO
var _detour_left: float = 0.0
var _block_show: float = 0.0
var _guard_down: float = 0.0
## Where it looked before this tick; only used by one that turns slowly.
var _looked: Vector2 = Vector2.LEFT


func setup(main: Arena, enemy_type: String, balance: Dictionary) -> void:
	_main = main
	type = enemy_type
	_data = balance.enemies[enemy_type]
	_palette = balance.palette
	radius = _data.radius
	max_health = int(_data.health)
	health = max_health
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2.ONE * radius * 2.0
	shape.shape = rect
	add_child(shape)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1


func is_alive() -> bool:
	return state != State.DEAD


## A landed hit: takes health, pushes `push` px away from `from`, and with `interrupts` breaks a telegraph.
func hurt(damage: int, from: Vector2, interrupts: bool, push: float = HIT_PUSH) -> void:
	if not is_alive():
		return
	health = maxi(health - damage, 0)
	var away := (global_position - from).normalized()
	if not _is_rooted():
		_knockback = away * push / KNOCKBACK_TIME
		_knockback_left = KNOCKBACK_TIME
	if interrupts and state == State.TELEGRAPH:
		_enter(State.STAGGER, _main.balance.interruptStagger)
	_main.show_hit(global_position, away)
	_after_damage()


## Damage that is not a direct hit: no push, spark, freeze or shake.
func hurt_quietly(amount: int) -> void:
	if not is_alive():
		return
	health = maxi(health - amount, 0)
	_after_damage()


func is_guarding() -> bool:
	return _data.has("guardDegrees") and _guard_down <= 0.0 and state in [State.CHASE, State.TELEGRAPH]


## Whether a direct hit coming from `from` is caught by the shield.
func blocks(from: Vector2) -> bool:
	return is_guarding() and absf(facing.angle_to(from - global_position)) <= deg_to_rad(_data.guardDegrees) / 2.0


## A blocked hit: the shield lights up instead of a spark, and the enemy is only nudged back.
func show_block(from: Vector2) -> void:
	_knockback = (global_position - from).normalized() * BLOCKED_PUSH / KNOCKBACK_TIME
	_knockback_left = KNOCKBACK_TIME
	_block_show = BLOCK_SHOW


## Takes the shield down for `duration` seconds.
func lower_guard(duration: float) -> void:
	_guard_down = duration


func shoots() -> bool:
	return _data.has("shotSpeed")


## How far it is on the way to its shot, from 0 to 1.
func cast_fraction() -> float:
	return 1.0 - _timer / float(_data.telegraph) if shoots() and state == State.TELEGRAPH else 0.0


func _after_damage() -> void:
	_flash = FLASH_TIME
	if health == 0:
		state = State.DEAD
		collision_layer = 0
	queue_redraw()


## Game: whether something keeps it from moving at all.
func _is_rooted() -> bool:
	return false


## Game: the width of the widest thing it may have to walk around.
func _widest_obstacle() -> float:
	return Room.TILE


## Game: what it walks to, faces and attacks.
func _target() -> Node2D:
	return _main.player


## Game: whether it may start an attack from here. A shooter also needs a line clear of walls.
func _can_attack() -> bool:
	if _data.has("turnDegrees") and absf(_looked.angle_to(_target().global_position - global_position)) > deg_to_rad(AIM):
		return false
	if shoots():
		var query := PhysicsRayQueryParameters2D.create(global_position, _target().global_position, 1)
		if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			return false
	return global_position.distance_to(_target().global_position) <= float(_data.attackRange)


## Game: the attack itself, when the telegraph is over.
func _strike() -> void:
	if shoots():
		Shot.spawn(_main, global_position, facing, _data)
		return
	_show_strike()
	if _strike_reaches(_main.player.global_position, ArenaPlayer.RADIUS):
		_main.player.take_hit(int(_data.damage))


func _show_strike() -> void:
	MeleeSwing.spawn(_main.effects, global_position, _data.attackRange, _data.attackDegrees, facing, Color(_data.color).lightened(0.3))


func _strike_reaches(at: Vector2, target_radius: float) -> bool:
	return MeleeSwing.reaches(_data.attackRange, _data.attackDegrees, facing, at - global_position, target_radius)


## Game: movement or turning in any state but CHASE. `velocity` starts at zero.
## A shooter follows its target while it aims and backs off after the shot.
func _act(direction: Vector2, distance: float, _delta: float) -> void:
	if not shoots():
		return
	if state == State.TELEGRAPH:
		facing = direction
	elif state == State.RECOVER and distance < float(_data.keepDistance):
		velocity = -direction * float(_data.moveSpeed)


## Game: what happens when the time of one of its own states is up. It must enter another state.
func _finish_state(_finished: int) -> void:
	_enter(State.CHASE, 0.0)


func _physics_process(delta: float) -> void:
	_block_show = maxf(_block_show - delta, 0.0)
	_guard_down = maxf(_guard_down - delta, 0.0)
	_looked = facing
	_flash = maxf(_flash - delta, 0.0)
	if not is_alive():
		if _flash <= 0.0:
			queue_free()
		return
	var to_target := _target().global_position - global_position
	var direction := to_target.normalized()
	velocity = Vector2.ZERO
	if state == State.CHASE:
		facing = direction
		if not _main.player.is_alive():
			pass
		elif _can_attack():
			_enter(State.TELEGRAPH, _data.telegraph)
		else:
			velocity = _chase_velocity(direction, delta)
	else:
		_act(direction, to_target.length(), delta)
	if _knockback_left > 0.0:
		velocity += _knockback * minf(_knockback_left / delta, 1.0)
		_knockback_left -= delta
	if _is_rooted():
		velocity = Vector2.ZERO
	move_and_slide()
	_timer -= delta
	if state != State.CHASE and _timer <= 0.0:
		_advance()
	if _data.has("turnDegrees"):
		_turn_slowly(deg_to_rad(_data.turnDegrees) * delta)
	queue_redraw()


## Takes back the instant turn above and goes only `most` of the way.
func _turn_slowly(most: float) -> void:
	var wanted := facing
	facing = _looked
	if state == State.CHASE:
		facing = _looked.rotated(clampf(_looked.angle_to(wanted), -most, most))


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
		_detour_left = (_widest_obstacle() + radius * 2.0) / speed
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
		State.RECOVER, State.STAGGER:
			_enter(State.CHASE, 0.0)
		_:
			_finish_state(state)


func _enter(next: int, duration: float) -> void:
	state = next
	_timer = duration


## Game: the warning under the body, the body's color, and what is drawn over the body.
func _draw_telegraph() -> void:
	if shoots():
		draw_line(Vector2.ZERO, facing * float(_data.attackRange), Color(_palette.telegraph, 0.2), 1.0)
		return
	MeleeSwing.draw_area(self, _data.attackRange, _data.attackDegrees, facing, Color(_palette.telegraph, 0.15))


func _body_color() -> Color:
	var color := Color(_data.color)
	return color.darkened(0.35) if state == State.STAGGER else color


func _draw_over(_body: Rect2) -> void:
	pass


## Game: more bars above this one. Returns the upper end of what was drawn.
func _draw_bars(top: float) -> float:
	_draw_bar(top, float(health) / max_health, Color(_palette.ui))
	return top


## Game: what the icons over its head show, as `StatusIcons.draw_row` takes them.
func statuses() -> Array[Dictionary]:
	return []


func _draw() -> void:
	if state == State.TELEGRAPH:
		_draw_telegraph()
	var body := Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	draw_rect(body, Color.WHITE if _flash > 0.0 else _body_color())
	_draw_over(body)
	if is_guarding():
		_draw_guard()
	if state == State.TELEGRAPH:
		draw_rect(body.grow(2.0), Color(_palette.telegraph), false, 1.0)
	var top := _draw_bars(-radius - 7.0)
	if cast_fraction() > 0.0:
		top -= 6.0
		_draw_cast(top)
	if is_alive():
		StatusIcons.draw_row(self, top - 4.0, statuses())


func _draw_guard() -> void:
	var half := deg_to_rad(_data.guardDegrees) / 2.0
	var shown := _block_show > 0.0
	var color := Color.WHITE if shown else Color(_palette.get("guard", "#dfe6f0"))
	draw_arc(Vector2.ZERO, radius + 4.0, facing.angle() - half, facing.angle() + half, 12, color, 4.0 if shown else 2.0)


func _draw_cast(top: float) -> void:
	var bar := Rect2(-CAST_WIDTH / 2.0, top, CAST_WIDTH, 3.0)
	draw_rect(bar.grow(1.0), Color.BLACK)
	var color := Color.WHITE if _timer <= CAST_WARN else Color(_palette.cast)
	draw_rect(Rect2(bar.position, Vector2(CAST_WIDTH * cast_fraction(), 3.0)), color)


func _draw_bar(y: float, fraction: float, color: Color) -> void:
	var width := radius * 2.0 + 2.0
	var bar := Rect2(-width / 2.0, y, width, BAR_HEIGHT)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(width * fraction, BAR_HEIGHT)), color)
