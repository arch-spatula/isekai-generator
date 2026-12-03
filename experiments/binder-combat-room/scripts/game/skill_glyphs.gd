class_name SkillGlyphs
extends RefCounted
## The binder's icon pictures, drawn in a 16 by 16 square.

const MIDDLE := Vector2(8, 8)


static func retribution(icon: CanvasItem, ink: Color) -> void:
	for i in 8:
		var ray := Vector2.from_angle(TAU * i / 8.0)
		icon.draw_line(MIDDLE + ray * 2.0, MIDDLE + ray * (7.0 if i % 2 == 0 else 4.5), ink, 1.5)


static func hook(icon: CanvasItem, ink: Color) -> void:
	icon.draw_line(Vector2(2, 8), Vector2(7, 8), ink, 1.5)
	icon.draw_arc(Vector2(10.5, 8), 3.0, 0.0, TAU, 12, ink, 1.5)


static func bind(icon: CanvasItem, ink: Color) -> void:
	icon.draw_arc(Vector2(5.5, 8), 3.5, 0.0, TAU, 12, ink, 1.5)
	icon.draw_arc(Vector2(10.5, 8), 3.5, 0.0, TAU, 12, ink, 1.5)


static func pull(icon: CanvasItem, ink: Color) -> void:
	icon.draw_arc(Vector2(12, 8), 2.5, 0.0, TAU, 12, ink, 1.5)
	_arrow(icon, Vector2(9, 8), Vector2(2, 8), ink)


static func leap(icon: CanvasItem, ink: Color) -> void:
	icon.draw_arc(Vector2(12, 8), 2.5, 0.0, TAU, 12, ink, 1.5)
	_arrow(icon, Vector2(1, 8), Vector2(8, 8), ink)


static func shield(icon: CanvasItem, ink: Color) -> void:
	icon.draw_colored_polygon(PackedVector2Array([Vector2(3, 3), Vector2(13, 3), Vector2(13, 8), Vector2(8, 14), Vector2(3, 8)]), ink)


static func purge(icon: CanvasItem, ink: Color) -> void:
	icon.draw_circle(MIDDLE, 1.5, ink)
	icon.draw_arc(MIDDLE, 4.0, 0.0, TAU, 14, ink, 1.0)
	icon.draw_arc(MIDDLE, 6.5, 0.0, TAU, 18, ink, 1.0)


static func _arrow(icon: CanvasItem, from: Vector2, to: Vector2, ink: Color) -> void:
	var back := (from - to).normalized() * 3.0
	icon.draw_line(from, to, ink, 1.5)
	icon.draw_line(to, to + back.rotated(0.7), ink, 1.5)
	icon.draw_line(to, to + back.rotated(-0.7), ink, 1.5)
