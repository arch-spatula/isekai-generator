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
	_check_rolls()
	await _check_numbers(current_scene as Arena)
	await _check_sounds(current_scene as Arena)
	await _check_heal(current_scene as Arena)
	await _check_lunge(current_scene as Arena)
	await _check_aim(current_scene as Arena)
	await _check_friends(current_scene as Arena)
	await _check_moves(current_scene as Arena)
	await _check_dodge_cancel(current_scene as Arena)
	await _check_lunging_enemy(current_scene as Arena)

	# Quitting while a sound still plays can report it as a leaked resource, so the scene goes first.
	current_scene.free()
	await _ticks(3)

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
	shooter.set_physics_process(false)
	var walker := main.spawn_enemy("walker", player.position + Vector2(15, 0))
	while walker.state != ArenaEnemy.State.TELEGRAPH:
		await physics_frame
	_check(not walker.is_warning(), "white only in its last moment")
	var plain := Color(main.balance.enemies.walker.color)
	var at_start := walker._body_color()
	await create_timer(0.15).timeout
	var cast := Color(main.balance.palette.cast)
	_check(_gap(walker._body_color(), cast) < _gap(at_start, cast) and at_start != plain, "its body takes the bar's color as the attack nears")
	_check(absf(walker.cast_fraction() - 0.4) < 0.15, "and while a melee attack winds up, %.2f" % walker.cast_fraction())
	while walker.state == ArenaEnemy.State.TELEGRAPH and not walker.is_warning():
		await physics_frame
	_check(walker._timer <= ArenaEnemy.CAST_WARN, "which is the last 0.2 s")
	_check(_gap(walker._body_color(), Color.WHITE) < 0.6, "when the body flashes white too, %s" % walker._body_color())
	walker.free()
	shooter.set_physics_process(true)
	await create_timer(1.2).timeout
	_check(player.health == 90 and shooter.position.x > 235.0, "the shot takes 10 and the shooter backs off, left %d at %s" % [player.health, shooter.position])
	_clear(main)
	var shot := Shot.spawn(main, Vector2(40, 88), Vector2.LEFT, main.balance.enemies.shooter)
	await create_timer(0.4).timeout
	_check(not is_instance_valid(shot), "a wall stops a shot")


func _check_rolls() -> void:
	var seen: Dictionary = {}
	var crits := 0
	for i in 2000:
		var hit := DamageRoll.roll(10.0, { "spread": 0.2 })
		seen[hit.amount] = true
		crits += 1 if hit.critical else 0
	_check(seen.keys().all(func(amount: int) -> bool: return amount >= 8 and amount <= 12) and seen.has(8) and seen.has(12), "a spread of 0.2 rolls 8 to 12, got %s" % [seen.keys()])
	_check(crits == 0, "no critical hits without a chance")
	_check(DamageRoll.roll(10.0, {}).amount == 10, "no spread rolls the base")
	var sure := DamageRoll.roll(10.0, { "critChance": 1.0 })
	_check(sure.critical and sure.amount == 15, "a critical hit takes 1.5 times by default")
	_check(DamageRoll.roll(10.0, {}, true).critical, "a critical hit can be forced")
	crits = 0
	for i in 4000:
		crits += 1 if DamageRoll.roll(10.0, { "critChance": 0.25 }).critical else 0
	_check(crits > 800 and crits < 1200, "a 0.25 chance crits about a quarter of the time, %d of 4000" % crits)


func _check_numbers(main: Arena) -> void:
	_clear(main)
	main.player.health = 100
	var enemy := main.spawn_enemy("walker", Vector2(220, 88))
	enemy.set_physics_process(false)
	enemy.hurt(7, main.player.position, false)
	enemy.hurt(15, main.player.position, false, ArenaEnemy.HIT_PUSH, true)
	main.player.take_hit(4)
	var texts: Array = _numbers(main).map(func(number: DamageNumber) -> String: return number.text)
	_check(texts.has("7") and texts.has("15!") and texts.has("-4"), "hits show numbers, a critical one with ! and one taken with -, got %s" % [texts])
	_check(["physical", "magic", "fire", "ice", "poison", "bleed"].all(func(type: String) -> bool: return DamageNumber.styles.has(type)), "six damage types have a look")
	enemy.hurt(3, main.player.position, false, ArenaEnemy.HIT_PUSH, false, "fire")
	_check(_numbers(main).any(func(number: DamageNumber) -> bool: return number.text == "3" and number.damage_type == "fire"), "a hit shows in its damage type")
	main.player.health = 100
	await create_timer(0.6).timeout
	var shot := Shot.spawn(main, main.player.position + Vector2(30, 0), Vector2.LEFT, main.balance.enemies.shooter.merged({ "damageType": "ice" }))
	await create_timer(0.4).timeout
	_check(not is_instance_valid(shot) and _numbers(main).any(func(number: DamageNumber) -> bool: return number.text == "-10" and number.damage_type == "ice"), "a shot carries its enemy's damage type to the player")
	await create_timer(1.0).timeout
	_check(main.effects.get_children().all(func(node: Node) -> bool: return not node is DamageNumber), "and the numbers fade away")


