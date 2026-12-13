class_name Shot
extends Node2D
## A straight shot by an enemy. It stops at walls, at whatever the game puts in its way, and at the first of the
## player's side it touches that can be hit (not the player while dodging).

const LIFETIME := 3.0

var velocity: Vector2
var damage: int
var radius: float
var critical: bool = false
var damage_type: String

var _main: Arena
var _color: Color
var _life: float = LIFETIME


## `data` is the enemy's: `shotSpeed`, `shotRadius`, `damage`, `color` or `shotColor` for one of its own, and `damageType`.
static func spawn(main: Arena, at: Vector2, direction: Vector2, data: Dictionary) -> Shot:
	var shot := Shot.new()
	shot._main = main
	shot.velocity = direction * float(data.shotSpeed)
	shot.damage = int(data.damage)
	shot.radius = data.shotRadius
	shot.damage_type = data.get("damageType", "physical")
	shot._color = Color(data.get("shotColor", data.color))
	shot.position = at
	main.effects.add_child(shot)
	return shot


func _physics_process(delta: float) -> void:
	var next := position + velocity * delta
	if _main.stops_shot(self, next):
		queue_free()
		return
	position = next
	_life -= delta
	if _life <= 0.0 or _main.room.is_wall(position):
		queue_free()
	else:
		for friend in _main.friends():
			if friend.global_position.distance_to(position) <= radius + Arena.body_radius(friend) and friend.can_be_hit():
				friend.take_hit(damage, critical, damage_type)
				queue_free()
				return


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, _color)
	draw_circle(Vector2.ZERO, radius / 2.0, Color.WHITE)
	draw_line(Vector2.ZERO, -velocity.normalized() * maxf(radius * 3.0, 10.0), Color(_color, 0.4), radius)
