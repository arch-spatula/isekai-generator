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

	await _check_facing(current_scene as Arena)
	await _check_quiet_damage(current_scene as Arena)
	await _check_shooter(current_scene as Arena)
	await _check_aim_and_thrust(current_scene as Arena)
	await _check_guard(current_scene as Arena)
	_check_health_colour()

	for message in _failures:
		printerr("FAIL: " + message)
	print("smoke: %d failure(s)" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)


## Alone in the middle of the room, with the wave logic switched off.
func _clear(main: Arena) -> void:
	main.set_physics_process(false)
	for enemy in main.living_enemies():
		enemy.free()
	main.player.position = Vector2(160, 88)


func _check_facing(main: Arena) -> void:
	_clear(main)
	Input.action_press("move_right")
	Input.action_press("move_up")
	await _ticks(4)
	var diagonal := Vector2(1, -1).normalized()
	_check(main.player.facing.is_equal_approx(diagonal), "two keys face the diagonal")
	Input.action_release("move_up")
	await _ticks(3)
	_check(main.player.facing.is_equal_approx(diagonal), "letting go of one key first keeps it for a moment")
	await _ticks(6)
	_check(main.player.facing == Vector2.RIGHT, "holding the other key then turns")
	Input.action_release("move_right")


func _check_quiet_damage(main: Arena) -> void:
	_clear(main)
	var enemy := main.spawn_enemy("walker", Vector2(220, 88))
	var at := enemy.position
	enemy.hurt_quietly(10)
	await _ticks(2)
	_check(enemy.health == 20 and enemy.position == at and Engine.time_scale == 1.0, "quiet damage neither pushes nor freezes")
	enemy.hurt_quietly(99)
	_check(not enemy.is_alive(), "but it can kill")


func _check_shooter(main: Arena) -> void:
	_clear(main)
	var player := main.player
	player.health = 100
	var shooter := main.spawn_enemy("shooter", Vector2(230, 88))
	while shooter.state != ArenaEnemy.State.TELEGRAPH:
		await physics_frame
	await create_timer(0.35).timeout
	_check(absf(shooter.cast_fraction() - 0.5) < 0.1 and player.health == 100, "a bar fills while a shooter aims")
	await create_timer(1.2).timeout
	_check(player.health == 90 and shooter.position.x > 235.0, "the shot takes 10 and the shooter backs off, left %d at %s" % [player.health, shooter.position])
	_clear(main)
	var shot := Shot.spawn(main, Vector2(40, 88), Vector2.LEFT, main.balance.enemies.shooter)
	await create_timer(0.4).timeout
	_check(not is_instance_valid(shot), "a wall stops a shot")


## A walker that stands still where it is put.
func _still(main: Arena, at: Vector2) -> ArenaEnemy:
	var enemy := main.spawn_enemy("walker", at)
	enemy.set_physics_process(false)
	enemy.health = 1000
	return enemy


func _swing(main: Arena) -> void:
	main.player.press("attack")
	while main.player.state == ArenaPlayer.State.FREE:
		await physics_frame
	while main.player.state != ArenaPlayer.State.FREE:
		await physics_frame


func _check_aim_and_thrust(main: Arena) -> void:
	_clear(main)
	var player := main.player
	player.facing = Vector2.RIGHT
	var aside := _still(main, player.position + Vector2.from_angle(deg_to_rad(20)) * 30.0)
	_check(player.aim(40.0) == Vector2.RIGHT, "without aimDegrees the attack goes where the player faces")
	player._data.aimDegrees = 22.5
	_check(player.aim(40.0).is_equal_approx(Vector2.from_angle(deg_to_rad(20))), "with aimDegrees it turns to an enemy within that angle")
	aside.position = player.position + Vector2.from_angle(deg_to_rad(30)) * 30.0
	_check(player.aim(40.0) == Vector2.RIGHT, "but not to one further aside")
	player._data.erase("aimDegrees")
	aside.free()
	var hit: Dictionary = main.balance.combo[0].duplicate()
	hit.erase("arcDegrees")
	hit.range = 50
	hit.width = 10
	var combo: Array = main.balance.combo
	var saved: Dictionary = combo[0]
	combo[0] = hit
	var inside := _still(main, player.position + Vector2(44, 9))
	var outside := _still(main, player.position + Vector2(30, 11))
	await _swing(main)
	combo[0] = saved
	_check(inside.health < 1000 and outside.health == 1000, "a hit with a width is a thrust: a band, not an arc")


func _check_guard(main: Arena) -> void:
	_clear(main)
	var player := main.player
	player.facing = Vector2.RIGHT
	var guard := _still(main, player.position + Vector2(24, 0))
	guard._data = guard._data.duplicate()
	guard._data.guardDegrees = 120
	guard._data.turnDegrees = 90
	guard._enter(ArenaEnemy.State.CHASE, 0.0)
	guard.facing = Vector2.LEFT
	await _swing(main)
	_check(guard.health == 1000 and guard._block_show > 0.0, "a raised shield catches a hit from the front")
	guard.facing = Vector2.RIGHT
	await _swing(main)
	_check(guard.health < 1000, "but not from behind")
	var before := guard.health
	guard.facing = Vector2.LEFT
	guard.lower_guard(1.0)
	await _swing(main)
	_check(guard.health < before, "nor while it is lowered")
	guard.lower_guard(0.0)
	guard._enter(ArenaEnemy.State.CHASE, 0.0)
	guard.facing = Vector2.DOWN
	guard.set_physics_process(true)
	await physics_frame
	await physics_frame
	var turned := rad_to_deg(Vector2.DOWN.angle_to(guard.facing))
	_check(absf(turned) > 0.5 and absf(turned) < 4.0, "it turns at turnDegrees a second, turned %.1f in two ticks" % turned)
	guard.free()


func _check_health_colour() -> void:
	_check(ArenaHud.health_color(1.0).is_equal_approx(ArenaHud.HEALTH_FULL) and ArenaHud.health_color(0.5).is_equal_approx(ArenaHud.HEALTH_HALF) and ArenaHud.health_color(0.0).is_equal_approx(ArenaHud.HEALTH_LOW), "the health bar is green when full, yellow at half and red when empty")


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
