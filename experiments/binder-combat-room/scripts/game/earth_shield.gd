class_name EarthShield
extends StaticBody2D
## The wall the player raises. Enemies and their attacks stop at it; the player and the chain pass.
## There is one; it stands until its time or durability runs out, and then has to recharge.

const LAYER := 8
const THICKNESS := 6.0
const PULSE_TIME := 0.12

var durability: int = 0

var _main: CombatRoom
var _data: Dictionary
var _color: Color
var _time_left: float = 0.0
var _wait: float = 0.0
var _pulse: float = 0.0
var _shape: CollisionShape2D


func setup(main: CombatRoom, balance: Dictionary) -> void:
	_main = main
	_data = balance.shield
	_color = Color(balance.palette.shield)
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(THICKNESS, _data.width)
	_shape.shape = rect
	_shape.disabled = true
	add_child(_shape)
	collision_layer = LAYER
	collision_mask = 0


func is_standing() -> bool:
	return durability > 0


func can_raise() -> bool:
	return not is_standing() and _wait <= 0.0


## From 0 to 1: how much of the standing time is left.
func standing_fraction() -> float:
	return _time_left / float(_data.time) if is_standing() else 0.0


## From 1 to 0 while it recharges.
func wait_fraction() -> float:
	return _wait / float(_data.cooldown)


func raise(at: Vector2, facing: Vector2) -> void:
	position = at
	rotation = facing.angle()
	durability = int(_data.durability)
	_time_left = _data.time
	_shape.set_deferred("disabled", false)
	queue_redraw()


## Where the way from `from` to `to` meets the standing wall, or null.
func crossing(from: Vector2, to: Vector2) -> Variant:
	if not is_standing():
		return null
	var half := Vector2.from_angle(rotation).orthogonal() * float(_data.width) / 2.0
	return Geometry2D.segment_intersects_segment(from, to, position - half, position + half)


func absorb(damage: int) -> void:
	durability = maxi(durability - damage, 0)
	_pulse = PULSE_TIME
	_main.binder.ready_retribution()
	if durability == 0:
		_fall()
	queue_redraw()


func _fall() -> void:
	durability = 0
	_wait = _data.cooldown
	_shape.set_deferred("disabled", true)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_pulse = maxf(_pulse - delta, 0.0)
	if is_standing():
		_time_left -= delta
		if _time_left <= 0.0:
			_fall()
		queue_redraw()
	else:
		_wait = maxf(_wait - delta, 0.0)


func _draw() -> void:
	if not is_standing():
		return
	var width := float(_data.width)
	var wall := Rect2(-THICKNESS / 2.0, -width / 2.0, THICKNESS, width)
	draw_rect(wall, Color.WHITE if _pulse > 0.0 else _color.darkened(0.6))
	var kept := width * durability / float(_data.durability)
	if _pulse <= 0.0:
		draw_rect(Rect2(-THICKNESS / 2.0, -kept / 2.0, THICKNESS, kept), _color)
