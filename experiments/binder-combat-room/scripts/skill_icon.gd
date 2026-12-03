class_name SkillIcon
extends Control
## A square skill icon. While the skill recharges a dark wedge over it shrinks clockwise; when it is
## back the icon blinks white and gets a bright frame. A skill that is in effect shows a colored wedge
## for the time it has left, also shrinking clockwise.

enum Glyph { SLASH, RETRIBUTION, DODGE, HOOK, BIND, PULL, LEAP, SHIELD, PURGE }

const GLYPH_OF_ACT := {
	Chain.Act.MISS: Glyph.HOOK,
	Chain.Act.HOOK: Glyph.HOOK,
	Chain.Act.BIND: Glyph.BIND,
	Chain.Act.PULL: Glyph.PULL,
	Chain.Act.LEAP: Glyph.LEAP,
}
const SIDE := 16.0
const FLASH_TIME := 0.4
const BLINK := 0.1
const FONT_SIZE := 8

var glyph: Glyph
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
	_draw_glyph(color if _ready_now or _active > 0.0 else Color(color.lerp(Color.GRAY, 0.6), 0.6))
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


func _draw_glyph(ink: Color) -> void:
	match glyph:
		Glyph.SLASH:
			draw_arc(Vector2(2, 14), 10.0, -PI * 0.48, -PI * 0.02, 10, ink, 2.0)
		Glyph.RETRIBUTION:
			for i in 8:
				var ray := Vector2.from_angle(TAU * i / 8.0)
				draw_line(Vector2(8, 8) + ray * 2.0, Vector2(8, 8) + ray * (7.0 if i % 2 == 0 else 4.5), ink, 1.5)
		Glyph.DODGE:
			for x: float in [3.0, 8.0]:
				draw_polyline(PackedVector2Array([Vector2(x, 3), Vector2(x + 5, 8), Vector2(x, 13)]), ink, 1.5)
		Glyph.HOOK:
			draw_line(Vector2(2, 8), Vector2(7, 8), ink, 1.5)
			draw_arc(Vector2(10.5, 8), 3.0, 0.0, TAU, 12, ink, 1.5)
		Glyph.BIND:
			draw_arc(Vector2(5.5, 8), 3.5, 0.0, TAU, 12, ink, 1.5)
			draw_arc(Vector2(10.5, 8), 3.5, 0.0, TAU, 12, ink, 1.5)
		Glyph.PULL:
			draw_arc(Vector2(12, 8), 2.5, 0.0, TAU, 12, ink, 1.5)
			_draw_arrow(Vector2(9, 8), Vector2(2, 8), ink)
		Glyph.LEAP:
			draw_arc(Vector2(12, 8), 2.5, 0.0, TAU, 12, ink, 1.5)
			_draw_arrow(Vector2(1, 8), Vector2(8, 8), ink)
		Glyph.SHIELD:
			draw_colored_polygon(PackedVector2Array([Vector2(3, 3), Vector2(13, 3), Vector2(13, 8), Vector2(8, 14), Vector2(3, 8)]), ink)
		Glyph.PURGE:
			draw_circle(Vector2(8, 8), 1.5, ink)
			draw_arc(Vector2(8, 8), 4.0, 0.0, TAU, 14, ink, 1.0)
			draw_arc(Vector2(8, 8), 6.5, 0.0, TAU, 18, ink, 1.0)


func _draw_arrow(from: Vector2, to: Vector2, ink: Color) -> void:
	var back := (from - to).normalized() * 3.0
	draw_line(from, to, ink, 1.5)
	draw_line(to, to + back.rotated(0.7), ink, 1.5)
	draw_line(to, to + back.rotated(-0.7), ink, 1.5)
