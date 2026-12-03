class_name EmberShot
extends Node2D
## A straight shot. It stops at walls, at the raised shield, and at the player unless they are dodging.

const LIFETIME := 3.0

var _main: CombatRoom
var _velocity: Vector2
var _damage: int
var _radius: float
var _color: Color
var _life: float = LIFETIME


static func spawn(main: CombatRoom, at: Vector2, velocity: Vector2, damage: int, radius: float, color: Color) -> void:
	var shot := EmberShot.new()
	shot._main = main
	shot._velocity = velocity
	shot._damage = damage
	shot._radius = radius
	shot._color = color
	shot.position = at
	main.effects.add_child(shot)


func _physics_process(delta: float) -> void:
	var next := position + _velocity * delta
	var ahead := next + _velocity.normalized() * _radius
	if _main.shield.crossing(position, ahead) != null:
		_main.shield.absorb(_damage)
		queue_free()
		return
	position = next
	_life -= delta
	if _life <= 0.0 or _main.room.is_wall(position):
		queue_free()
	elif _main.player.global_position.distance_to(position) <= _radius + Player.RADIUS and _main.player.can_be_hit():
		_main.player.take_hit(_damage)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, _radius, _color)
	draw_circle(Vector2.ZERO, _radius / 2.0, Color.WHITE)
	draw_line(Vector2.ZERO, -_velocity.normalized() * _radius * 3.0, Color(_color, 0.4), _radius)
