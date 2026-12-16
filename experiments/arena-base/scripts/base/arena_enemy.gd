class_name ArenaEnemy
extends CharacterBody2D
## The enemy every game starts from: it walks up to the player around pillars, shows its attack area
## under a white outline, then strikes there. Hits flash it and push it back; a bar shows its health.
## One with a `shotSpeed` keeps its distance and shoots instead.
## While it winds up any attack, a bar over its head fills until the attack lands and its body takes the bar's color
## more and more; for the last moment (`_warn_time()`), the time to dodge or, in a game that has one, to parry, both
## turn to the warning color, white unless the game says otherwise. The bar marks that last stretch from the start, so
## the fill can be seen coming up to it.
## One with `moves` picks its attack each time from that list (a boss, a duelist): every move is a melee attack with its
## own `name`, `attackRange`, `attackDegrees`, `damage`, `telegraph` and `recovery`, and may have a `minRange` it is
## used from, a `weight` (how often it is picked among the moves in reach; 0 for one that only follows another), a
## `damageType`, a `step` (px it lunges forward while winding up, stopping short of its target; a move without moves
## may have one too), and `then`: the move that comes right after it, committed whether the target is still in reach
## or not.
## Being staggered breaks such a chain.
## One with a `phase` grows enraged once its health falls to `phase.at` of the most: its wind-ups and recoveries take
## `phase.pace` of their time, `phase.weights` replaces the weights of the moves named there, its body gets a red rim,
## and ENRAGED rises over it once.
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
## The bar is white for this long before the attack lands, unless the game says otherwise.
const CAST_WARN := 0.2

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
## The move it is winding up or has just made; empty for one without `moves`.
var move: Dictionary = {}
## How many attacks it has started.
var attacks: int = 0
## The move that follows the one just made, by name.
var _chain: String = ""
## How long the attack being wound up takes, fixed as it starts.
var _wind_up: float = 0.0
var _was_enraged: bool = false
## What is left of this wind-up's lunge, in px.
var _lunge_left: float = 0.0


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
## Its number shows over the enemy in the look of its `damage_type`, larger for a critical one.
func hurt(damage: int, from: Vector2, interrupts: bool, push: float = HIT_PUSH, critical: bool = false, damage_type: String = "physical") -> void:
	if not is_alive():
		return
	DamageNumber.spawn(_main.effects, global_position + Vector2(0, -radius - 2.0), damage, critical, damage_type)
	health = maxi(health - damage, 0)
	var away := (global_position - from).normalized()
	if not _is_rooted():
		_knockback = away * push / KNOCKBACK_TIME
		_knockback_left = KNOCKBACK_TIME
	if interrupts and state == State.TELEGRAPH:
		_enter(State.STAGGER, _main.balance.interruptStagger)
	_main.show_hit(global_position, away)
	_after_damage()


## Damage that is not a direct hit: no push, spark, freeze, shake or number.
func hurt_quietly(amount: int) -> void:
	if not is_alive():
		return
	health = maxi(health - amount, 0)
	_after_damage()


## This attack's damage, rolled by the enemy's `spread` and `critChance`: { amount, critical }.
func roll_damage() -> Dictionary:
	return DamageRoll.roll(float(attack().damage), _data)


## The attack it is winding up or has just made: its move, or the one in its own data.
func attack() -> Dictionary:
	return move if not move.is_empty() else _data


## The moves it may start at `distance` from its target's body.
func moves_in_reach(distance: float) -> Array[Dictionary]:
	var reach: Array[Dictionary] = []
	for each: Dictionary in _data.get("moves", []):
		if weight_of(each) > 0.0 and distance <= float(each.attackRange) and distance >= float(each.get("minRange", 0.0)):
			reach.append(each)
	return reach


func enraged() -> bool:
	return _data.has("phase") and health <= max_health * float(_data.phase.at)


## How much of their time its wind-ups and recoveries take now.
func pace() -> float:
	return float(_data.phase.pace) if enraged() else 1.0


## How often `each` is picked now among the moves in reach.
func weight_of(each: Dictionary) -> float:
	if enraged() and _data.phase.get("weights", {}).has(each.name):
		return float(_data.phase.weights[each.name])
	return float(each.get("weight", 1.0))


