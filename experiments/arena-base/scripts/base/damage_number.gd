class_name DamageNumber
extends Node2D
## A number that bursts out where damage landed, settles, rises and fades. Its look comes from the damage type, so
## physical, magic, fire, ice, poison and bleeding read apart; a game adds or changes types in `styles`. The type only sets the
## look here: resistances and lasting effects such as burning are the game's to make.
## A critical hit is larger, bolder, shakes and ends with `!`. Damage the player takes starts with `-` and has a red
## rim whatever its type, so it never reads as damage dealt. Healing uses the same pop with a green `+` number.

const LIFETIME := 0.8
const RISE := 16.0
const DRIFT := 6.0
const JITTER := 4.0
const FONT_SIZE := 12
const CRITICAL_FONT_SIZE := 17
const OUTLINE := 3
const CRITICAL_OUTLINE := 4
## The number starts this much larger and shrinks to its size over `POP_TIME`.
const POP_SCALE := 1.8
const POP_TIME := 0.12
const SHAKE_TIME := 0.2
const SHAKE_PIXELS := 1.5
const TAKEN_RIM := Color("#7a0f1a")

## Each type's fill and rim.
static var styles: Dictionary = {
	"physical": { "fill": Color("#f2e9d8"), "rim": Color("#000000") },
	"magic": { "fill": Color("#c49bff"), "rim": Color("#2a0d4a") },
	"fire": { "fill": Color("#ff8a3a"), "rim": Color("#4a1200") },
	"ice": { "fill": Color("#8fe0ff"), "rim": Color("#0a2a4a") },
	"poison": { "fill": Color("#9ee04a"), "rim": Color("#173a0a") },
	"bleed": { "fill": Color("#e8364a"), "rim": Color("#2a0006") },
}
const HEAL_STYLE := { "fill": Color("#7dff8a"), "rim": Color("#0a3a12") }
static var _font: FontVariation

var damage_type: String
var critical: bool
var text: String

var _fill: Color
var _rim: Color
var _size: int
var _outline: int
var _drift: float
var _age: float = 0.0


## `taken` is for damage the player takes.
static func spawn(parent: Node, at: Vector2, amount: int, is_critical: bool, type: String = "physical", taken: bool = false) -> DamageNumber:
	assert(styles.has(type), "no damage number style for " + type)
	var number := DamageNumber.new()
	number.damage_type = type
	number.critical = is_critical
	number.text = ("-" if taken else "") + str(amount) + ("!" if is_critical else "")
	number._fill = styles[type].fill
	number._rim = TAKEN_RIM if taken else styles[type].rim
	if is_critical:
		number._fill = number._fill.lightened(0.25)
	number._size = CRITICAL_FONT_SIZE if is_critical else FONT_SIZE
	number._outline = CRITICAL_OUTLINE if is_critical else OUTLINE
	number._drift = randf_range(-DRIFT, DRIFT)
	number.position = at + Vector2(randf_range(-JITTER, JITTER), 0.0)
	number.z_index = 10
	parent.add_child(number)
	return number


## The amount healed, as `+N` in green.
static func spawn_heal(parent: Node, at: Vector2, amount: int) -> DamageNumber:
	var number := spawn(parent, at, amount, false)
	number.damage_type = "heal"
	number.text = "+" + str(amount)
	number._fill = HEAL_STYLE.fill
	number._rim = HEAL_STYLE.rim
	return number


static func _bold() -> FontVariation:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = ThemeDB.fallback_font
		_font.variation_embolden = 0.8
	return _font


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / LIFETIME
	var pop := clampf(_age / POP_TIME, 0.0, 1.0)
	var scale_now := lerpf(POP_SCALE, 1.0, 1.0 - pow(1.0 - pop, 3.0))
	var offset := Vector2(_drift * t, -RISE * (1.0 - pow(1.0 - t, 2.0)))
	if critical and _age < SHAKE_TIME:
		offset += Vector2(randf_range(-SHAKE_PIXELS, SHAKE_PIXELS), randf_range(-SHAKE_PIXELS, SHAKE_PIXELS))
	var alpha := 1.0 if t < 0.65 else 1.0 - (t - 0.65) / 0.35
	var font := _bold()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x
	draw_set_transform(offset, 0.0, Vector2.ONE * scale_now)
	var at := Vector2(-width / 2.0, 0.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, _outline, Color(_rim, alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, Color(_fill, alpha))
	draw_set_transform(Vector2.ZERO)
