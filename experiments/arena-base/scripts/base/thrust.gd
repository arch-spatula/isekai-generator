class_name Thrust
extends Node2D
## One straight, narrow attack: a band with round ends from the attacker outward. Like MeleeSwing it both
## decides what it reaches and draws exactly that area.

const FADE_TIME := 0.14

var _length: float
var _width: float
var _direction: Vector2
var _color: Color
var _left: float = FADE_TIME


## Whether a body of `radius` at `offset` from the attacker touches the drawn band.
static func reaches(length: float, width: float, direction: Vector2, offset: Vector2, radius: float) -> bool:
	var end := direction * (length - width / 2.0)
	return Geometry2D.get_closest_point_to_segment(offset, Vector2.ZERO, end).distance_to(offset) <= width / 2.0 + radius


static func spawn(parent: Node, at: Vector2, length: float, width: float, direction: Vector2, color: Color) -> void:
	var thrust := Thrust.new()
	thrust._length = length
	thrust._width = width
	thrust._direction = direction
	thrust._color = color
	thrust.position = at
	parent.add_child(thrust)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var strength := clampf(_left / FADE_TIME, 0.0, 1.0)
	var end := _direction * (_length - _width / 2.0)
	draw_line(Vector2.ZERO, end, Color(_color, 0.6 * strength), _width)
	draw_circle(end, _width / 2.0, Color(_color, 0.6 * strength))
	# The shaft and the point, inside the band.
	var side := _direction.orthogonal() * _width / 2.0
	draw_line(Vector2.ZERO, end, Color(1.0, 1.0, 1.0, strength), 2.0)
	draw_colored_polygon(PackedVector2Array([end - _direction * _width + side, _direction * _length, end - _direction * _width - side]), Color(1.0, 1.0, 1.0, strength))
