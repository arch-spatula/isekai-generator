class_name ArenaPlayer
extends CharacterBody2D
## The player every game starts from: eight-way facing, a combo and a dodge with a wait.
## Each attack of the combo may lunge (`step`, px) the way the player faces during its windup, stopping short of an
## enemy ahead, and may let the player walk while it lasts (`moveScale`, a part of the full speed; 0 roots them).
## An attack with `aimAssist` (degrees) turns, as it lands, toward the enemy least off the facing within that angle,
## so the eight ways can still hit an enemy that stands between two of them.
## Presses are buffered briefly, so one made during a hit stop or a recovery is not lost.
## A game extends this with its own states, numbered from 100, and overrides the functions marked "Game:".

enum State { FREE, WINDUP, ACTIVE, RECOVERY, DODGE, DEAD }

const RADIUS := 5.0
const BUFFER_TIME := 0.2
## Two keys are never let go in the same instant; for this long the one still held does not undo a diagonal.
const DIAGONAL_GRACE := 0.08
## A lunge stops this far short of touching the enemy ahead.
const LUNGE_GAP := 2.0
## An enemy counts as ahead within this angle of the facing, either way.
const LUNGE_CONE := PI / 4.0
## Two enemies closer than this in how far off they are count as equally off, and the nearer is aimed at.
const AIM_TIE := deg_to_rad(2.0)
const HEAL_FLASH_TIME := 0.6
const HEAL_COLOR := Color("#7dff8a")

var facing: Vector2 = Vector2.RIGHT
var health: int
var max_health: int
var state: int = State.FREE
## How much the last heal gave.
var last_heal: int = 0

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
var _heal_left: float = 0.0
var _lunge_left: float = 0.0
var _lunge_speed: float = 0.0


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


## A landed hit; the number shows over the player in the look of its `damage_type`, larger for a critical one.
func take_hit(amount: int, critical: bool = false, damage_type: String = "physical") -> void:
	if not can_be_hit():
		return
	DamageNumber.spawn(_main.effects, global_position + Vector2(0, -RADIUS - 2.0), amount, critical, damage_type, true)
	health = maxi(health - amount, 0)
	_invulnerable = _data.hurtInvulnerable
	_main.shake()
	if health == 0:
		state = State.DEAD
	queue_redraw()


## Heals and shows it: a green `+N` of what was really gained, a ring spreading from the body, and `heal_flash` for
## the HUD to light the part of the health bar that came back.
func heal(amount: int) -> void:
	var gained := mini(amount, max_health - health)
	if gained <= 0 or not is_alive():
		return
	health += gained
	last_heal = gained
	_heal_left = HEAL_FLASH_TIME
	DamageNumber.spawn_heal(_main.effects, global_position + Vector2(0, -RADIUS - 2.0), gained)


## From 1 to 0 while the last heal is still shown.
func heal_flash() -> float:
	return _heal_left / HEAL_FLASH_TIME


## How far the dodge has recharged, from 0 to 1.
func dodge_fraction() -> float:
	var dodge: Dictionary = _data.dodge
	return 1.0 - clampf(_dodge_wait / (float(dodge.duration) + float(dodge.cooldown)), 0.0, 1.0)


## Game: input actions this player answers to.
func _actions() -> Array[String]:
	return ["attack", "dodge"]


## Game: its own timers, every tick.
func _tick(_delta: float) -> void:
	pass


## Game: starts a skill if it can; false keeps the press buffered.
func _use_skill(_action: String) -> bool:
	return false


## Game: what happens when the time of one of its own states is up. It must enter another state.
func _finish_skill(_finished: int) -> void:
	_enter(State.FREE, 0.0)


## Game: states a dodge may cancel, and what else the dodge has to undo. A dodge cancels any part of a swing, so a
## player swinging can still get out of an attack seen coming.
func _can_dodge() -> bool:
	return state == State.FREE or _is_attacking()


func _on_dodge() -> void:
	pass


## Game: whether this state moves along `_step_velocity`.
func _is_stepping() -> bool:
	return state == State.DODGE


## Game: how fast the player walks in this state, as a part of the full speed. While it is above 0 they can turn.
func _walk_scale() -> float:
	if state in [State.WINDUP, State.ACTIVE, State.RECOVERY]:
		return float(_hit.get("moveScale", 0.0))
	return 1.0 if state == State.FREE else 0.0