func _check_sounds(main: Arena) -> void:
	_clear(main)
	var sfx := main.sfx
	var player := main.player
	_check(sfx._streams.size() == 3 and ["swing", "hit", "crit"].all(func(sound: String) -> bool: return sfx._streams.has(sound)), "the three attack sounds are loaded, %s" % [sfx._streams.keys()])
	sfx.forget()
	player.facing = Vector2.RIGHT
	player.press("attack")
	await create_timer(0.4).timeout
	_check(sfx.has_played("swing") and not sfx.has_played("hit"), "a swing at nothing only swishes")
	sfx.forget()
	var enemy := main.spawn_enemy("walker", player.position + Vector2(20, 0))
	enemy.set_physics_process(false)
	player.press("attack")
	await create_timer(0.4).timeout
	_check(sfx.has_played("swing") and sfx.has_played("hit") and not sfx.has_played("crit"), "a swing that lands also hits")
	main.balance.player.critChance = 1.0
	sfx.forget()
	player.press("attack")
	await create_timer(0.4).timeout
	main.balance.player.erase("critChance")
	_check(sfx.has_played("crit"), "a critical hit has its own sound")


func _check_heal(main: Arena) -> void:
	_clear(main)
	var player := main.player
	player.health = player.max_health - 20
	player.heal(40)
	_check(player.health == player.max_health and player.last_heal == 20 and player.heal_flash() > 0.9, "a heal fills up to the top and remembers it gave 20")
	_check(_numbers(main).any(func(number: DamageNumber) -> bool: return number.text == "+20" and number.damage_type == "heal"), "and shows +20, not +40")
	var before := _numbers(main).size()
	player.heal(10)
	_check(_numbers(main).size() == before and player.last_heal == 20, "a heal at full health shows nothing")
	await create_timer(0.7).timeout
	_check(player.heal_flash() == 0.0, "the glow fades")


func _check_lunge(main: Arena) -> void:
	_clear(main)
	var player := main.player
	await create_timer(0.6).timeout
	player.facing = Vector2.RIGHT
	var start := player.position
	player.press("attack")
	await create_timer(0.3).timeout
	_check(absf(player.position.x - start.x - 6.0) < 0.5 and player.position.y == start.y, "the first hit lunges 6 the way the player faces, moved %s" % [player.position - start])
	await create_timer(0.4).timeout

	start = player.position
	Input.action_press("move_up")
	player.press("attack")
	await create_timer(0.3).timeout
	Input.action_release("move_up")
	_check(player.facing == Vector2.UP and absf(start.y - player.position.y - 6.0) < 0.5, "a held arrow turns the lunge, moved %s" % [player.position - start])
	await create_timer(0.4).timeout

	player.facing = Vector2.RIGHT
	var enemy := main.spawn_enemy("walker", player.position + Vector2(14, 0))
	enemy.set_physics_process(false)
	start = player.position
	player.press("attack")
	await create_timer(0.3).timeout
	var gap := enemy.position.x - player.position.x
	_check(gap >= enemy.radius + ArenaPlayer.RADIUS and player.position.x >= start.x, "a lunge stops short of the enemy ahead, gap %.1f" % gap)
	enemy.free()
	await create_timer(0.4).timeout

	for entry: Dictionary in main.balance.combo:
		entry.moveScale = 1.0
	player.facing = Vector2.RIGHT
	start = player.position
	player.press("attack")
	await _ticks(2)
	Input.action_press("move_down")
	await create_timer(0.2).timeout
	Input.action_release("move_down")
	_check(player.position.y - start.y > 8.0 and player.facing == Vector2.RIGHT, "with moveScale the player walks while attacking and keeps the aim, moved %s" % [player.position - start])
	for entry: Dictionary in main.balance.combo:
		entry.erase("moveScale")
	await create_timer(0.4).timeout
	player.facing = Vector2.RIGHT
	start = player.position
	player.press("attack")
	await _ticks(2)
	Input.action_press("move_down")
	await create_timer(0.2).timeout
	Input.action_release("move_down")
	_check(player.position.y == start.y, "without it the attack roots the player but for the lunge, moved %s" % [player.position - start])
	await create_timer(0.4).timeout

	# A hit stop sets the time scale to 0, so a tick can pass no time while a lunge or a dodge is under way.
	player.press("attack")
	await _ticks(2)
	player._physics_process(0.0)
	_check(player.position.is_finite(), "a tick with no time does not break the lunge, at %s" % [player.position])
	await create_timer(0.4).timeout
	player.press("dodge")
	await _ticks(2)
	player._physics_process(0.0)
	_check(player.position.is_finite(), "nor the dodge, at %s" % [player.position])


