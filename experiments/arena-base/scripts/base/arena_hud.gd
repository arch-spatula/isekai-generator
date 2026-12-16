class_name ArenaHud
extends Control
## Health, the wave, the skill icons and the result.
## The icons are laid out like the keys: Z X C below and A S D F above, the upper row a little to the left. The
## upper row lies over the bottom of the floor and fades while someone is under it.
## An enemy off the screen shows as a small arrow in its color at the screen's edge, pointing the way to it.
## A game extends this and overrides the functions marked "Game:".

const FONT_SIZE := 8
const HEALTH_BAR := Rect2(4, 5, 100, 6)
const LOWER_TOP := 161.0
const UPPER_TOP := 141.0
const COLUMN := 44.0
const LEFT := 4.0
const LOWER_SHIFT := 10.0
const KEY_PLACES := { "Z": Vector2(0, 1), "X": Vector2(1, 1), "C": Vector2(2, 1), "A": Vector2(0, 0), "S": Vector2(1, 0), "D": Vector2(2, 0), "F": Vector2(3, 0) }
const FADED := 0.3
const FADE_MARGIN := 6.0
## How far in from the screen's edges the arrows to enemies off it sit (left, top, right, bottom), and their size.
## The top one keeps them under the bars and text.
const MARK_INSETS := [6.0, 32.0, 6.0, 6.0]
const MARK_SIZE := 5.0
## The height of a line on the end screen.
const END_LINE := 11.0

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
	_bar(HEALTH_BAR, player.health / start_health, _color)
	var kept := HEALTH_BAR.size.x * player.max_health / start_health
	draw_rect(Rect2(HEALTH_BAR.position + Vector2(kept, 0), Vector2(HEALTH_BAR.size.x - kept, HEALTH_BAR.size.y)), Color("#5a2430"))
	if player.heal_flash() > 0.0:
		# The part that just came back glows green and fades.
		var from := HEALTH_BAR.size.x * (player.health - player.last_heal) / start_health
		var width := HEALTH_BAR.size.x * player.last_heal / start_health
		draw_rect(Rect2(HEALTH_BAR.position + Vector2(from, 0), Vector2(width, HEALTH_BAR.size.y)), Color(ArenaPlayer.HEAL_COLOR, player.heal_flash()))
	# A fight without waves (an escort's ambushes, a shop) has no wave count to show.
	if not _main.balance.waves.is_empty():
		_text(Vector2(112, 12), "WAVE %d/%d" % [_main.wave, _main.balance.waves.size()])
	_draw_offscreen()
	_draw_more()
	if _main.has_ended():
		_draw_end()


## Where the arrow to an enemy at `at` (a point on the screen, off it) sits: on the line from the middle of the area
## inside the insets toward it, at that area's edge.
static func offscreen_mark(at: Vector2, screen: Vector2) -> Vector2:
	var area := Rect2(Vector2(MARK_INSETS[0], MARK_INSETS[1]), screen - Vector2(MARK_INSETS[0] + MARK_INSETS[2], MARK_INSETS[1] + MARK_INSETS[3]))
	var middle := area.get_center()
	var way := at - middle
	var half := area.size / 2.0
	var reach := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	return middle + way * minf(reach, 1.0)


## The enemies off the screen, as the HUD points at them.
func offscreen_enemies() -> Array[ArenaEnemy]:
	var off: Array[ArenaEnemy] = []
	for enemy in _main.living_enemies():
		if not _main.is_on_screen(enemy.global_position):
			off.append(enemy)
	return off


func _draw_offscreen() -> void:
	var screen := get_viewport().canvas_transform
	for enemy in offscreen_enemies():
		var at := screen * enemy.global_position
		var mark := offscreen_mark(at, size)
		var way := (at - mark).normalized()
		var side := way.orthogonal() * MARK_SIZE * 0.7
		var arrow := PackedVector2Array([mark + way * MARK_SIZE, mark - way * MARK_SIZE * 0.6 + side, mark - way * MARK_SIZE * 0.6 - side])
		draw_colored_polygon(arrow, enemy.color())
		arrow.append(arrow[0])
		draw_polyline(arrow, Color.BLACK, 1.0)


## The result, its rank, the game's lines and how to start again, in a band across the middle of the screen.
func _draw_end() -> void:
	var title := "CLEAR" if _main.result == Arena.Result.CLEAR else "DOWN"
	var rank := _main.rank()
	if rank != "":
		title += "   RANK " + rank
	var lines: Array[String] = [title]
	lines.append_array(_main.result_lines())
	lines.append("R: restart")
	var height := lines.size() * END_LINE + 8.0
	var top := (size.y - height) / 2.0
	draw_rect(Rect2(0, top, size.x, height), Color(0.0, 0.0, 0.0, 0.75))
	for i in lines.size():
		var tint := _color if i < lines.size() - 1 else _color.darkened(0.3)
		draw_string(get_theme_default_font(), Vector2(0, top + 4.0 + (i + 1) * END_LINE - 2.0), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, tint)


func _bar(bar: Rect2, fraction: float, color: Color) -> void:
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), color)


func _text(at: Vector2, text: String) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
