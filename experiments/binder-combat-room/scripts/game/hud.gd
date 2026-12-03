class_name Hud
extends ArenaHud
## The binder's HUD: adds the heat and icons for the chain, the shield and the purge.

const HEAT_BAR := Rect2(216, 5, 100, 6)

var _chain := SkillIcon.new()
var _shield := SkillIcon.new()
var _purge := SkillIcon.new()
var _game: CombatRoom:
	get:
		return _main as CombatRoom


func setup(main: Arena, palette: Dictionary) -> void:
	super(main, palette)
	_place(_chain, 84, SkillGlyphs.hook, "C", palette.bond)
	_place(_shield, 152, SkillGlyphs.shield, "V", palette.shield)
	_place(_purge, 192, SkillGlyphs.purge, "SPACE", palette.purge)
	_chain.flashes = false


func _update_icons() -> void:
	super()
	var heat := _game.heat
	var retribution := _game.binder.retribution_fraction()
	_attack.glyph = SkillGlyphs.retribution if retribution > 0.0 else SkillIcon.draw_slash
	_attack.color = Color(_palette.retribution if retribution > 0.0 else _palette.player)
	_attack.show_state(true, 0.0, retribution)

	var act := _game.chain.next_act()
	match act:
		Chain.Act.BIND:
			_chain.glyph = SkillGlyphs.bind
		Chain.Act.PULL:
			_chain.glyph = SkillGlyphs.pull
		Chain.Act.LEAP:
			_chain.glyph = SkillGlyphs.leap
		_:
			_chain.glyph = SkillGlyphs.hook
	_chain.label = "" if act == Chain.Act.MISS else Chain.Act.keys()[act]
	_chain.show_state(act != Chain.Act.MISS, 0.0, _game.chain.hold_fraction())

	_shield.show_state(_game.shield.can_raise(), _game.shield.wait_fraction(), _game.shield.standing_fraction())

	var minimum := float(_main.balance.heat.purge.minimum)
	_purge.show_state(heat.can_purge(), 1.0 if heat.is_rampaging() else 1.0 - minf(heat.value / minimum, 1.0), 0.0)
	_purge.urges = heat.can_purge() and heat.is_scorching()


func _draw_more() -> void:
	var heat := _game.heat
	var full := heat.rampage_left / float(_main.balance.heat.rampageTime) if heat.is_rampaging() else float(heat.value) / Heat.FULL
	_bar(HEAT_BAR, full, _game.heat_color(Color(_palette.bond)))
	var tick := HEAT_BAR.position.x + HEAT_BAR.size.x * float(_main.balance.heat.scorchAt) / Heat.FULL
	draw_line(Vector2(tick, HEAT_BAR.position.y - 2.0), Vector2(tick, HEAT_BAR.end.y + 2.0), _color, 1.0)
	_text(Vector2(172, 12), "RAMPAGE" if heat.is_rampaging() else "HEAT")
