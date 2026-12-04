class_name ArenaHud
extends Control
## Health, the wave, an icon for the attack and one for the dodge, and the result.
## A game extends this and overrides the functions marked "Game:".

const FONT_SIZE := 8
const HEALTH_BAR := Rect2(4, 5, 100, 6)
const ICON_TOP := 161.0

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
	_place(_attack, 4, SkillIcon.draw_slash, "Z", palette.player)
	_place(_dodge, 44, SkillIcon.draw_dodge, "X", palette.ui)


func _place(icon: SkillIcon, x: float, glyph: Callable, key: String, color: String) -> void:
	icon.position = Vector2(x, ICON_TOP)
	icon.glyph = glyph
	icon.key = key
	icon.color = Color(color)
	add_child(icon)


func _process(_delta: float) -> void:
	_update_icons()
	queue_redraw()


## Game: its own icons, after calling this.
func _update_icons() -> void:
	_attack.show_state(true, 0.0, 0.0)
	var dodge := _main.player.dodge_fraction()
	_dodge.show_state(dodge >= 1.0, 1.0 - dodge, 0.0)


## Game: more gauges and text at the top.
func _draw_more() -> void:
	pass


func _draw() -> void:
	var player := _main.player
	var start_health := float(_main.balance.player.maxHealth)
	_bar(HEALTH_BAR, player.health / start_health, _color)
	var kept := HEALTH_BAR.size.x * player.max_health / start_health
	draw_rect(Rect2(HEALTH_BAR.position + Vector2(kept, 0), Vector2(HEALTH_BAR.size.x - kept, HEALTH_BAR.size.y)), Color("#5a2430"))
	_text(Vector2(112, 12), "WAVE %d/%d" % [_main.wave, _main.balance.waves.size()])
	_draw_more()
	if _main.has_ended():
		var title := "CLEAR  %.1fs" % _main.elapsed if _main.result == Arena.Result.CLEAR else "DOWN"
		draw_rect(Rect2(0, 76, size.x, 28), Color(0.0, 0.0, 0.0, 0.7))
		draw_string(get_theme_default_font(), Vector2(0, 94), title + "   R: restart", HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, _color)


func _bar(bar: Rect2, fraction: float, color: Color) -> void:
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), color)


func _text(at: Vector2, text: String) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
