class_name StatusIcons
extends RefCounted
## Small square icons over an enemy's head, one for each thing that is affecting it. The colored
## ground behind the picture shrinks clockwise with the time left, so the picture itself stays bright.
## A picture is seven rows of seven characters, `#` for a lit pixel; each game has its own.

const SIDE := 9.0
const GAP := 3.0


## Draws a row whose lower edge is at `bottom`. Each entry is { picture, color, left }, with `left`
## running from 1 down to 0, or 0 for something without a set time.
static func draw_row(on: CanvasItem, bottom: float, entries: Array[Dictionary]) -> void:
	var width := entries.size() * (SIDE + GAP) - GAP
	var corner := Vector2(-floorf(width / 2.0), floorf(bottom - SIDE))
	for entry in entries:
		_draw_icon(on, corner, entry.picture, entry.color, entry.left)
		corner.x += SIDE + GAP


static func _draw_icon(on: CanvasItem, corner: Vector2, picture: PackedStringArray, color: Color, left: float) -> void:
	on.draw_rect(Rect2(corner, Vector2.ONE * SIDE).grow(1.0), Color.BLACK)
	if left > 0.01:
		var wedge := SkillIcon.wedge(SIDE, minf(left, 0.999))
		for i in wedge.size():
			wedge[i] += corner
		on.draw_colored_polygon(wedge, color.darkened(0.6))
	for y in picture.size():
		for x in picture[y].length():
			if picture[y][x] == "#":
				on.draw_rect(Rect2(corner + Vector2(x + 1, y + 1), Vector2.ONE), color)