## This hit's damage, rolled by the player's `spread` and `critChance`: { amount, critical }.
func roll_damage(base: float) -> Dictionary:
	return DamageRoll.roll(base, _data)


## Game: the attack that comes next. The default walks through the combo.
func _next_hit() -> Dictionary:
	_combo_step += 1
	return _combo[_combo_step - 1]


## Game: how strong direct hits are now, how they look, what one does, and what follows a swing.
func _damage_scale() -> float:
	return 1.0


func _swing_color() -> Color:
	return _color.lightened(0.5)


## The attack's `damageType` in the combo data sets how the number looks; it is "physical" when not given.
func _hit_enemy(enemy: ArenaEnemy, damage: int, critical: bool) -> void:
	enemy.hurt(damage, global_position, _hit.interrupts, ArenaEnemy.HIT_PUSH, critical, _hit.get("damageType", "physical"))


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
	_heal_left = maxf(_heal_left - delta, 0.0)
	_tick(delta)
	if not is_alive():
		return
	# In a hit stop no time passes; moving would divide by it.
	if delta <= 0.0:
		return
	var input := _move_input()
	# An attack keeps the way it was aimed even when the player may walk during it.
	if _walk_scale() > 0.0 and not _is_attacking():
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
	if state == State.WINDUP and _lunge_left > 0.0:
		var move := minf(_lunge_left, _lunge_speed * delta)
		_lunge_left -= move
		velocity += facing * move / delta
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
	_lunge_left = _lunge_room(float(_hit.get("step", 0.0)))
	_lunge_speed = _lunge_left / maxf(float(_hit.windup), 0.01)
	_enter(State.WINDUP, _hit.windup)


func _is_attacking() -> bool:
	return state in [State.WINDUP, State.ACTIVE, State.RECOVERY]


## How far a lunge of `step` may go before it would run into the nearest enemy ahead.
func _lunge_room(step: float) -> float:
	var room := step
	for enemy in _main.living_enemies():
		var to_enemy := enemy.global_position - global_position
		if absf(facing.angle_to(to_enemy)) <= LUNGE_CONE:
			room = minf(room, to_enemy.length() - enemy.radius - RADIUS - LUNGE_GAP)
	return maxf(room, 0.0)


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


## The way the current hit goes: at the enemy on the screen least off the facing within `aimAssist` degrees, the
## nearer of two about as far off; the facing when there is none or the hit has no `aimAssist`.
func aim_direction() -> Vector2:
	var cone := deg_to_rad(float(_hit.get("aimAssist", 0.0)))
	var aim := facing
	var best_off := INF
	var best_distance := INF
	for enemy in _main.living_enemies():
		var to_enemy := enemy.global_position - global_position
		var off := absf(facing.angle_to(to_enemy))
		if off > cone or not _main.is_on_screen(enemy.global_position):
			continue
		var tied := absf(off - best_off) <= AIM_TIE
		if (tied and to_enemy.length() < best_distance) or (not tied and off < best_off):
			aim = to_enemy.normalized()
			best_off = off
			best_distance = to_enemy.length()
	return aim


func _resolve_hit() -> void:
	var aim := aim_direction()
	MeleeSwing.spawn(_main.effects, global_position, _hit.range, _hit.arcDegrees, aim, _swing_color())
	_main.sfx.play("swing")
	var struck: Array[ArenaEnemy] = []
	for enemy in _main.living_enemies():
		if MeleeSwing.reaches(_hit.range, _hit.arcDegrees, aim, enemy.global_position - global_position, enemy.radius):
			# Each enemy struck gets its own roll.
			var hit := roll_damage(float(_hit.damage) * _damage_scale())
			_hit_enemy(enemy, hit.amount, hit.critical)
			_main.sfx.play("crit" if hit.critical else "hit")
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
	if _heal_left > 0.0:
		var spread := 1.0 - heal_flash()
		draw_arc(Vector2.ZERO, RADIUS + 2.0 + spread * 12.0, 0.0, TAU, 20, Color(HEAL_COLOR, heal_flash()), 1.5)
