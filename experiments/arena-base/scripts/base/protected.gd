class_name Protected
extends Node2D
## Something on the player's side that does not fight and has to be kept standing: a gate, a wagon. Enemies may go for
## it as they go for the player. Hits show a number and a flash, heals a green `+N`; a bar over it shows its health.
## A game moves it, if it moves, and decides what its fall means.

const FLASH_TIME := 0.1

var health: int
var max_health: int
var radius: float
var color: Color

var _main: Arena
var _flash: float = 0.0


func setup(main: Arena, most: int, size: float, tint: Color) -> void:
	_main = main
	max_health = most
	health = most
	radius = size
	color = tint
	add_to_group(Arena.FRIEND_GROUP)


func is_alive() -> bool:
	return health > 0


func can_be_hit() -> bool:
	return is_alive()


func take_hit(amount: int, critical: bool = false, damage_type: String = "physical") -> void:
	if not is_alive():
		return
	DamageNumber.spawn(_main.effects, global_position + Vector2(0, -radius - 2.0), amount, critical, damage_type, true)
	health = maxi(health - amount, 0)
	_flash = FLASH_TIME
	queue_redraw()


func heal(amount: int) -> void:
	var gained := mini(amount, max_health - health)
	if gained <= 0 or not is_alive():
		return
	health += gained
	DamageNumber.spawn_heal(_main.effects, global_position + Vector2(0, -radius - 2.0), gained)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var body := Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var tint := color.darkened(0.6) if not is_alive() else color
	draw_rect(body, Color.WHITE if _flash > 0.0 else tint)
	draw_rect(body, tint.darkened(0.4), false, 1.0)
	if not is_alive():
		return
	var width := radius * 2.0 + 4.0
	var bar := Rect2(-width / 2.0, -radius - 6.0, width, 2.0)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(width * health / max_health, 2.0)), Color(_main.balance.palette.ui))
