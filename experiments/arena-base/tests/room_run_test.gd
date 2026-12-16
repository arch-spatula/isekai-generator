extends SceneTree
## Headless checks of the run of rooms in scenes/rooms.tscn. Run after `godot --headless --path . --import`:
##   godot --headless --path . -s res://tests/room_run_test.gd
## Exits 0 when every check passes and 1 otherwise.

var _failures: PackedStringArray = []


func _initialize() -> void:
	await process_frame
	Run.reset(1)
	var main := _load()
	await _check_one_screen(main)
	await _check_drops(main)
	main = await _check_exits(main)
	await _check_large_room(main)
	await _check_offscreen(main)
	main = await _check_shop(main)
	main = await _check_boss(main)
	await _check_restart(main)

	current_scene.free()
	await _ticks(3)
	for message in _failures:
		printerr("FAIL: " + message)
	print("room run: %d failure(s)" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)


func _check_one_screen(main: RoomRun) -> void:
	_check(main.stage == RoomRun.Stage.WAITING and main.living_enemies().is_empty(), "a room starts with a moment before the first wave")
	_check(main.room.is_wall(_cell(Vector2i(19, 2))) and main.room.is_wall(_cell(Vector2i(19, 7))), "its exits are shut")
	for i in 300:
		if main.stage != RoomRun.Stage.WAITING:
			break
		await physics_frame
	_check(main.living_enemies().size() == main.balance.waves[0].size(), "then the first wave comes")
	_check(main.living_enemies().all(func(e: ArenaEnemy) -> bool: return e.position.distance_to(main.player.position) >= 140.0), "far from the player")
	main._next_wave_in = 999.0
	for each in main.living_enemies():
		each.set_physics_process(false)
	main.player.position = Vector2(290, 150)
	await _ticks(3)
	_check(main.get_viewport().canvas_transform.origin.is_equal_approx(Vector2.ZERO), "a room the size of the screen does not scroll, %s" % main.get_viewport().canvas_transform.origin)
	_check(main.living_enemies().all(func(e: ArenaEnemy) -> bool: return main.is_on_screen(e.global_position)), "and every enemy in it is on the screen")


func _check_drops(main: RoomRun) -> void:
	for each in main.living_enemies():
		each.free()
	var player := main.player
	player.position = Vector2(60, 40)
	var gold := Run.gold
	var enemy := main.spawn_enemy("walker", Vector2(200, 88))
	enemy.hurt(99, Vector2(160, 88), false)
	await _ticks(2)
	var coins := main.pickups()
	var worth: int = coins.reduce(func(sum: int, coin: Pickup) -> int: return sum + coin.amount, 0)
	_check(worth >= 2 and worth <= 5 and coins.all(func(coin: Pickup) -> bool: return coin.kind == "gold") and Run.gold == gold, "a beaten walker scatters 2 to 5 gold, %d" % worth)
	var potion := Pickup.drop(main, Vector2(250, 150), "potion", 1)
	var relic := Pickup.drop(main, Vector2(250, 40), "relic", 1)
	relic.glyph = func(on: CanvasItem, lift: float) -> void: on.draw_circle(Vector2(0, -lift), 3.0, Color.GOLD)
	main.wave = main.balance.waves.size()
	await create_timer(1.5).timeout
	_check(Run.gold == gold + worth and potion.taken and main.potions == 2, "a clear room draws gold and potions to the player")
	_check(not relic.taken and relic.position.distance_to(Vector2(250, 40)) < 11.0, "but not a game's own kind")
	main._leave_pickups()
	_check(not relic.taken, "which is not taken along either")
	relic.free()
	var weapon := Pickup.drop(main, player.position, "weapon", 1)
	weapon.by_walking = false
	weapon.glyph = func(on: CanvasItem, lift: float) -> void: on.draw_rect(Rect2(-4, -2 - lift, 8, 2), Color.SILVER)
	weapon.position = player.position
	await create_timer(0.4).timeout
	_check(not weapon.taken, "one that is not taken by walking stays underfoot")
	weapon.take()
	_check(weapon.taken, "until the game takes it")
	player.health = 50
	var press := InputEventAction.new()
	press.action = "potion"
	press.pressed = true
	Input.parse_input_event(press)
	await _ticks(2)
	_check(player.health == 90 and main.potions == 1, "Q drinks a potion for 40, %d" % player.health)


