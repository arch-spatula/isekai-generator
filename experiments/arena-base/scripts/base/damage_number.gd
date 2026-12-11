class_name DamageNumber
extends Node2D
## A number that rises from where damage landed and fades. A critical hit is larger, warm-colored, pops in and
## ends with `!`. Damage to the player is drawn in its own color so it reads apart from damage dealt.

const LIFETIME := 0.7
const RISE := 14.0
const JITTER := 4.0
const FONT_SIZE := 8
const CRITICAL_FONT_SIZE := 12
const POP_TIME := 0.08
const CRITICAL_COLOR := Color("#ffb03a")

var _text: String
var _color: Color
var _size: int
var _critical: bool
var _age: float = 0.0


static func spawn(parent: Node, at: Vector2, amount: int, critical: bool, color: Color) -> DamageNumber:
	var number := DamageNumber.new()
	number._critical = critical
	number._text = str(amount) + ("!" if critical else "")
	number._color = CRITICAL_COLOR if critical else color
	number._size = CRITICAL_FONT_SIZE if critical else FONT_SIZE
	number.position = at + Vector2(randf_range(-JITTER, JITTER), 0.0)
	number.z_index = 10
	parent.add_child(number)
	return number


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / LIFETIME
	var font := ThemeDB.fallback_font
	var size := _size
	if _critical and _age < POP_TIME:
		size = roundi(_size * 1.4)
	var width := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(-width / 2.0, -RISE * (1.0 - pow(1.0 - t, 2.0)))
	var alpha := 1.0 if t < 0.6 else 1.0 - (t - 0.6) / 0.4
	draw_string_outline(font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 2, Color(0, 0, 0, alpha))
	draw_string(font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(_color, alpha))
