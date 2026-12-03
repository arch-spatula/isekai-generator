class_name CombatRoom
extends Arena
## The chain binder's room: the arena plus the chain, the heat and the shield.

const LAYOUT: Array[String] = [
	"####################",
	"#..................#",
	"#..................#",
	"#....o........o....#",
	"#..................#",
	"#.........P........#",
	"#..................#",
	"#....o........o....#",
	"#..................#",
	"#..................#",
	"####################",
]

var chain: Chain
var heat: Heat
var shield: EarthShield
## `player` with the binder's own skills.
var binder: Player


func spawn_enemy(type: String, at: Vector2) -> Enemy:
	return super(type, at) as Enemy


## `calm` while the heat is low, then the scorch color, then blinking white in a rampage.
func heat_color(calm: Color) -> Color:
	if heat.is_rampaging():
		return Color(balance.palette.rampage if fmod(heat.rampage_left, 0.2) > 0.1 else balance.palette.scorch)
	return Color(balance.palette.scorch) if heat.is_scorching() else calm


func _layout() -> Array[String]:
	return LAYOUT


## Arrow keys leave the left hand on Z X C V and Space; WASD leaves the right hand on J K L U I.
func _skill_keys() -> Dictionary:
	return { "chain": [KEY_L, KEY_C], "shield": [KEY_U, KEY_V], "purge": [KEY_I, KEY_SPACE] }


func _skill_buttons() -> Dictionary:
	return { "chain": JOY_BUTTON_Y, "shield": JOY_BUTTON_B, "purge": JOY_BUTTON_RIGHT_SHOULDER }


func _make_player() -> ArenaPlayer:
	binder = Player.new()
	return binder


func _make_enemy() -> ArenaEnemy:
	return Enemy.new()


func _make_hud() -> ArenaHud:
	return Hud.new()


func _build_under_fighters() -> void:
	shield = EarthShield.new()
	shield.setup(self, balance)
	add_child(shield)


func _build_over_fighters() -> void:
	chain = Chain.new()
	chain.setup(self, balance)
	add_child(chain)
	heat = Heat.new()
	heat.setup(self, balance)
	add_child(heat)