func _check_exits(main: RoomRun) -> RoomRun:
	_check(main.stage == RoomRun.Stage.OPEN and main.exits.size() == 2 and main.exits[0] != main.exits[1], "a clear room opens two exits to different rooms, %s" % [main.exits])
	_check(not main.room.is_wall(_cell(Vector2i(19, 2))), "the exit tiles open")
	main.exits = ["fight", "shop"]
	Run.gold = 20
	Run.carried["keepsake"] = 3
	main.player.health = 77
	main.player.position = _cell(Vector2i(19, 2))
	await _ticks(5)
	main = current_scene as RoomRun
	_check(Run.room == 2 and Run.kind == "fight", "walking into the upper exit goes to its room")
	_check(main.player.position.x < 48.0, "leaving by the right, the player comes in on the left, %s" % main.player.position)
	_check(main.player.health == 77 and main.potions == 1 and Run.gold == 20 and Run.carried.keepsake == 3, "health, potions, gold and the game's own things carry over")
	return main


func _check_large_room(main: RoomRun) -> void:
	var bounds := main.room.bounds()
	_check(bounds.size == Vector2(640, 288), "the second room is twice the screen wide and more than it high, %s" % bounds.size)
	for i in 300:
		if main.stage != RoomRun.Stage.WAITING:
			break
		await physics_frame
	main._next_wave_in = 999.0
	for each in main.living_enemies():
		each.set_physics_process(false)
	var player := main.player
	player.position = Vector2(320, 144)
	await _ticks(3)
	var screen := main.get_viewport().canvas_transform * player.global_position
	_check(screen.distance_to(Vector2(160, 90)) < 1.5, "in a larger room the camera keeps the player in the middle, %s" % screen)
	player.position = Vector2(24, 24)
	await _ticks(3)
	_check(main.get_viewport().canvas_transform.origin.is_equal_approx(Vector2.ZERO), "and stops at the room's top left")
	player.position = Vector2(620, 270)
	await _ticks(3)
	_check(main.get_viewport().canvas_transform.origin.is_equal_approx(Vector2(-320, -108)), "and at its bottom right, %s" % main.get_viewport().canvas_transform.origin)
	_check(main.room.marked("A")[0].y == 0 and main.room.marked("B")[0].y == 17, "its exits are in the top and bottom walls")


func _check_offscreen(main: RoomRun) -> void:
	for each in main.living_enemies():
		each.free()
	var player := main.player
	player.position = Vector2(100, 100)
	main.balance.enemies.shooter.attackRange = 400
	var shooter := main.spawn_enemy("shooter", Vector2(400, 100))
	shooter.set_physics_process(false)
	await _ticks(3)
	var hud := _hud(main)
	_check(not main.is_on_screen(shooter.global_position) and not shooter._can_attack(), "an enemy off the screen does not start an attack")
	_check(hud.offscreen_enemies() == [shooter], "and the HUD points to it")
	var mark := RunHud.offscreen_mark(main.get_viewport().canvas_transform * shooter.global_position, Vector2(320, 180))
	_check(mark.x > 300.0 and mark.x < 320.0 and absf(mark.y - 90.0) < 20.0, "from the screen's right edge, %s" % mark)
	player.position = Vector2(300, 100)
	await _ticks(3)
	_check(main.is_on_screen(shooter.global_position) and shooter._can_attack() and hud.offscreen_enemies().is_empty(), "on the screen it may attack and needs no arrow")
	main.balance.enemies.shooter.attackRange = 108
	shooter.free()


