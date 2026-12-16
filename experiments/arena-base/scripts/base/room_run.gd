class_name RoomRun
extends Arena
## A run of rooms. The player came in through the last room's exit, so the fight starts as soon as a room does: the
## first wave comes after a moment, far from the player. Beaten enemies drop gold and sometimes a potion (Q drinks
## one). Once a room is clear, gold and potions are drawn to the player and the exits (`A` and `B` in the layout)
## open under signs that name the next room; walking into one goes on. Exits may be in any wall; the next room lets
## the player in on the side opposite the one they left by. The rooms in `run.bosses` hold a boss;
## beating the last room wins the run. A shop has no fight, sells potions, and its exits are open from the start.
## Rooms may be larger than the screen: the camera follows, and enemies off it neither attack nor go unmarked.
## What carries between rooms is in `Run`; restarting begins a new run.
## A game extends this and overrides the functions marked "Game:".

enum Stage { WAITING, FIGHTING, OPEN }

const EXIT_MARKS := ["A", "B"]
const WAVE_DELAY := 1.0
## The first wave comes this long after the room starts, so it does not land on the player at once.
const START_DELAY := 0.8
## A shop's potions lie this far above and below the middle of the room.
const SHOP_SPREAD := 24.0

var stage: int = Stage.WAITING
## The kind of room behind each exit; one entry when the next room is a boss.
var exits: Array[String] = []
var pads: Array[ShopPad] = []
var potions: int = 0
var pickup_layer: Node2D

var _next_wave_in: float = START_DELAY
var _signs: Node2D


func _ready() -> void:
	super()
	if Run.health >= 0:
		player.health = mini(Run.health, player.max_health)
	potions = Run.potions if Run.potions >= 0 else int(balance.potion.start)
	elapsed = Run.time
	for mark in EXIT_MARKS:
		_set_marked(mark, Room.WALL)
	if Run.entry != "":
		player.position = _entry_point(Run.entry)
	_restore()
	if Run.kind == "shop":
		var middle := room.bounds().get_center()
		for side: float in [-1.0, 1.0]:
			var pad := ShopPad.new()
			pad.setup(self, int(balance.potion.price))
			pad.position = middle + Vector2(0, side * SHOP_SPREAD)
			add_child(pad)
			pads.append(pad)
		_open_exits()


## Game: takes up what the run carries for the game from `Run.carried`, once the room is built.
func _restore() -> void:
	pass


## Game: puts what the run carries for the game into `Run.carried`, as the player leaves the room.
func _carry() -> void:
	pass


## Game: what a room just cleared leaves behind, such as a reward in its middle. Not called for a shop.
func _on_cleared() -> void:
	pass


## Game: what taking a pickup does. The base knows gold and potions; a game adds its own kinds.
func take_pickup(pickup: Pickup) -> void:
	match pickup.kind:
		"gold":
			Run.gold += pickup.amount
		"potion":
			potions += pickup.amount


## Game: the layouts the rooms of the run go through in turn; each may be any size. Exits are marked `A` and `B`.
func _layouts() -> Array:
	return [
		[
			"####################",
			"#..................#",
			"#..................A",
			"#..................A",
			"#..................#",
			"#.P................#",
			"#..................#",
			"#..................B",
			"#..................B",
			"#..................#",
			"####################",
		],
		[
			"##############################AA########",
			"#......................................#",
			"#..........o..............o............#",
			"#......................................#",
			"#......................................#",
			"#.P.............###....................#",
			"#......................................#",
			"#......................................#",
			"#..........o..............o............#",
			"#......................................#",
			"#......................................#",
			"#...............###....................#",
			"#......................................#",
			"#......................................#",
			"#..........o..............o............#",
			"#......................................#",
			"#......................................#",
			"##############################BB########",
		],
	]


## Game: the waves of a room of `kind`. Deeper rooms send more; `run.pool` lists each enemy type with the room it
## joins from, an elite room puts `run.eliteLead` at the front of every wave, and a boss comes with `run.bossEscort`.
func _waves_for(kind: String) -> Array:
	var run: Dictionary = balance.run
	if kind == "shop":
		return []
	if kind == "boss":
		return [[run.bosses[str(Run.room)]] + run.bossEscort]
	var size := 2 + Run.room / 3
	var waves: Array = []
	for i in (3 if kind == "elite" else 2):
		var group: Array = []
		for j in size + i:
			group.append(_pick_enemy())
		if kind == "elite":
			for j in run.eliteLead.size():
				group[j] = run.eliteLead[j]
		waves.append(group)
	return waves


