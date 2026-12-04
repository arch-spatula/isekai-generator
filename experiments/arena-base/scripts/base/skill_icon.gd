class_name SkillIcon
extends Control
## A square skill icon. While the skill recharges a dark wedge over it shrinks clockwise; when it is
## back the icon blinks white and gets a bright frame. A skill that is in effect shows a colored wedge
## for the time it has left, also shrinking clockwise.

const SIDE := 16.0
const FLASH_TIME := 0.4
const BLINK := 0.1
const FONT_SIZE := 8

## Draws the picture: `func(icon: CanvasItem, ink: Color)`.
var glyph: Callable
var key: String
var label: String = ""
var color: Color
## Whether becoming ready blinks; off for a skill that has no recharge of its own.
var flashes: bool = true
## Draws attention to a ready skill that is worth using now.
var urges: bool = false

var _ready_now: bool = true
var _cooling: float = 0.0
var _active: float = 0.0
var _flash: float = 0.0


## `cooling` and `active` run from 1 down to 0.
func show_state(ready_now: bool, cooling: float, active: float) -> void:
	if ready_now and not _ready_now and flashes:
		_flash = FLASH_TIME
	_ready_now = ready_now
	_cooling = cooling
	_active = active
	queue_redraw()


func is_flashing() -> bool:
	return _flash > 0.0


## The part of the square's area, from `1 - fraction` of a turn to the full turn clockwise from the top.
static func wedge(side: float, fraction: float) -> PackedVector2Array:
	var half := side / 2.0
	var center := Vector2(half, half)
	var start := (1.0 - fraction) * TAU
	var points := PackedVector2Array([center, center + _edge(start, half)])
	for corner: float in [0.125, 0.375, 0.625, 0.875]:
		if corner * TAU > start:
			points.append(center + _edge(corner * TAU, half))
	points.append(Vector2(half, 0.0))
	return points


static func _edge(angle: float, half: float) -> Vector2:
	var direction := Vector2(sin(angle), -cos(angle))
	return direction * half / maxf(absf(direction.x), absf(direction.y))


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)


func _draw() -> void:
	var square := Rect2(0, 0, SIDE, SIDE)
	draw_rect(square, color.darkened(0.75) if _ready_now else Color("#10161b"))
	glyph.call(self, color if _ready_now or _active > 0.0 else Color(color.lerp(Color.GRAY, 0.6), 0.6))
	if _active > 0.0:
		_draw_wedge(_active, Color(color, 0.35))
	elif _cooling > 0.0:
		_draw_wedge(_cooling, Color(0.0, 0.0, 0.0, 0.7))
	var frame := Color("#3a444d")
	if _active > 0.0 or _ready_now:
		frame = color
	if urges and fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25:
		frame = Color.WHITE
	draw_rect(square.grow(0.5), frame, false, 1.0)
	if _flash > 0.0:
		if fmod(_flash, BLINK * 2.0) > BLINK:
			draw_rect(square, Color(1.0, 1.0, 1.0, 0.85))
		draw_rect(square.grow(2.5), Color(1.0, 1.0, 1.0, _flash / FLASH_TIME), false, 1.0)
	var text := color if _ready_now or _active > 0.0 else Color("#5a646d")
	draw_string(get_theme_default_font(), Vector2(SIDE + 4.0, 8.0 if label != "" else 12.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, text)
	if label != "":
		draw_string(get_theme_default_font(), Vector2(SIDE + 4.0, 16.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, text)


func _draw_wedge(fraction: float, tint: Color) -> void:
	if fraction >= 0.999:
		draw_rect(Rect2(0, 0, SIDE, SIDE), tint)
	elif fraction > 0.01:
		draw_colored_polygon(wedge(SIDE, fraction), tint)


## Pictures for the two skills every game has. A game draws its own the same way, in a 16 by 16 square.
static func draw_slash(icon: CanvasItem, ink: Color) -> void:
	icon.draw_arc(Vector2(2, 14), 10.0, -PI * 0.48, -PI * 0.02, 10, ink, 2.0)


static func draw_dodge(icon: CanvasItem, ink: Color) -> void:
	for x: float in [3.0, 8.0]:
		icon.draw_polyline(PackedVector2Array([Vector2(x, 3), Vector2(x + 5, 8), Vector2(x, 13)]), ink, 1.5)