## Its own color, for whatever points at it.
func color() -> Color:
	return Color(_data.color)


## The current attack's `damageType`, else the enemy's, "physical" when neither is given.
func damage_type() -> String:
	return attack().get("damageType", _data.get("damageType", "physical"))


func shoots() -> bool:
	return _data.has("shotSpeed")


## How far it is on the way to its attack, from 0 to 1; 0 when it is not winding one up.
func cast_fraction() -> float:
	return clampf(1.0 - _timer / _telegraph_time(), 0.0, 1.0) if state == State.TELEGRAPH else 0.0


## Where on the bar, from 0 to 1, the last moment begins.
func warn_zone() -> float:
	return clampf(1.0 - _warn_time() / _telegraph_time(), 0.0, 1.0)


## Whether the attack is in its last moment, when the bar is white.
func is_warning() -> bool:
	return state == State.TELEGRAPH and _timer <= _warn_time()


## Game: how long the attack being wound up takes, how long before it lands the bar warns, and the bar's colors.
func _telegraph_time() -> float:
	return _wind_up if _wind_up > 0.0 else float(attack().telegraph)


func _warn_time() -> float:
	return CAST_WARN


func _cast_color() -> Color:
	return Color(_palette.cast)


func _cast_warn_color() -> Color:
	return Color.WHITE


func _after_damage() -> void:
	_flash = FLASH_TIME
	if health == 0 and state != State.DEAD:
		state = State.DEAD
		collision_layer = 0
		_main.enemy_beaten(self, _data)
	elif enraged() and not _was_enraged:
		# Growing enraged shows at once.
		_was_enraged = true
		_main.shake()
		var word := DamageNumber.spawn(_main.effects, global_position + Vector2(0, -radius - 10.0), 0, true)
		word.text = "ENRAGED"
		word._fill = _enraged_color()
	queue_redraw()


## Game: whether something keeps it from moving at all.
func _is_rooted() -> bool:
	return false


## Game: the width of the widest thing it may have to walk around.
func _widest_obstacle() -> float:
	return Room.TILE


## Game: what it walks to, faces and attacks: the nearest of the player's side.
func _target() -> Node2D:
	var nearest: Node2D = _main.player
	var best := INF
	for friend in _main.friends():
		var distance := friend.global_position.distance_to(global_position)
		if distance < best:
			nearest = friend
			best = distance
	return nearest


## Game: whether it may start an attack from here. Never on the player from off the screen, where it could not be
## seen coming; on the rest of the player's side it may, and the HUD's arrow shows where. A shooter also needs a line
## clear of walls.
func _can_attack() -> bool:
	if _target() == _main.player and not _main.is_on_screen(global_position):
		return false
	if _data.has("moves"):
		return _chain != "" or not moves_in_reach(_reach_to_target()).is_empty()
	if shoots():
		var query := PhysicsRayQueryParameters2D.create(global_position, _target().global_position, 1)
		if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			return false
	return global_position.distance_to(_target().global_position) <= float(_data.attackRange)


func _pick_move() -> Dictionary:
	var moves: Array = _data.moves
	if _chain != "":
		var following: Dictionary = moves.filter(func(each: Dictionary) -> bool: return each.name == _chain)[0]
		_chain = ""
		return following
	var reach := moves_in_reach(_reach_to_target())
	if reach.is_empty():
		return moves[0]
	var total := 0.0
	for each in reach:
		total += weight_of(each)
	var roll := randf() * total
	for each in reach:
		roll -= weight_of(each)
		if roll <= 0.0:
			return each
	return reach[-1]


## How far its target's body is: the distance less the target's size, and 0 when they overlap.
func _reach_to_target() -> float:
	var target := _target()
	return maxf(global_position.distance_to(target.global_position) - Arena.body_radius(target), 0.0)


func _enraged_color() -> Color:
	return Color(_palette.get("enraged", "#ff3a2a"))