func _check_shop(main: RoomRun) -> RoomRun:
	main.wave = main.balance.waves.size()
	await _ticks(3)
	main.exits = ["shop", "fight"]
	Run.gold = 20
	var signs := main.sign_spots()
	_check(signs[0].y > Room.TILE and signs[1].y < main.room.bounds().end.y - Room.TILE, "the signs sit inside the room, below the top exit and above the bottom one, %s" % [signs])
	main.player.position = _cell(main.room.marked("A")[0])
	await _ticks(5)
	main = current_scene as RoomRun
	await _ticks(2)
	_check(main.player.position.y > main.room.bounds().size.y * 0.6, "leaving by the top, the player comes in at the bottom, %s" % main.player.position)
	_check(Run.kind == "shop" and main.stage == RoomRun.Stage.OPEN and main.pads.size() == 2 and main.living_enemies().is_empty(), "a shop has no fight and two potions for sale")
	var potions := main.potions
	main.player.position = main.pads[0].position
	await _ticks(3)
	_check(Run.gold == 5 and main.potions == potions + 1, "standing on one buys it for 15")
	main.player.position = main.pads[1].position
	await _ticks(3)
	_check(Run.gold == 5 and not main.pads[1].sold, "not without the gold")
	return main


func _check_boss(main: RoomRun) -> RoomRun:
	_check(Run.choices_after(4, main.balance) == ["boss"], "room 5 is a boss alone")
	Run.room = 4
	main.exits = ["boss"]
	main.player.position = _cell(main.room.marked("A")[0])
	await _ticks(5)
	main = current_scene as RoomRun
	_check(Run.room == 5 and main.balance.waves == [["brute", "walker", "walker"]], "it holds the brute and its escort, %s" % [main.balance.waves])
	await create_timer(RoomRun.START_DELAY + 0.1).timeout
	for each in main.living_enemies():
		each.hurt(999, Vector2.ZERO, false)
	await _ticks(3)
	_check(main.result == Arena.Result.CLEAR, "beating the last room wins the run")
	var lines := main.result_lines()
	_check(lines.size() == 4 and lines[0] == "ROOM 5/5" and lines[1].begins_with("TIME ") and lines[2] == "GOLD %d" % Run.gold, "the end shows the room, the time and the gold, %s" % [lines])
	main.player.health = main.player.max_health
	_check(main.rank() == "S" and main.result_lines()[3] == "SCORE 100", "a won run is ranked by its score, here the health kept: %s %s" % [main.rank(), main.result_lines()[3]])
	main.player.health = main.player.max_health / 2
	_check(main.rank() == "B", "half the health is rank B, %s" % main.rank())
	return main


func _check_restart(main: RoomRun) -> void:
	main.restart()
	await _ticks(5)
	main = current_scene as RoomRun
	_check(Run.room == 1 and Run.gold == 0 and Run.carried.is_empty() and main.potions == 1 and not main.has_ended(), "a restart begins a new run")
	main.player.take_hit(999)
	await _ticks(2)
	_check(main.result == Arena.Result.DOWN, "going down loses the run")
	_check(main.rank() == "" and not main.result_lines().any(func(line: String) -> bool: return line.begins_with("SCORE")), "and has no rank or score")


func _hud(main: RoomRun) -> RunHud:
	for layer in main.get_children():
		if layer is CanvasLayer:
			for child in layer.get_children():
				if child is RunHud:
					return child
	return null


func _cell(cell: Vector2i) -> Vector2:
	return Vector2(cell) * Room.TILE + Vector2.ONE * Room.TILE / 2.0


func _load() -> RoomRun:
	var main := (load("res://scenes/rooms.tscn") as PackedScene).instantiate() as RoomRun
	root.add_child(main)
	current_scene = main
	return main


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