## Game: its own items, apart from the skills. Q drinks a potion.
func _skill_keys() -> Dictionary:
	return { "potion": [KEY_Q] }


func _skill_buttons() -> Dictionary:
	return { "potion": JOY_BUTTON_LEFT_SHOULDER }


func _make_hud() -> ArenaHud:
	return RunHud.new()


## The room reached, the time and the gold, and for a won run its score.
func result_lines() -> Array[String]:
	var lines: Array[String] = ["ROOM %d/%d" % [Run.room, int(balance.run.rooms)], "TIME %.1fs" % elapsed, "GOLD %d" % Run.gold]
	if result == Result.CLEAR and balance.run.has("ranks"):
		lines.append("SCORE %d" % roundi(score()))
	return lines


## Game: how well a won run went, from 0 to 100. The base counts the health kept.
func score() -> float:
	return 100.0 * player.health / player.max_health


## The first of `run.ranks` whose `score` the run reached; none for a lost run or without `run.ranks`.
func rank() -> String:
	if result != Result.CLEAR or not balance.run.has("ranks"):
		return ""
	var reached := score()
	for entry: Dictionary in balance.run.ranks:
		if reached >= float(entry.score):
			return entry.rank
	return ""


## Where each exit's sign is written: inside the room, a tile in from the exit's middle.
func sign_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for i in exits.size():
		var cells := room.marked(EXIT_MARKS[i])
		var middle := Vector2.ZERO
		for cell in cells:
			middle += Vector2(cell) * Room.TILE + Vector2.ONE * Room.TILE / 2.0
		middle /= cells.size()
		spots.append(middle + _inward(_side_of(cells[0])) * Room.TILE)
	return spots


## Drinks a potion if there is one and health is not full.
func drink() -> void:
	if potions > 0 and player.is_alive() and player.health < player.max_health:
		potions -= 1
		player.heal(int(balance.potion.heal))


func enemy_beaten(enemy: ArenaEnemy, data: Dictionary) -> void:
	drop_loot(enemy.global_position, data)


## What a beaten enemy leaves: gold rolled from its `gold` range (more in an elite room), scattered as big coins
## worth `bigCoin` and small coins worth 1, and a potion by its `potionChance` or `potion.dropChance`.
func drop_loot(at: Vector2, data: Dictionary) -> void:
	var span: Array = data.get("gold", [0, 0])
	var gold := roundi(Run.rng.randi_range(int(span[0]), int(span[1])) * gold_scale())
	var big := int(balance.bigCoin)
	for i in gold / big:
		Pickup.drop(self, at, "gold", big)
	for i in gold % big:
		Pickup.drop(self, at, "gold", 1)
	if Run.rng.randf() < float(data.get("potionChance", balance.potion.dropChance)):
		Pickup.drop(self, at, "potion", 1)


func pickups() -> Array[Pickup]:
	var lying: Array[Pickup] = []
	for pickup: Pickup in pickup_layer.get_children():
		if not pickup.taken:
			lying.append(pickup)
	return lying


func is_last_room() -> bool:
	return Run.room == int(balance.run.rooms)


## How much more gold enemies of this room drop.
func gold_scale() -> float:
	return float(balance.run.eliteGoldScale) if Run.kind == "elite" else 1.0


func restart() -> void:
	Run.reset()
	super()


func _layout() -> Array[String]:
	var layouts := _layouts()
	var layout: Array[String] = []
	layout.assign(layouts[(Run.room - 1) % layouts.size()])
	return layout


func _build_under_fighters() -> void:
	balance.waves = _waves_for(Run.kind)
	pickup_layer = Node2D.new()
	add_child(pickup_layer)


func _build_over_fighters() -> void:
	_signs = Node2D.new()
	_signs.draw.connect(_draw_signs)
	add_child(_signs)


func _unhandled_input(event: InputEvent) -> void:
	# A potion is drunk at once, whatever the player is doing.
	if event.is_action_pressed("potion"):
		drink()


func _physics_process(delta: float) -> void:
	if has_ended():
		return
	elapsed += delta
	if not player.is_alive():
		result = Result.DOWN
		return
	for pickup in pickups():
		pickup.offer(player)
	match stage:
		Stage.WAITING:
			_next_wave_in -= delta
			if _next_wave_in <= 0.0:
				stage = Stage.FIGHTING
				_start_next_wave()
		Stage.FIGHTING:
			if not living_enemies().is_empty():
				return
			if wave < balance.waves.size():
				_next_wave_in -= delta
				if _next_wave_in <= 0.0:
					_start_next_wave()
			elif is_last_room():
				result = Result.CLEAR
			else:
				_on_cleared()
				_open_exits()
		Stage.OPEN:
			for pad in pads:
				pad.offer(player)
			var door := _exit_under(player.global_position)
			if door >= 0:
				_leave(exits[door])