func _check_aim(main: Arena) -> void:
	_clear(main)
	await create_timer(0.6).timeout
	var player := main.player
	player.facing = Vector2.RIGHT
	var at := player.global_position
	var aside := main.spawn_enemy("walker", at + Vector2.from_angle(deg_to_rad(15.0)) * 60.0)
	aside.set_physics_process(false)
	player._hit = { "aimAssist": 25.0 }
	var aim := player.aim_direction()
	_check(absf(rad_to_deg(aim.angle()) - 15.0) < 0.5, "with aimAssist a hit turns to an enemy 15 degrees off, %.1f" % rad_to_deg(aim.angle()))
	player._hit = {}
	_check(player.aim_direction() == Vector2.RIGHT, "without it the hit goes the way the player faces")
	player._hit = { "aimAssist": 25.0 }
	aside.position = at + Vector2.from_angle(deg_to_rad(40.0)) * 60.0
	_check(player.aim_direction() == Vector2.RIGHT, "an enemy outside the angle is not aimed at")
	aside.position = at + Vector2.from_angle(deg_to_rad(10.0)) * 90.0
	var near := main.spawn_enemy("walker", at + Vector2.from_angle(deg_to_rad(-11.0)) * 40.0)
	near.set_physics_process(false)
	_check(absf(rad_to_deg(player.aim_direction().angle()) + 11.0) < 0.5, "of two about as far off, the nearer is aimed at")
	aside.position = at + Vector2.from_angle(deg_to_rad(3.0)) * 90.0
	_check(absf(rad_to_deg(player.aim_direction().angle()) - 3.0) < 0.5, "otherwise the one least off")
	# A swing with aimAssist is drawn and lands the way it aims.
	near.free()
	aside.position = at + Vector2.from_angle(deg_to_rad(20.0)) * 34.0
	var arcs: Array = main.balance.combo.map(func(entry: Dictionary) -> float: return entry.arcDegrees)
	for entry: Dictionary in main.balance.combo:
		entry.aimAssist = 25.0
		entry.arcDegrees = 20.0
	player.press("attack")
	await create_timer(0.3).timeout
	_check(aside.health < aside.max_health, "a narrow swing that aims reaches an enemy 20 degrees off, %d" % aside.health)
	for i in main.balance.combo.size():
		main.balance.combo[i].erase("aimAssist")
		main.balance.combo[i].arcDegrees = arcs[i]
	aside.free()


func _check_friends(main: Arena) -> void:
	_clear(main)
	var player := main.player
	player.health = player.max_health
	var cart := Protected.new()
	cart.setup(main, 50, 6.0, Color.BROWN)
	cart.position = player.position + Vector2(100, 0)
	main.add_child(cart)
	var walker := main.spawn_enemy("walker", player.position + Vector2(120, 0))
	await _ticks(2)
	_check(main.friends() == [player, cart], "a Protected joins the player's side")
	_check(walker._target() == cart, "an enemy goes for the nearest of the player's side")
	for i in 300:
		if cart.health < cart.max_health:
			break
		await physics_frame
	_check(cart.health == 42 and player.health == player.max_health, "and its strike lands on it, %d" % cart.health)
	walker.free()
	var shot := Shot.spawn(main, cart.position + Vector2(40, 0), Vector2.LEFT, main.balance.enemies.shooter)
	await create_timer(0.5).timeout
	_check(not is_instance_valid(shot) and cart.health == 32 and player.health == player.max_health, "a shot stops at the first of the side it meets, %d" % cart.health)
	cart.heal(5)
	_check(cart.health == 37, "it can be healed")
	cart.take_hit(99)
	_check(not cart.is_alive() and main.friends() == [player], "and falls off the side at 0")
	cart.free()


## How far apart two colors are, by their red, green and blue.
func _gap(one: Color, other: Color) -> float:
	return Vector3(one.r, one.g, one.b).distance_to(Vector3(other.r, other.g, other.b))