## Game: the attack itself, when the telegraph is over.
func _strike() -> void:
	var hit := roll_damage()
	if shoots():
		var shot := Shot.spawn(_main, global_position, facing, _data)
		shot.damage = hit.amount
		shot.critical = hit.critical
		return
	_show_strike()
	for friend in _main.friends():
		if _strike_reaches(friend.global_position, Arena.body_radius(friend)):
			friend.take_hit(hit.amount, hit.critical, damage_type())


func _show_strike() -> void:
	MeleeSwing.spawn(_main.effects, global_position, attack().attackRange, attack().attackDegrees, facing, Color(_data.color).lightened(0.3))


func _strike_reaches(at: Vector2, target_radius: float) -> bool:
	return MeleeSwing.reaches(attack().attackRange, attack().attackDegrees, facing, at - global_position, target_radius)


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
		if state == State.TELEGRAPH and _lunge_left > 0.0 and delta > 0.0:
			var move_by := minf(_lunge_left, _lunge_left / maxf(_timer, delta) * delta)
			_lunge_left -= move_by
			velocity += facing * move_by / delta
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


## Entering a wind-up picks the move and fixes its time, slowed or quickened by the phase; a move with `then` is
## followed at once; a stagger breaks the chain.
func _enter(next: int, duration: float) -> void:
	if next == State.TELEGRAPH:
		attacks += 1
		if _data.has("moves"):
			move = _pick_move()
		_wind_up = float(attack().telegraph) * pace()
		duration = _wind_up
		# A gap of 2 px is kept to the target's body.
		_lunge_left = clampf(_reach_to_target() - radius - 2.0, 0.0, float(attack().get("step", 0.0)))
	elif next == State.RECOVER and state == State.TELEGRAPH:
		duration = float(attack().recovery) * pace()
		if move.has("then"):
			_chain = move.then
			duration = 0.05
	elif next == State.STAGGER:
		_chain = ""
	state = next
	_timer = duration


## Game: the warning under the body, the body's color, and what is drawn over the body.
func _draw_telegraph() -> void:
	if shoots():
		draw_line(Vector2.ZERO, facing * float(_data.attackRange), Color(_palette.telegraph, 0.2), 1.0)
		return
	MeleeSwing.draw_area(self, attack().attackRange, attack().attackDegrees, facing, Color(_palette.telegraph, 0.15))


func _body_color() -> Color:
	var color := Color(_data.color)
	if state == State.STAGGER:
		return color.darkened(0.35)
	if state == State.TELEGRAPH:
		color = color.lerp(_cast_color(), 0.3 + 0.6 * cast_fraction())
		if is_warning():
			color = color.lerp(_cast_warn_color(), 0.7)
	return color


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
	if enraged() and is_alive():
		draw_rect(body.grow(1.0), _enraged_color(), false, 1.0)
	if state == State.TELEGRAPH:
		draw_rect(body.grow(2.0), Color(_palette.telegraph), false, 1.0)
	var top := _draw_bars(-radius - 7.0)
	if cast_fraction() > 0.0:
		top -= 6.0
		_draw_cast(top)
	if is_alive():
		StatusIcons.draw_row(self, top - 4.0, statuses())


func _draw_cast(top: float) -> void:
	var bar := Rect2(-CAST_WIDTH / 2.0, top, CAST_WIDTH, 3.0)
	draw_rect(bar.grow(1.0), Color.BLACK)
	# The last stretch, marked ahead of the fill.
	var zone := CAST_WIDTH * warn_zone()
	draw_rect(Rect2(bar.position + Vector2(zone, 0), Vector2(CAST_WIDTH - zone, 3.0)), Color(_cast_warn_color(), 0.3))
	var color := _cast_warn_color() if is_warning() else _cast_color()
	draw_rect(Rect2(bar.position, Vector2(CAST_WIDTH * cast_fraction(), 3.0)), color)
	draw_line(bar.position + Vector2(zone, -1), bar.position + Vector2(zone, 4), _cast_warn_color(), 1.0)


func _draw_bar(y: float, fraction: float, color: Color) -> void:
	var width := radius * 2.0 + 2.0
	var bar := Rect2(-width / 2.0, y, width, BAR_HEIGHT)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(width * fraction, BAR_HEIGHT)), color)
