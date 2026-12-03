class_name Hud
extends Control
## Health with its scars, the heat, the wave, a square icon per skill, and the result.

const FONT_SIZE := 8
const HEALTH_BAR := Rect2(4, 5, 100, 6)
const HEAT_BAR := Rect2(216, 5, 100, 6)
const ICON_TOP := 161.0
const ACT_NAMES := {
	Chain.Act.MISS: "",
	Chain.Act.HOOK: "HOOK",
	Chain.Act.BIND: "BIND",
	Chain.Act.PULL: "PULL",
	Chain.Act.LEAP: "LEAP",
}

var _main: CombatRoom
var _palette: Dictionary
var _color: Color
var _attack := SkillIcon.new()
var _dodge := SkillIcon.new()
var _chain := SkillIcon.new()
var _shield := SkillIcon.new()
var _purge := SkillIcon.new()


func setup(main: CombatRoom, palette: Dictionary) -> void:
	_main = main
	_palette = palette
	_color = Color(palette.ui)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_attack, 4, SkillIcon.Glyph.SLASH, "Z", palette.player)
	_place(_dodge, 44, SkillIcon.Glyph.DODGE, "X", palette.ui)
	_place(_chain, 84, SkillIcon.Glyph.HOOK, "C", palette.bond)
	_place(_shield, 152, SkillIcon.Glyph.SHIELD, "V", palette.shield)
	_place(_purge, 192, SkillIcon.Glyph.PURGE, "SPACE", palette.purge)
	_chain.flashes = false


func _place(icon: SkillIcon, x: float, glyph: SkillIcon.Glyph, key: String, color: String) -> void:
	icon.position = Vector2(x, ICON_TOP)
	icon.glyph = glyph
	icon.key = key
	icon.color = Color(color)
	add_child(icon)


func _process(_delta: float) -> void:
	_update_icons()
	queue_redraw()


func _update_icons() -> void:
	var player := _main.player
	var heat := _main.heat
	var retribution := player.retribution_fraction()
	_attack.glyph = SkillIcon.Glyph.RETRIBUTION if retribution > 0.0 else SkillIcon.Glyph.SLASH
	_attack.color = Color(_palette.retribution if retribution > 0.0 else _palette.player)
	_attack.show_state(true, 0.0, retribution)

	_dodge.show_state(player.dodge_fraction() >= 1.0, 1.0 - player.dodge_fraction(), 0.0)

	var act := _main.chain.next_act()
	_chain.glyph = SkillIcon.GLYPH_OF_ACT[act]
	_chain.label = ACT_NAMES[act]
	_chain.show_state(act != Chain.Act.MISS, 0.0, _main.chain.hold_fraction())

	_shield.show_state(_main.shield.can_raise(), _main.shield.wait_fraction(), _main.shield.standing_fraction())

	var minimum := float(_main.balance.heat.purge.minimum)
	_purge.show_state(heat.can_purge(), 1.0 if heat.is_rampaging() else 1.0 - minf(heat.value / minimum, 1.0), 0.0)
	_purge.urges = heat.can_purge() and heat.is_scorching()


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

	if _main.has_ended():
		var title := "CLEAR  %.1fs" % _main.elapsed if _main.result == CombatRoom.Result.CLEAR else "DOWN"
		draw_rect(Rect2(0, 76, size.x, 28), Color(0.0, 0.0, 0.0, 0.7))
		draw_string(get_theme_default_font(), Vector2(0, 94), title + "   R: restart", HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, _color)


func _bar(bar: Rect2, fraction: float, color: Color) -> void:
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), color)


func _text(at: Vector2, text: String) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
