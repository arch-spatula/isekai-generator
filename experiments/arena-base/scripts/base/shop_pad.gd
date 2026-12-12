class_name ShopPad
extends Node2D
## A potion for sale on a shop's floor. Standing on it with enough gold buys it, once.

const SIZE := 14.0

var price: int
var sold: bool = false

var _room: RoomRun


func setup(room: RoomRun, cost: int) -> void:
	_room = room
	price = cost


func offer(player: ArenaPlayer) -> void:
	if sold or Run.gold < price:
		return
	if not Rect2(position - Vector2.ONE * SIZE / 2.0, Vector2.ONE * SIZE).has_point(player.global_position):
		return
	Run.gold -= price
	_room.potions += 1
	sold = true
	queue_redraw()


func _draw() -> void:
	var palette: Dictionary = _room.balance.palette
	var square := Rect2(-Vector2.ONE * SIZE / 2.0, Vector2.ONE * SIZE)
	draw_rect(square, Color(palette.wall).lightened(0.15))
	draw_rect(square, Color(palette.gold, 0.6), false, 1.0)
	if sold:
		return
	RunHud.potion_at(self, Vector2(-4, -5), Color(palette.potion))
	var font := ThemeDB.fallback_font
	var text := "%dG" % price
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_string_outline(font, Vector2(-width / 2.0, SIZE / 2.0 + 9.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color.BLACK)
	draw_string(font, Vector2(-width / 2.0, SIZE / 2.0 + 9.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(palette.gold))
