class_name Hud
extends Control
## Health, the wave, what the chain button would do now, and the result.

const FONT_SIZE := 8
const BAR := Rect2(4, 4, 100, 6)
const ACT_NAMES := {
	Chain.Act.MISS: "-",
	Chain.Act.HOOK: "HOOK",
	Chain.Act.BIND: "BIND",
	Chain.Act.PULL: "PULL",
	Chain.Act.LEAP: "LEAP",
}

var _main: CombatRoom
var _color: Color


func setup(main: CombatRoom, color: Color) -> void:
	_main = main
	_color = color
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var player := _main.player
	draw_rect(BAR.grow(1.0), Color.BLACK)
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * player.health / player.max_health, BAR.size.y)), _color)
	_text(Vector2(112, 11), "WAVE %d/%d" % [_main.wave, _main.balance.waves.size()])
	_text(Vector2(4, 174), "C: %s" % ACT_NAMES[_main.chain.next_act()])
	if _main.has_ended():
		var title := "CLEAR  %.1fs" % _main.elapsed if _main.result == CombatRoom.Result.CLEAR else "DOWN"
		draw_rect(Rect2(0, 76, size.x, 28), Color(0.0, 0.0, 0.0, 0.7))
		draw_string(get_theme_default_font(), Vector2(0, 94), title + "   R: restart", HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, _color)


func _text(at: Vector2, text: String) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
