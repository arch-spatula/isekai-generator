class_name MeleeSwing
extends Node2D
## One melee attack: decides what it reaches and draws exactly that area, so what is seen is what hits.

const FADE_TIME := 0.12

var _form: Dictionary
var _facing: Vector2
var _color: Color
var _left: float = FADE_TIME


## Whether an enemy at `offset` from the attacker is touched by the form's drawn area.
static func reaches(form: Dictionary, facing: Vector2, offset: Vector2) -> bool:
	var reach := float(form.range) + Enemy.RADIUS
	match form.shape:
		"thrust":
			var along := offset.dot(facing)
			var side := absf(offset.dot(facing.orthogonal()))
			return along >= 0.0 and along <= reach and side <= float(form.width) / 2.0 + Enemy.RADIUS
		"arc":
			return offset.length() <= reach and absf(rad_to_deg(facing.angle_to(offset))) <= float(form.arcDegrees) / 2.0
		"area":
			return (offset - facing * float(form.range)).length() <= float(form.radius) + Enemy.RADIUS
	return false


func setup(form: Dictionary, facing: Vector2, color: Color) -> void:
	_form = form
	_facing = facing
	_color = color


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var color := Color(_color, 0.9 * clampf(_left / FADE_TIME, 0.0, 1.0))
	var length := float(_form.range)
	match _form.shape:
		"thrust":
			draw_line(Vector2.ZERO, _facing * length, color, float(_form.width))
		"arc":
			var half := deg_to_rad(float(_form.arcDegrees)) / 2.0
			var angle := _facing.angle()
			draw_arc(Vector2.ZERO, length / 2.0, angle - half, angle + half, 32, color, length)
		"area":
			draw_circle(_facing * length, float(_form.radius), color)
