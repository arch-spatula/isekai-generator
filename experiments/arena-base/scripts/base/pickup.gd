class_name Pickup
extends Node2D
## Something on the floor of a room of the run. It pops out, bobs, and is taken when the player walks over it; then a
## "+3G", "+POTION" or "+" and its label rises from it and fades. What taking it does is `RoomRun.take_pickup`.
## Gold and potions `follow`: once the room is clear they are drawn to the player, and leaving the room takes what is
## still on its way. A game's own kinds (a weapon, a relic) do not follow unless the game says so, so taking one stays
## the player's choice. They are drawn by a `glyph` and named by a `label`. One that is not taken `by_walking` (a weapon
## to swap for) lies until the game calls `take`.

const REACH := 9.0
const PULL_SPEED := 180.0
const POP_TIME := 0.25
const POP_HEIGHT := 8.0
const TEXT_TIME := 0.7
const TEXT_RISE := 14.0
const FONT_SIZE := 10

## "gold", "potion", or a kind of the game's.
var kind: String
var amount: int
var taken: bool = false
## Whether it is drawn in once the room is clear and taken along on leaving.
var follows: bool
## Whether walking over it takes it.
var by_walking: bool = true
## For a game's own kind: what is written when it is taken, and its color.
var label: String = ""
var color: Color = Color.WHITE
## Draws a game's own kind: `func(on: CanvasItem, lift: float)`, around the origin, `lift` px above the floor.
var glyph: Callable

var _room: RoomRun
var _age: float = 0.0
var _taken_age: float = 0.0
var _pulled: bool = false


## Drops one on the room's floor near `at`.
static func drop(room: RoomRun, at: Vector2, item: String, count: int) -> Pickup:
	var pickup := Pickup.new()
	pickup.kind = item
	pickup.amount = count
	pickup.follows = item in ["gold", "potion"]
	pickup._room = room
	pickup.position = at + Vector2(randf_range(-10.0, 10.0), randf_range(-7.0, 7.0))
	room.pickup_layer.add_child(pickup)
	return pickup


func pull() -> void:
	_pulled = true


## Takes it if the player is close enough. Returns whether it was taken now.
func offer(player: ArenaPlayer) -> bool:
	if taken or _age < POP_TIME:
		return false
	if _pulled and follows:
		position = position.move_toward(player.global_position, PULL_SPEED * get_physics_process_delta_time())
	if position.distance_to(player.global_position) > REACH or not by_walking:
		return false
	take()
	return true


func take() -> void:
	taken = true
	z_index = 10
	_room.take_pickup(self)


func _process(delta: float) -> void:
	_age += delta
	if taken:
		_taken_age += delta
		if _taken_age >= TEXT_TIME:
			queue_free()
	queue_redraw()


func _draw() -> void:
	if taken:
		_draw_text()
		return
	var lift := POP_HEIGHT * sin(PI * clampf(_age / POP_TIME, 0.0, 1.0)) + sin(_age * 5.0)
	draw_rect(Rect2(Vector2(-3, 2), Vector2(6, 2)), Color(0, 0, 0, 0.35))
	match kind:
		"gold":
			# A coin worth more than 1 is bigger and brighter.
			var coin := Vector2(0, -lift)
			var size := 4.0 if amount > 1 else 2.5
			var gold := _gold().lightened(0.2) if amount > 1 else _gold()
			draw_circle(coin, size, gold)
			draw_circle(coin, size, gold.darkened(0.45), false, 1.0)
			draw_rect(Rect2(coin + Vector2(-0.5, -size / 2.0), Vector2(1, size)), gold.lightened(0.5))
		"potion":
			RunHud.potion_at(self, Vector2(-4, -10 - lift), _potion())
		_:
			glyph.call(self, lift)


func _draw_text() -> void:
	var t := _taken_age / TEXT_TIME
	var text := "+" + (label if label != "" else kind.to_upper())
	var tint := color
	if kind == "gold":
		text = "+%dG" % amount
		tint = _gold()
	elif kind == "potion":
		tint = _potion().lightened(0.3)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var at := Vector2(-width / 2.0, -8.0 - TEXT_RISE * (1.0 - pow(1.0 - t, 2.0)))
	var alpha := 1.0 if t < 0.6 else 1.0 - (t - 0.6) / 0.4
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, Color(0, 0, 0, alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(tint, alpha))


func _gold() -> Color:
	return Color(_room.balance.palette.gold)


func _potion() -> Color:
	return Color(_room.balance.palette.potion)