## Every wave comes at least `run.spawnDistance` from the player; in a large room, that is off the screen.
func _start_next_wave() -> void:
	if stage != Stage.FIGHTING or wave >= balance.waves.size():
		return
	var types: Array = balance.waves[wave]
	wave += 1
	_next_wave_in = WAVE_DELAY
	var taken: Array[Vector2] = []
	for point in room.spawn_points(player.position, float(balance.run.spawnDistance)):
		if taken.size() == types.size():
			break
		if taken.all(func(other: Vector2) -> bool: return other.distance_to(point) >= SPAWN_GAP):
			spawn_enemy(types[taken.size()], point)
			taken.append(point)


func _pick_enemy() -> String:
	var pool: Array[String] = []
	for entry: Dictionary in balance.run.pool:
		if Run.room >= int(entry.from):
			pool.append(entry.type)
	return pool[Run.rng.randi_range(0, pool.size() - 1)]


func _open_exits() -> void:
	for pickup in pickups():
		pickup.pull()
	exits = Run.choices_after(Run.room, balance)
	for i in exits.size():
		_set_marked(EXIT_MARKS[i], Room.FLOOR)
	stage = Stage.OPEN
	_signs.queue_redraw()


## Which exit `at` has walked into, or -1.
func _exit_under(at: Vector2) -> int:
	for i in exits.size():
		for cell in room.marked(EXIT_MARKS[i]):
			if Rect2(Vector2(cell) * Room.TILE, Vector2.ONE * Room.TILE).has_point(at):
				return i
	return -1


func _leave(kind: String) -> void:
	Run.entry = _side_of(room.marked(EXIT_MARKS[exits.find(kind)])[0])
	_leave_pickups()
	_carry()
	Run.room += 1
	Run.kind = kind
	Run.health = player.health
	Run.potions = potions
	Run.time = elapsed
	get_tree().reload_current_scene()


## What follows the player and is still on its way comes along; anything else stays where it lies.
func _leave_pickups() -> void:
	for pickup in pickups():
		if pickup.follows:
			pickup.take()


func _set_marked(mark: String, tile: Vector2i) -> void:
	for cell in room.marked(mark):
		room.set_cell(cell, 0, tile)


## The wall a cell of the room's edge is in.
func _side_of(cell: Vector2i) -> String:
	var size := Vector2i(room.bounds().size) / Room.TILE
	if cell.x == 0:
		return "left"
	if cell.x == size.x - 1:
		return "right"
	return "top" if cell.y == 0 else "bottom"


func _inward(side: String) -> Vector2:
	return { "left": Vector2.RIGHT, "right": Vector2.LEFT, "top": Vector2.DOWN, "bottom": Vector2.UP }[side]


## The floor nearest the middle of the wall opposite `left_by`, a tile and a half in.
func _entry_point(left_by: String) -> Vector2:
	var bounds := room.bounds()
	var inset := Room.TILE * 1.5
	var wanted: Vector2 = {
		"right": Vector2(bounds.position.x + inset, bounds.get_center().y),
		"left": Vector2(bounds.end.x - inset, bounds.get_center().y),
		"top": Vector2(bounds.get_center().x, bounds.end.y - inset),
		"bottom": Vector2(bounds.get_center().x, bounds.position.y + inset),
	}[left_by]
	var best := room.player_start()
	for point in room.spawn_points(wanted, 0.0):
		if point.distance_to(wanted) < best.distance_to(wanted):
			best = point
	return best


## Each sign is written inside the room beside its exit: before a right exit, after a left one, centered under a top
## exit and over a bottom one.
func _draw_signs() -> void:
	if stage != Stage.OPEN:
		return
	var font := ThemeDB.fallback_font
	var spots := sign_spots()
	for i in exits.size():
		var text := exits[i].to_upper()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := spots[i] + Vector2(-width / 2.0, 3.0)
		match _side_of(room.marked(EXIT_MARKS[i])[0]):
			"right":
				at.x = spots[i].x - width + Room.TILE / 2.0 - 2.0
			"left":
				at.x = spots[i].x - Room.TILE / 2.0 + 2.0
		_signs.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color.BLACK)
		_signs.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(balance.palette.gold if exits[i] == "boss" else balance.palette.ui))
