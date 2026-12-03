class_name Hud
extends Control
## Health with its scars, the heat, the wave, what each button can do right now, and the result.

const FONT_SIZE := 8
const HEALTH_BAR := Rect2(4, 5, 100, 6)
const HEAT_BAR := Rect2(216, 5, 100, 6)
const SLOT_WIDTH := 60.0
const SLOT_TOP := 174.0
const ACT_NAMES := {
	Chain.Act.MISS: "-",
	Chain.Act.HOOK: "HOOK",
	Chain.Act.BIND: "BIND",
	Chain.Act.PULL: "PULL",
	Chain.Act.LEAP: "LEAP",
}

var _main: CombatRoom
var _palette: Dictionary
var _color: Color


func setup(main: CombatRoom, palette: Dictionary) -> void:
	_main = main
	_palette = palette
	_color = Color(palette.ui)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var player := _main.player
	var heat := _main.heat
	var start_health := float(_main.balance.player.maxHealth)
	_bar(HEALTH_BAR, player.health / start_health, _color)
	var kept := HEALTH_BAR.size.x * player.max_health / start_health
	draw_rect(Rect2(HEALTH_BAR.position + Vector2(kept, 0), Vector2(HEALTH_BAR.size.x - kept, HEALTH_BAR.size.y)), Color("#5a2430"))
	_text(Vector2(112, 12), "WAVE %d/%d" % [_main.wave, _main.balance.waves.size()])

	var full := heat.rampage_left / float(_main.balance.heat.rampageTime) if heat.is_rampaging() else float(heat.value) / Heat.FULL
	_bar(HEAT_BAR, full, _main.heat_color(Color(_palette.bond)))
	var tick := HEAT_BAR.position.x + HEAT_BAR.size.x * float(_main.balance.heat.scorchAt) / Heat.FULL
	draw_line(Vector2(tick, HEAT_BAR.position.y - 2.0), Vector2(tick, HEAT_BAR.end.y + 2.0), _color, 1.0)
	_text(Vector2(172, 12), "RAMPAGE" if heat.is_rampaging() else "HEAT")

	_slot(4, "X DODGE", player.dodge_fraction(), player.dodge_fraction() >= 1.0)
	var act := _main.chain.next_act()
	_slot(84, "C %s" % ACT_NAMES[act], _main.chain.hold_fraction(), act != Chain.Act.MISS)
	var minimum := float(_main.balance.heat.purge.minimum)
	_slot(164, "SPACE PURGE", 0.0 if heat.is_rampaging() else minf(heat.value / minimum, 1.0), heat.can_purge())

	if _main.has_ended():
		var title := "CLEAR  %.1fs" % _main.elapsed if _main.result == CombatRoom.Result.CLEAR else "DOWN"
		draw_rect(Rect2(0, 76, size.x, 28), Color(0.0, 0.0, 0.0, 0.7))
		draw_string(get_theme_default_font(), Vector2(0, 94), title + "   R: restart", HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, _color)


## A button's name over a thin gauge; dimmed while it would do nothing.
func _slot(x: float, text: String, fraction: float, ready: bool) -> void:
	var color := _color if ready else Color(_color, 0.4)
	_text(Vector2(x, SLOT_TOP - 2.0), text, color)
	_bar(Rect2(x, SLOT_TOP + 1.0, SLOT_WIDTH, 2.0), fraction, color)


func _bar(bar: Rect2, fraction: float, color: Color) -> void:
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), color)


func _text(at: Vector2, text: String, color: Color = _color) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
