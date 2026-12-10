class_name ArenaPlayer
extends CharacterBody2D
## The player every game starts from: eight-way facing, a combo and a dodge with a wait.
## Presses are buffered briefly, so one made during a hit stop or a recovery is not lost.
## A game extends this with its own states, numbered from 100, and overrides the functions marked "Game:".

enum State { FREE, WINDUP, ACTIVE, RECOVERY, DODGE, DEAD }

const RADIUS := 5.0
const BUFFER_TIME := 0.2
## Two keys are never let go in the same instant; for this long the one still held does not undo a diagonal.
const DIAGONAL_GRACE := 0.08

var facing: Vector2 = Vector2.RIGHT
var health: int
var max_health: int
var state: int = State.FREE

var _main: Arena
var _data: Dictionary
var _combo: Array
var _color: Color
var _timer: float = 0.0
var _combo_step: int = 0
var _hit: Dictionary = {}
var _queued_attack: bool = false
var _buffered: String = ""
var _buffer_left: float = 0.0
var _invulnerable: float = 0.0
var _dodge_wait: float = 0.0
var _diagonal_left: float = 0.0
var _step_velocity: Vector2 = Vector2.ZERO


func setup(main: Arena, balance: Dictionary) -> void:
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


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)


## How far the dodge has recharged, from 0 to 1.
func dodge_fraction() -> float:
	var dodge: Dictionary = _data.dodge
	return 1.0 - clampf(_dodge_wait / (float(dodge.duration) + float(dodge.cooldown)), 0.0, 1.0)


## Game: input actions this player answers to.
func _actions() -> Array[String]:
	return ["attack", "dodge"]


## The enemy an attack that reaches `reach` px is turned to, or null: of those within `aimDegrees` to either side
## of the facing and not behind a wall, the one that needs the least turning.
func aimed_enemy(reach: float) -> ArenaEnemy:
	if not _data.has("aimDegrees"):
		return null
	var best: ArenaEnemy = null
	var least := deg_to_rad(_data.aimDegrees) + 0.001
	for enemy in _main.living_enemies():
		var offset := enemy.global_position - global_position
		var angle := absf(facing.angle_to(offset))
		if angle < least and offset.length() <= reach + enemy.radius and _sees(enemy.global_position):
			best = enemy
			least = angle
	return best


## The direction of such an attack. Without `aimDegrees` in the player's data it is always the facing.
func aim(reach: float) -> Vector2:
	var enemy := aimed_enemy(reach)
	return facing if enemy == null else (enemy.global_position - global_position).normalized()


func _sees(at: Vector2) -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, at, 1)).is_empty()


## Game: its own timers, every tick.
func _tick(_delta: float) -> void:
	pass


## Game: starts a skill if it can; false keeps the press buffered.
func _use_skill(_action: String) -> bool:
	return false


## Game: what happens when the time of one of its own states is up. It must enter another state.
func _finish_skill(_finished: int) -> void:
	_enter(State.FREE, 0.0)


## Game: states a dodge may cancel, and what else the dodge has to undo.
func _can_dodge() -> bool:
	return state in [State.FREE, State.WINDUP]


func _on_dodge() -> void:
	pass


## Game: whether this state moves along `_step_velocity`.
func _is_stepping() -> bool:
	return state == State.DODGE


## Game: how fast the player walks in this state, as a part of the full speed. While it is above 0 they can turn.
func _walk_scale() -> float:
	return 1.0 if state == State.FREE else 0.0


## Game: the attack that comes next. The default walks through the combo.
func _next_hit() -> Dictionary:
	_combo_step += 1
	return _combo[_combo_step - 1]


## Game: how strong direct hits are now, how they look, what one does, and what follows a swing.
func _damage_scale() -> float:
	return 1.0


func _swing_color() -> Color:
	return _color.lightened(0.5)


