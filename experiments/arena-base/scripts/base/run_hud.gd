class_name RunHud
extends ArenaHud
## The basic HUD for a run of rooms: the potion in an item slot of its own at the bottom right, apart from the
## skills, and the room and the gold at the top right. A game extends this the way it extends `ArenaHud`.

const ITEM_SLOT := Vector2(278, LOWER_TOP)
## Where the room line sits; a game writes its own lines under the gold.
const RUN_TEXT := Vector2(232, 12)

var _potion := SkillIcon.new()


## A potion bottle about 8 by 12, its top left corner at `at`.
static func potion_at(on: CanvasItem, at: Vector2, ink: Color) -> void:
	on.draw_rect(Rect2(at + Vector2(3, 0), Vector2(2, 3)), ink.lightened(0.4))
	on.draw_rect(Rect2(at + Vector2(0, 3), Vector2(8, 9)), ink)


func setup(main: Arena, palette: Dictionary) -> void:
	super(main, palette)
	_potion.position = ITEM_SLOT
	_potion.glyph = func(icon: CanvasItem, ink: Color) -> void: potion_at(icon, Vector2(4, 2), ink)
	_potion.key = "Q"
	_potion.color = Color(palette.potion)
	_potion.flashes = false
	add_child(_potion)


func _update_icons() -> void:
	super()
	var run := _main as RoomRun
	_potion.label = "x%d" % run.potions
	_potion.show_state(run.potions > 0 and run.player.health < run.player.max_health, 0.0, 0.0)


## Game: the line at the top right that says where in the run the player is.
func _run_text() -> String:
	return "ROOM %d/%d %s" % [Run.room, int(_main.balance.run.rooms), Run.kind.to_upper()]


func _draw_more() -> void:
	_text(RUN_TEXT, _run_text())
	draw_string(get_theme_default_font(), RUN_TEXT + Vector2(0, 10), "GOLD %d" % Run.gold, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(_palette.gold))
