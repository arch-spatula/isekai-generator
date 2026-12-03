class_name Player
extends CharacterBody2D
## The player: four-way facing, a three-hit combo, a dodge, the chain button, the shield, and the purge.
## For a moment after the shield blocks something, the next attack is the stronger retribution.
## Presses are buffered briefly, so one made during a hit stop or a recovery is not lost.

enum State { FREE, WINDUP, ACTIVE, RECOVERY, DODGE, THROW, MISS, LEAP, RAISE, PURGE, PURGE_RECOVERY, DEAD }

const RADIUS := 5.0
const BUFFER_TIME := 0.2
const ACTIONS: Array[String] = ["attack", "dodge", "chain", "shield", "purge"]

var facing: Vector2 = Vector2.RIGHT
var health: int
var max_health: int
var state: State = State.FREE

var _main: CombatRoom
var _data: Dictionary
var _combo: Array
var _color: Color
var _timer: float = 0.0
var _combo_step: int = 0
var _hit: Dictionary = {}
var _retribution_left: float = 0.0
var _queued_attack: bool = false
var _buffered: String = ""
var _buffer_left: float = 0.0
var _invulnerable: float = 0.0
var _dodge_wait: float = 0.0
var _step_velocity: Vector2 = Vector2.ZERO


func setup(main: CombatRoom, balance: Dictionary) -> void:
	_main = main
	_data = balance.player
	_combo = balance.combo
	_color = Color(balance.palette.player)
	max_health = int(_data.maxHealth)
	health = max_health
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2.ONE * RADIUS * 2.0
	shape.shape = rect
	add_child(shape)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1


func is_alive() -> bool:
	return state != State.DEAD


func press(action: String) -> void:
	_buffered = action
	_buffer_left = BUFFER_TIME


func can_be_hit() -> bool:
	return is_alive() and _invulnerable <= 0.0


func take_hit(amount: int) -> void:
	if not can_be_hit():
		return
	health = maxi(health - amount, 0)
	_invulnerable = _data.hurtInvulnerable
	_main.shake()
	if health == 0:
		state = State.DEAD
	queue_redraw()


func ready_retribution() -> void:
	_retribution_left = _main.balance.retribution.window


## From 1 to 0 while the next attack would be a retribution.
func retribution_fraction() -> float:
	return _retribution_left / float(_main.balance.retribution.window)


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)


## Scars lower the maximum to a fraction of the starting one.
func limit_health(fraction: float) -> void:
	max_health = roundi(float(_data.maxHealth) * fraction)
	health = mini(health, max_health)


## How far the dodge has recharged, from 0 to 1.
func dodge_fraction() -> float:
	var dodge: Dictionary = _data.dodge
	return 1.0 - clampf(_dodge_wait / (float(dodge.duration) + float(dodge.cooldown)), 0.0, 1.0)


func enter_throw(duration: float) -> void:
	_enter(State.THROW, duration)


func enter_miss(duration: float) -> void:
	_enter(State.MISS, duration)


func leap(motion: Vector2, duration: float) -> void:
	_step_velocity = motion / duration
	_enter(State.LEAP, duration)


func _unhandled_input(event: InputEvent) -> void:
	for action in ACTIONS:
		if event.is_action_pressed(action):
			press(action)


func _physics_process(delta: float) -> void:
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	_retribution_left = maxf(_retribution_left - delta, 0.0)
	if not is_alive():
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if state == State.FREE:
		_update_facing(input)
	_use_buffer(input)
	_buffer_left -= delta
	match state:
		State.FREE:
			velocity = input * float(_data.moveSpeed)
		State.DODGE, State.LEAP:
			# The last tick covers only the time that is left, so the step ends where it was aimed.
			velocity = _step_velocity * clampf(_timer / delta, 0.0, 1.0)
		_:
			velocity = Vector2.ZERO
	move_and_slide()
	_advance(delta)
	queue_redraw()


func _use_buffer(input: Vector2) -> void:
	if _buffered == "" or _buffer_left <= 0.0:
		_buffered = ""
		return
	var used := true
	if _buffered == "dodge" and _dodge_wait <= 0.0 and state in [State.FREE, State.WINDUP, State.THROW, State.RAISE]:
		_start_dodge(input)
	elif _buffered == "attack" and state == State.FREE:
		_combo_step = 0
		_begin_hit(input)
	elif _buffered == "attack" and state in [State.WINDUP, State.ACTIVE, State.RECOVERY]:
		_queued_attack = true
	elif _buffered == "chain" and state == State.FREE:
		_main.chain.press()
	elif _buffered == "shield" and state == State.FREE and _main.shield.can_raise():
		_enter(State.RAISE, _main.balance.shield.windup)
	elif _buffered == "purge" and state == State.FREE and _main.heat.can_purge():
		_enter(State.PURGE, _main.balance.heat.purge.windup)
	else:
		used = false
	if used:
		_buffered = ""


