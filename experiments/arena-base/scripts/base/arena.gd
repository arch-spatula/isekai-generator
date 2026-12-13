class_name Arena
extends Node2D
## One room of fighting: builds it from data/balance.json, sends the waves, gives hit feedback, and
## decides when the fight has ended. A game extends this and overrides the functions marked "Game:".
## The camera follows the player and stops at the room's edges, so a room as large as the screen stays still and a
## larger one scrolls. An enemy off the screen does not start an attack on the player, and the HUD points to it from
## the edge.
## The player's side is the player and every node in the `FRIEND_GROUP` (a companion, a gate, a wagon): enemies go
## for the nearest of them, and their strikes and shots land on any of them.

enum Result { FIGHTING, CLEAR, DOWN }

const HIT_EFFECT := "impacts/hit-spark"
## The hit-spark sheet's pivot is on the ground, this far below the burst.
const HIT_EFFECT_LIFT := 20.0
const HIT_STOP := 0.07
const SHAKE_TIME := 0.1
const SHAKE_PIXELS := 1
const SPAWN_GAP := 24.0
## Nodes on the player's side join this group. Each has `is_alive()`, `can_be_hit()`, `take_hit(amount, critical,
## damage_type)` and a `radius`.
const FRIEND_GROUP := "friend"

var balance: Dictionary
var room: Room
var player: ArenaPlayer
var effects: Node2D
var sfx: Sfx
var camera: Camera2D
var wave: int = 0
var result: Result = Result.FIGHTING
var elapsed: float = 0.0

var _enemies: Node2D
var _wave_delay: float = 0.0
var _shake: float = 0.0


func _ready() -> void:
	# A restart can come while the last fight was paused or in a hit stop.
	Engine.time_scale = 1.0
	get_tree().paused = false
	InputSetup.register(_skill_keys(), _skill_buttons())
	balance = Balance.load_balance()
	RenderingServer.set_default_clear_color(Color(balance.palette.wall))
	room = Room.new()
	room.build(_layout(), balance.palette)
	add_child(room)
	sfx = Sfx.new()
	add_child(sfx)
	_build_under_fighters()
	_enemies = Node2D.new()
	add_child(_enemies)
	player = _make_player()
	player.setup(self, balance)
	player.position = room.player_start()
	add_child(player)
	camera = _make_camera()
	player.add_child(camera)
	_build_over_fighters()
	effects = Node2D.new()
	add_child(effects)
	var ui := CanvasLayer.new()
	add_child(ui)
	var hud := _make_hud()
	hud.setup(self, balance.palette)
	ui.add_child(hud)
	var pause := PauseMenu.new()
	pause.setup(self, Color(balance.palette.ui))
	ui.add_child(pause)
	_start_next_wave()


## Whether `at` is on the screen now, or within `margin` px of it.
func is_on_screen(at: Vector2, margin: float = 0.0) -> bool:
	var screen := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(margin)
	return screen.has_point(get_viewport().canvas_transform * at)


## Game: the room as rows of `#` wall, `o` pillar, `.` floor and one `P` for the player's start.
func _layout() -> Array[String]:
	return [
		"####################",
		"#..................#",
		"#..................#",
		"#..................#",
		"#..................#",
		"#.........P........#",
		"#..................#",
		"#..................#",
		"#..................#",
		"#..................#",
		"####################",
	]


## Game: keys and gamepad buttons for its own skills, by action name.
func _skill_keys() -> Dictionary:
	return {}


func _skill_buttons() -> Dictionary:
	return {}


## Game: its own player, enemy and HUD.
func _make_player() -> ArenaPlayer:
	return ArenaPlayer.new()


func _make_enemy() -> ArenaEnemy:
	return ArenaEnemy.new()


func _make_hud() -> ArenaHud:
	return ArenaHud.new()


## Game: nodes drawn and processed before the fighters, and after them.
func _build_under_fighters() -> void:
	pass


func _build_over_fighters() -> void:
	pass


