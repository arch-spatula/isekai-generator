extends SceneTree
## Headless checks that the base alone is a playable fight. Run after `godot --headless --path . --import`:
##   godot --headless --path . -s res://tests/smoke_test.gd
## Exits 0 when every check passes and 1 otherwise.

var _failures: PackedStringArray = []


func _initialize() -> void:
	await process_frame
	var main := _load()
	var player := main.player
	_check(main.living_enemies().size() == 2, "the first wave appears")

	var enemy := main.living_enemies()[0]
	main.living_enemies()[1].free()
	enemy.position = player.position + Vector2(60, 0)
	for i in 300:
		await physics_frame
		if player.health < 100:
			break
	_check(player.health == 92, "an enemy walks up and strikes for 8")

	player.press("dodge")
	await _ticks(2)
	_check(player.state == ArenaPlayer.State.DODGE and player.dodge_fraction() < 0.2, "the dodge works and has to recharge")
	await create_timer(0.8).timeout

	player.position = Vector2(160, 88)
	player.facing = Vector2.RIGHT
	enemy.position = Vector2(184, 88)
	enemy.set_physics_process(false)
	player.press("attack")
	for i in 120:
		await physics_frame
		if enemy.health == 0:
			break
		player.press("attack")
	_check(enemy.health == 0, "the three-hit combo takes 30 health")
	enemy.set_physics_process(true)

	await create_timer(2.0).timeout
	_check(main.wave == 2 and main.living_enemies().size() == 3, "the next wave follows")
	for each in main.living_enemies():
		each.hurt(30, player.position, false)
	await _ticks(3)
	_check(main.result == Arena.Result.CLEAR, "beating the last wave clears the room")
	main.restart()
	await _ticks(5)
	_check((current_scene as Arena).wave == 1 and not (current_scene as Arena).has_ended(), "a restart begins again")

	for message in _failures:
		printerr("FAIL: " + message)
	print("smoke: %d failure(s)" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)


func _load() -> Arena:
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Arena
	root.add_child(main)
	current_scene = main
	return main


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