func _start_dodge(input: Vector2) -> void:
	_main.chain.cancel_throw()
	_queued_attack = false
	var dodge: Dictionary = _data.dodge
	var direction := input.normalized() if input != Vector2.ZERO else facing
	_step_velocity = direction * float(dodge.distance) / float(dodge.duration)
	_invulnerable = maxf(_invulnerable, dodge.invulnerable)
	_dodge_wait = float(dodge.duration) + float(dodge.cooldown)
	_enter(State.DODGE, dodge.duration)


func _begin_hit(input: Vector2) -> void:
	_update_facing(input)
	_queued_attack = false
	if _retribution_left > 0.0:
		_retribution_left = 0.0
		_hit = _main.balance.retribution
		_combo_step = 0
	else:
		_hit = _combo[_combo_step]
		_combo_step += 1
	_enter(State.WINDUP, _hit.windup)


func _advance(delta: float) -> void:
	if state == State.FREE:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	match state:
		State.WINDUP:
			_resolve_hit()
			_enter(State.ACTIVE, _hit.active)
		State.ACTIVE:
			_enter(State.RECOVERY, _hit.recovery)
		State.RECOVERY:
			if _queued_attack and _combo_step < _combo.size():
				_begin_hit(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
			else:
				_enter(State.FREE, 0.0)
		State.THROW:
			_enter(State.FREE, 0.0)
			_main.chain.finish_throw()
		State.RAISE:
			_main.shield.raise(global_position + facing * float(_main.balance.shield.distance), facing)
			_main.heat.add(int(_main.balance.heat.perShield))
			_enter(State.FREE, 0.0)
		State.PURGE:
			_resolve_purge()
			_enter(State.PURGE_RECOVERY, _main.balance.heat.purge.recovery)
		_:
			_enter(State.FREE, 0.0)


func _enter(next: State, duration: float) -> void:
	state = next
	_timer = duration


func _resolve_hit() -> void:
	var hit := _hit
	var is_retribution: bool = hit == _main.balance.retribution
	var color := Color(_main.balance.palette.retribution) if is_retribution else _color.lightened(0.5)
	MeleeSwing.spawn(_main.effects, global_position, hit.range, hit.arcDegrees, facing, color)
	var damage := roundi(float(hit.damage) * _main.heat.multiplier())
	var gained := 0
	var ember_gained := 0
	for enemy in _main.living_enemies():
		if MeleeSwing.reaches(hit.range, hit.arcDegrees, facing, enemy.global_position - global_position, enemy.radius):
			enemy.take_hit(damage, hit.armorScale, global_position, hit.interrupts, Enemy.HIT_PUSH, is_retribution)
			gained = int(_main.balance.heat.perSwing)
			if enemy.type == "ember":
				ember_gained = int(_main.balance.heat.perEmberHit)
	if not is_retribution:
		_main.heat.add(gained + ember_gained)


func _resolve_purge() -> void:
	var purge: Dictionary = _main.balance.heat.purge
	var damage := roundi(float(purge.damage) * _main.heat.multiplier())
	MeleeSwing.spawn(_main.effects, global_position, purge.radius, 360.0, facing, Color(_main.balance.palette.purge))
	for enemy in _main.living_enemies():
		if MeleeSwing.reaches(purge.radius, 360.0, facing, enemy.global_position - global_position, enemy.radius):
			enemy.take_hit(damage, 1.0, global_position, true, purge.push)
	heal(_main.heat.purge())


func _update_facing(input: Vector2) -> void:
	if input == Vector2.ZERO:
		return
	if absf(input.x) >= absf(input.y):
		facing = Vector2(signf(input.x), 0.0)
	else:
		facing = Vector2(0.0, signf(input.y))


func _draw() -> void:
	var body := _main.heat_color(_color)
	if not is_alive():
		body = body.darkened(0.6)
	elif _invulnerable > 0.0:
		body.a = 0.5
	if state == State.PURGE:
		var purge: Dictionary = _main.balance.heat.purge
		var grown := 1.0 - clampf(_timer / float(purge.windup), 0.0, 1.0)
		draw_arc(Vector2.ZERO, float(purge.radius) * grown, 0.0, TAU, 32, Color(_main.balance.palette.purge), 1.0)
	if _retribution_left > 0.0:
		draw_circle(Vector2.ZERO, RADIUS + 5.0, Color(_main.balance.palette.retribution, 0.45))
	draw_rect(Rect2(-Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2.0), body)
	draw_line(Vector2.ZERO, facing * (RADIUS + 4.0), body, 2.0)