## Game: the lines the end screen shows under the result, such as the time or what was kept.
func result_lines() -> Array[String]:
	return ["TIME %.1fs" % elapsed]


## Game: a rank for how well it went, such as "S", shown beside the result; empty for none.
func rank() -> String:
	return ""


## Game: what a beaten enemy leaves behind. `data` is its entry in `enemies`.
func enemy_beaten(_enemy: ArenaEnemy, _data: Dictionary) -> void:
	pass


## Game: whether something of its own stops a shot on its way to `next`, and what that does to it.
func stops_shot(_shot: Shot, _next: Vector2) -> bool:
	return false


## The radius of anyone on the player's side.
static func body_radius(friend: Node2D) -> float:
	return float(friend.get("radius")) if friend.get("radius") != null else ArenaPlayer.RADIUS


## The player's side still standing: the player and the living members of `FRIEND_GROUP`.
func friends() -> Array[Node2D]:
	var standing: Array[Node2D] = []
	if player.is_alive():
		standing.append(player)
	for friend: Node2D in get_tree().get_nodes_in_group(FRIEND_GROUP):
		if friend.is_alive():
			standing.append(friend)
	return standing


func living_enemies() -> Array[ArenaEnemy]:
	var living: Array[ArenaEnemy] = []
	for enemy: ArenaEnemy in _enemies.get_children():
		if enemy.is_alive():
			living.append(enemy)
	return living


func spawn_enemy(type: String, at: Vector2) -> ArenaEnemy:
	var enemy := _make_enemy()
	enemy.setup(self, type, balance)
	enemy.position = at
	_enemies.add_child(enemy)
	return enemy


func has_ended() -> bool:
	return result != Result.FIGHTING


func restart() -> void:
	get_tree().reload_current_scene()


## Feedback for a landed hit, all starting at the moment of damage: spark, freeze and screen shake.
func show_hit(at: Vector2, direction: Vector2) -> void:
	EffectPlayer.spawn(effects, HIT_EFFECT, at, direction, HIT_EFFECT_LIFT)
	shake()
	_hit_stop()


func shake() -> void:
	_shake = SHAKE_TIME


## Kept inside the room. Where the room is no larger than the screen, the limits are the screen's, so it stays put
## with the room at its top left as before.
func _make_camera() -> Camera2D:
	var view := Camera2D.new()
	var bounds := room.bounds()
	var screen := get_viewport_rect().size
	view.limit_left = int(bounds.position.x)
	view.limit_top = int(bounds.position.y)
	view.limit_right = int(maxf(bounds.end.x, bounds.position.x + screen.x))
	view.limit_bottom = int(maxf(bounds.end.y, bounds.position.y + screen.y))
	return view


func _physics_process(delta: float) -> void:
	if has_ended():
		return
	elapsed += delta
	if not player.is_alive():
		result = Result.DOWN
	elif living_enemies().is_empty():
		if wave == balance.waves.size():
			result = Result.CLEAR
			return
		_wave_delay -= delta
		if _wave_delay <= 0.0:
			_start_next_wave()


func _start_next_wave() -> void:
	var types: Array = balance.waves[wave]
	wave += 1
	_wave_delay = balance.waveDelay
	var taken: Array[Vector2] = []
	for point in room.spawn_points(player.position, balance.spawnDistance):
		if taken.size() == types.size():
			break
		if taken.all(func(other: Vector2) -> bool: return other.distance_to(point) >= SPAWN_GAP):
			spawn_enemy(types[taken.size()], point)
			taken.append(point)


func _process(delta: float) -> void:
	if _shake <= 0.0:
		return
	_shake -= delta
	var offset := Vector2.ZERO
	if _shake > 0.0:
		offset = Vector2(randi_range(-SHAKE_PIXELS, SHAKE_PIXELS), randi_range(-SHAKE_PIXELS, SHAKE_PIXELS))
	camera.offset = offset


func _hit_stop() -> void:
	Engine.time_scale = 0.0
	await get_tree().create_timer(HIT_STOP, true, false, true).timeout
	Engine.time_scale = 1.0