func _check_moves(main: Arena) -> void:
	_clear(main)
	var player := main.player
	var brute := main.spawn_enemy("brute", player.position + Vector2(100, 0))
	brute.set_physics_process(false)
	var names := func(distance: float) -> Array: return brute.moves_in_reach(distance).map(func(each: Dictionary) -> String: return each.name)
	_check(names.call(20.0) == ["smash", "quake"] and names.call(50.0) == ["charge"] and names.call(80.0).is_empty(), "an enemy with moves picks among those in reach, %s %s" % [names.call(20.0), names.call(50.0)])
	brute.position = player.position + Vector2(50, 0)
	brute._enter(ArenaEnemy.State.TELEGRAPH, 0.0)
	_check(brute.move.name == "charge" and is_equal_approx(brute._timer, 0.7) and brute.attack() == brute.move, "and winds that move up for its time, %s" % brute.move.name)
	brute.move = brute._data.moves[0]
	brute._enter(ArenaEnemy.State.RECOVER, 0.0)
	_check(brute._chain == "smash2" and brute._can_attack(), "a move with a follow-up commits to it")
	brute.position = player.position + Vector2(100, 0)
	brute._enter(ArenaEnemy.State.TELEGRAPH, 0.0)
	_check(brute.move.name == "smash2", "even out of reach")
	brute.move = brute._data.moves[0]
	brute.state = ArenaEnemy.State.TELEGRAPH
	brute._enter(ArenaEnemy.State.RECOVER, 0.0)
	brute._enter(ArenaEnemy.State.STAGGER, 0.3)
	_check(brute._chain == "", "a stagger breaks the chain")
	brute.position = player.position
	_check(not brute.moves_in_reach(brute._reach_to_target()).is_empty(), "standing right on its target it still has moves in reach")
	_check(not brute.enraged() and is_equal_approx(brute.pace(), 1.0), "above half health it is calm")
	brute.hurt(brute.health - brute.max_health / 2, player.position, false)
	_check(brute.enraged() and is_equal_approx(brute.pace(), 0.8) and is_equal_approx(brute.weight_of(brute._data.moves[3]), 3.0), "at half it grows enraged: quicker, and quaking more")
	_check(_numbers(main).any(func(n: DamageNumber) -> bool: return n.text == "ENRAGED"), "and ENRAGED shows")
	brute.position = player.position + Vector2(20, 0)
	brute._enter(ArenaEnemy.State.TELEGRAPH, 0.0)
	_check(is_equal_approx(brute._timer, float(brute.move.telegraph) * 0.8), "its wind-ups take 0.8 of the time, %.2f" % brute._timer)
	brute.free()
	var walker := main.spawn_enemy("walker", player.position + Vector2(100, 0))
	walker.set_physics_process(false)
	walker._enter(ArenaEnemy.State.TELEGRAPH, 0.0)
	_check(walker.move.is_empty() and walker.attack() == walker._data and is_equal_approx(walker._timer, 0.4), "one without moves keeps its own attack")
	walker.free()


func _check_dodge_cancel(main: Arena) -> void:
	_clear(main)
	var player := main.player
	await create_timer(0.8).timeout
	for at_state: int in [ArenaPlayer.State.WINDUP, ArenaPlayer.State.ACTIVE, ArenaPlayer.State.RECOVERY]:
		player._enter(ArenaPlayer.State.FREE, 0.0)
		player._dodge_wait = 0.0
		player.press("attack")
		for i in 60:
			if player.state == at_state:
				break
			await physics_frame
		player.press("dodge")
		await _ticks(1)
		_check(player.state == ArenaPlayer.State.DODGE, "a dodge cancels a swing in state %d" % at_state)
		await create_timer(0.3).timeout


func _check_lunging_enemy(main: Arena) -> void:
	_clear(main)
	var player := main.player
	var brute := main.spawn_enemy("brute", player.position + Vector2(55, 0))
	await _ticks(1)
	brute.set_physics_process(false)
	brute.facing = Vector2.LEFT
	brute._enter(ArenaEnemy.State.TELEGRAPH, 0.0)
	_check(brute.move.name == "charge", "from 50 px the brute charges")
	_check(is_equal_approx(brute.warn_zone(), 1.0 - 0.2 / 0.7), "the bar marks where the last 0.2 s begins, %.2f" % brute.warn_zone())
	var from := brute.position.x
	brute.set_physics_process(true)
	for i in 60:
		if brute.state != ArenaEnemy.State.TELEGRAPH:
			break
		await physics_frame
	var moved := from - brute.position.x
	_check(absf(moved - 24.0) < 2.0, "a move with a step lunges that far while it winds up, %.1f" % moved)
	brute.free()
	var close := main.spawn_enemy("brute", player.position + Vector2(36, 0))
	await _ticks(1)
	close.set_physics_process(false)
	close.facing = Vector2.LEFT
	# From 31 px it may charge or quake; only the charge lunges.
	for i in 30:
		close._enter(ArenaEnemy.State.TELEGRAPH, 0.0)
		if close.move.name == "charge":
			break
	close.set_physics_process(true)
	for i in 60:
		if close.state != ArenaEnemy.State.TELEGRAPH:
			break
		await physics_frame
	var gap := close.position.x - player.position.x
	_check(gap >= close.radius + ArenaPlayer.RADIUS, "but stops short of its target, gap %.1f" % gap)
	close.free()
	player.health = player.max_health


func _numbers(main: Arena) -> Array:
	return main.effects.get_children().filter(func(node: Node) -> bool: return node is DamageNumber)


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
