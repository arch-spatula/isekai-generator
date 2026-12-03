class_name MeleeSwing
extends Node2D
## One arc attack, by the player or an enemy: decides what it reaches and draws exactly that area,
## so what is seen is what hits.

const FADE_TIME := 0.12

var _range: float
var _arc_degrees: float
var _facing: Vector2
var _color: Color
var _left: float = FADE_TIME


## Whether a body of `radius` at `offset` from the attacker touches the drawn arc.
static func reaches(reach: float, arc_degrees: float, facing: Vector2, offset: Vector2, radius: float) -> bool:
	var distance := offset.length()
	if distance > reach + radius:
		return false
	if distance <= radius:
		return true
	var slack := asin(radius / distance)
	return absf(facing.angle_to(offset)) <= deg_to_rad(arc_degrees) / 2.0 + slack


static func draw_area(canvas: CanvasItem, reach: float, arc_degrees: float, facing: Vector2, color: Color) -> void:
	var half := deg_to_rad(arc_degrees) / 2.0
	var angle := facing.angle()
	canvas.draw_arc(Vector2.ZERO, reach / 2.0, angle - half, angle + half, 24, color, reach)


static func spawn(parent: Node, at: Vector2, reach: float, arc_degrees: float, facing: Vector2, color: Color) -> void:
	var swing := MeleeSwing.new()
	swing._range = reach
	swing._arc_degrees = arc_degrees
	swing._facing = facing
	swing._color = color
	swing.position = at
	parent.add_child(swing)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_area(self, _range, _arc_degrees, _facing, Color(_color, 0.85 * clampf(_left / FADE_TIME, 0.0, 1.0)))
