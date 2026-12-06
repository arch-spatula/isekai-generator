class_name ArenaHud
extends Control
## Health with its number, the wave, the skill icons and the result. The health bar is green when full, yellow at
## half and red when nearly empty.
## The icons are laid out like the keys: Z X C below and A S D F above, the upper row a little to the left. The
## upper row lies over the bottom of the floor and fades while someone is under it.
## A game extends this and overrides the functions marked "Game:".

const FONT_SIZE := 8
const HEALTH_FULL := Color("#6fdc7a")
const HEALTH_HALF := Color("#f2c94c")
const HEALTH_LOW := Color("#e0503f")
const HEALTH_BAR := Rect2(4, 5, 100, 6)
const LOWER_TOP := 161.0
const UPPER_TOP := 141.0
const COLUMN := 44.0
const LEFT := 4.0
const LOWER_SHIFT := 10.0
const KEY_PLACES := { "Z": Vector2(0, 1), "X": Vector2(1, 1), "C": Vector2(2, 1), "A": Vector2(0, 0), "S": Vector2(1, 0), "D": Vector2(2, 0), "F": Vector2(3, 0) }
const FADED := 0.3
const FADE_MARGIN := 6.0

var _main: Arena
var _palette: Dictionary
var _color: Color
var _attack := SkillIcon.new()
var _dodge := SkillIcon.new()


func setup(main: Arena, palette: Dictionary) -> void:
	_main = main
	_palette = palette
	_color = Color(palette.ui)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_attack, "X", SkillIcon.draw_slash, palette.player)
	_place(_dodge, "C", SkillIcon.draw_dodge, palette.ui)


## Puts the icon where its key is on the keyboard.
func _place(icon: SkillIcon, key: String, glyph: Callable, color: String) -> void:
	var place: Vector2 = KEY_PLACES[key]
	var lower := place.y == 1
	icon.position = Vector2(LEFT + place.x * COLUMN + (LOWER_SHIFT if lower else 0.0), LOWER_TOP if lower else UPPER_TOP)
	icon.glyph = glyph
	icon.key = key
	icon.color = Color(color)
	add_child(icon)


func _process(_delta: float) -> void:
	_update_icons()
	_fade_icons()
	queue_redraw()


## Game: its own icons, after calling this.
func _update_icons() -> void:
	_attack.show_state(true, 0.0, 0.0)
	var dodge := _main.player.dodge_fraction()
	_dodge.show_state(dodge >= 1.0, 1.0 - dodge, 0.0)


func _fade_icons() -> void:
	var bodies: Array[Vector2] = [_main.player.global_position]
	for enemy in _main.living_enemies():
		bodies.append(enemy.global_position)
	var screen := get_viewport().canvas_transform
	for icon: SkillIcon in get_children().filter(func(child: Node) -> bool: return child is SkillIcon):
		var area := Rect2(icon.position, Vector2(COLUMN - 4.0, SkillIcon.SIDE)).grow(FADE_MARGIN)
		icon.modulate.a = FADED if bodies.any(func(at: Vector2) -> bool: return area.has_point(screen * at)) else 1.0


## Game: more gauges and text at the top.
func _draw_more() -> void:
	pass


func _draw() -> void:
	var player := _main.player
	var start_health := float(_main.balance.player.maxHealth)
	_bar(HEALTH_BAR, player.health / start_health, health_color(float(player.health) / player.max_health))
	var kept := HEALTH_BAR.size.x * player.max_health / start_health
	draw_rect(Rect2(HEALTH_BAR.position + Vector2(kept, 0), Vector2(HEALTH_BAR.size.x - kept, HEALTH_BAR.size.y)), Color("#5a2430"))
	_text(Vector2(HEALTH_BAR.end.x + 4.0, 12), str(player.health))
	_text(Vector2(136, 12), "WAVE %d/%d" % [_main.wave, _main.balance.waves.size()])
	_draw_more()
	if _main.has_ended():
		var title := "CLEAR  %.1fs" % _main.elapsed if _main.result == Arena.Result.CLEAR else "DOWN"
		draw_rect(Rect2(0, 76, size.x, 28), Color(0.0, 0.0, 0.0, 0.7))
		draw_string(get_theme_default_font(), Vector2(0, 94), title + "   R: restart", HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, _color)


## Red when `fraction` is 0, yellow at a half, green at 1, and blended in between.
static func health_color(fraction: float) -> Color:
	fraction = clampf(fraction, 0.0, 1.0)
	return HEALTH_LOW.lerp(HEALTH_HALF, fraction * 2.0) if fraction < 0.5 else HEALTH_HALF.lerp(HEALTH_FULL, fraction * 2.0 - 1.0)


func _bar(bar: Rect2, fraction: float, color: Color) -> void:
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), color)


func _text(at: Vector2, text: String) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