func _hit_enemy(enemy: ArenaEnemy, damage: int) -> void:
	if enemy.blocks(global_position):
		enemy.show_block(global_position)
	else:
		enemy.hurt(damage, global_position, _hit.interrupts)


func _after_swing(_struck: Array[ArenaEnemy]) -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	for action in _actions():
		if event.is_action_pressed(action):
			press(action)


func _physics_process(delta: float) -> void:
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	_diagonal_left = maxf(_diagonal_left - delta, 0.0)
	_tick(delta)
	if not is_alive():
		return
	var input := _move_input()
	if _walk_scale() > 0.0:
		_update_facing(input)
	_use_buffer(input)
	_buffer_left -= delta
	if _walk_scale() > 0.0:
		velocity = input * float(_data.moveSpeed) * _walk_scale()
	elif _is_stepping():
		# The last tick covers only the time that is left, so the step ends where it was aimed.
		velocity = _step_velocity * clampf(_timer / delta, 0.0, 1.0)
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	_advance(delta)
	queue_redraw()


func _move_input() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _use_buffer(input: Vector2) -> void:
	if _buffered == "" or _buffer_left <= 0.0:
		_buffered = ""
		return
	var used := true
	if _buffered == "dodge":
		used = _dodge_wait <= 0.0 and _can_dodge()
		if used:
			_start_dodge(input)
	elif _buffered == "attack":
		if state == State.FREE:
			_combo_step = 0
			_begin_hit(input)
		elif state in [State.WINDUP, State.ACTIVE, State.RECOVERY]:
			_queued_attack = true
		else:
			used = false
	else:
		used = _use_skill(_buffered)
	if used:
		_buffered = ""


func _start_dodge(input: Vector2) -> void:
	_on_dodge()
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
	_hit = _next_hit()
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
				_begin_hit(_move_input())
			else:
				_enter(State.FREE, 0.0)
		State.DODGE:
			_enter(State.FREE, 0.0)
		_:
			_finish_skill(state)


func _enter(next: int, duration: float) -> void:
	state = next
	_timer = duration


## A hit with a `width` is a thrust, one with `arcDegrees` a swing.
func _resolve_hit() -> void:
	var direction := aim(_hit.range)
	var thrusts := _hit.has("width")
	if thrusts:
		Thrust.spawn(_main.effects, global_position, _hit.range, _hit.width, direction, _swing_color())
	else:
		MeleeSwing.spawn(_main.effects, global_position, _hit.range, _hit.arcDegrees, direction, _swing_color())
	var damage := roundi(float(_hit.damage) * _damage_scale())
	var struck: Array[ArenaEnemy] = []
	for enemy in _main.living_enemies():
		var offset := enemy.global_position - global_position
		if Thrust.reaches(_hit.range, _hit.width, direction, offset, enemy.radius) if thrusts else MeleeSwing.reaches(_hit.range, _hit.arcDegrees, direction, offset, enemy.radius):
			_hit_enemy(enemy, damage)
			struck.append(enemy)
	_after_swing(struck)


func _update_facing(input: Vector2) -> void:
	if input == Vector2.ZERO:
		return
	var wanted := Vector2.from_angle(snappedf(input.angle(), PI / 4.0)).round()
	if wanted.x != 0.0 and wanted.y != 0.0:
		_diagonal_left = DIAGONAL_GRACE
	elif _diagonal_left > 0.0 and wanted.dot(facing) > 0.0:
		return
	facing = wanted.normalized()


## Game: the body's color, and anything drawn under the body.
func _body_color() -> Color:
	return _color


func _draw_under() -> void:
	pass


func _draw() -> void:
	var body := _body_color()
	if not is_alive():
		body = body.darkened(0.6)
	elif _invulnerable > 0.0:
		body.a = 0.5
	_draw_under()
	draw_rect(Rect2(-Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2.0), body)
	draw_line(Vector2.ZERO, facing * (RADIUS + 4.0), body, 2.0)
