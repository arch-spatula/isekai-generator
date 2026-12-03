class_name ArenaEnemy
extends CharacterBody2D
## The enemy every game starts from: it walks up to the player around pillars, shows its attack area
## under a white outline, then strikes there. Hits flash it and push it back; a bar shows its health.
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


## Game: whether it may start an attack from here.
func _can_attack() -> bool:
	return global_position.distance_to(_main.player.global_position) <= float(_data.attackRange)


## Game: the attack itself, when the telegraph is over.
func _strike() -> void:
	_show_strike()
	if _strike_reaches(_main.player.global_position, ArenaPlayer.RADIUS):
		_main.player.take_hit(int(_data.damage))


func _show_strike() -> void:
	MeleeSwing.spawn(_main.effects, global_position, _data.attackRange, _data.attackDegrees, facing, Color(_data.color).lightened(0.3))


func _strike_reaches(at: Vector2, target_radius: float) -> bool:
	return MeleeSwing.reaches(_data.attackRange, _data.attackDegrees, facing, at - global_position, target_radius)


## Game: movement or turning in any state but CHASE. `velocity` starts at zero.
func _act(_direction: Vector2, _distance: float, _delta: float) -> void:
	pass


## Game: what happens when the time of one of its own states is up. It must enter another state.
func _finish_state(_finished: int) -> void:
	_enter(State.CHASE, 0.0)


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	if not is_alive():
		if _flash <= 0.0:
			queue_free()
		return
	var to_player := _main.player.global_position - global_position
	var direction := to_player.normalized()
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
		_act(direction, to_player.length(), delta)
	if _knockback_left > 0.0:
		velocity += _knockback * minf(_knockback_left / delta, 1.0)
		_knockback_left -= delta
	if _is_rooted():
		velocity = Vector2.ZERO
	move_and_slide()
	_timer -= delta
	if state != State.CHASE and _timer <= 0.0:
		_advance()
	queue_redraw()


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


## Game: the warning under the body, the body's color, what is drawn over the body, and more bars.
func _draw_telegraph() -> void:
	MeleeSwing.draw_area(self, _data.attackRange, _data.attackDegrees, facing, Color(_palette.telegraph, 0.15))


func _body_color() -> Color:
	var color := Color(_data.color)
	return color.darkened(0.35) if state == State.STAGGER else color


func _draw_over(_body: Rect2) -> void:
	pass


func _draw_bars(top: float) -> void:
	_draw_bar(top, float(health) / max_health, Color(_palette.ui))


func _draw() -> void:
	if state == State.TELEGRAPH:
		_draw_telegraph()
	var body := Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	draw_rect(body, Color.WHITE if _flash > 0.0 else _body_color())
	_draw_over(body)
	if state == State.TELEGRAPH:
		draw_rect(body.grow(2.0), Color(_palette.telegraph), false, 1.0)
	_draw_bars(-radius - 7.0)


func _draw_bar(y: float, fraction: float, color: Color) -> void:
	var width := radius * 2.0 + 2.0
	var bar := Rect2(-width / 2.0, y, width, BAR_HEIGHT)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(width * fraction, BAR_HEIGHT)), color)
