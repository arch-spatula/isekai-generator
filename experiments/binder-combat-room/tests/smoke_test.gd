extends SceneTree
## Headless checks for stages 1 to 3 of docs/spec/binder-combat-room.md.
## Run after `godot --headless --path . --import`:
##   godot --headless --path . -s res://tests/smoke_test.gd
## Exits 0 when every check passes and 1 otherwise. Expected numbers are the spec's, not read back
## from the code under test.

const OPEN := Vector2(160, 88)

var _failures: PackedStringArray = []
var _main: CombatRoom


func _initialize() -> void:
	await process_frame
	await _check_combo_and_armor()
	await _check_enemy_attack()
	await _check_walking()
	await _check_bond_damage()
	await _check_bond_movement()
	await _check_bond_lifetime()
	await _check_targets()
	await _check_chain_button()
	await _check_dodge_wait()
	await _check_heat_gain()
	await _check_scorch()
	await _check_rampage()
	await _check_purge()
	await _check_keys()
	await _check_waves_and_restart()
	for message in _failures:
		printerr("FAIL: " + message)
	print("smoke: %d failure(s)" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)


## A fresh room with no enemies in it and the wave logic switched off.
func _fresh() -> void:
	if _main != null:
		_main.free()
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate() as CombatRoom
	root.add_child(_main)
	_main.set_physics_process(false)
	for enemy in _main.living_enemies():
		enemy.free()
	_main.player.position = OPEN
	await _ticks(2)


## An enemy that stands still until its physics is switched back on.
func _dummy(type: String, offset: Vector2) -> Enemy:
	var enemy := _main.spawn_enemy(type, OPEN + offset)
	enemy.set_physics_process(false)
	return enemy


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _press(action: String) -> void:
	_main.player.press(action)
	await _ticks(2)


func _until_free() -> void:
	for i in 300:
		if _main.player.state == Player.State.FREE:
			return
		await physics_frame
	_check(false, "the player becomes free again")


func _check_combo_and_armor() -> void:
	await _fresh()
	var soldier := _dummy("soldier", Vector2(30, 0))
	var armor: Array[int] = []
	_main.player.press("attack")
	for hit in 3:
		var before := soldier.armor
		for i in 120:
			await physics_frame
			if soldier.armor != before:
				break
		armor.append(soldier.armor)
		_main.player.press("attack")
	_check(armor == [90, 80, 35], "the combo takes 10, 10 and 45 armor, got %s" % [armor])
	_check(soldier.health == 40, "health is untouched while armor is left")
	soldier.take_hit(15, 3.0, OPEN, true)
	_check(soldier.armor == 0 and soldier.health == 40, "damage beyond the last armor is dropped")
	soldier.take_hit(10, 1.0, OPEN, false)
	_check(soldier.health == 30, "without armor a hit takes health")


func _check_enemy_attack() -> void:
	await _fresh()
	var goblin := _main.spawn_enemy("goblin", OPEN + Vector2(18, 0))
	var player := _main.player
	for i in 180:
		await physics_frame
		if goblin.state == Enemy.State.TELEGRAPH:
			break
	_check(goblin.state == Enemy.State.TELEGRAPH, "a goblin in range telegraphs")
	_check(player.health == 100, "the telegraph itself does no damage")
	await create_timer(0.5).timeout
	_check(player.health == 92, "a goblin's strike takes 8")
	goblin.position = OPEN + Vector2(18, 0)
	goblin._enter(Enemy.State.TELEGRAPH, 0.4)
	goblin.take_hit(15, 3.0, OPEN, true)
	_check(goblin.state == Enemy.State.STAGGER, "the third hit breaks a goblin's telegraph")
	var soldier := _dummy("soldier", Vector2(0, 40))
	soldier._enter(Enemy.State.TELEGRAPH, 0.7)
	soldier.take_hit(15, 3.0, OPEN, true)
	_check(soldier.state == Enemy.State.TELEGRAPH, "the third hit does not break a soldier's telegraph")


## Enemies reach the player from behind a pillar and from against a wall.
func _check_walking() -> void:
	for start: Array in [["soldier", Vector2(112, 56), Vector2(64, 56)], ["goblin", Vector2(112, 56), Vector2(64, 56)], ["soldier", Vector2(24, 88), Vector2(90, 88)], ["soldier", Vector2(249, 50), Vector2(200, 61.6)]]:
		await _fresh()
		_main.player.position = start[2]
		var enemy := _main.spawn_enemy(start[0], start[1])
		for i in 600:
			await physics_frame
			if enemy.state == Enemy.State.TELEGRAPH:
				break
		_check(enemy.state == Enemy.State.TELEGRAPH, "a %s at %s reaches the player at %s" % start)


func _check_bond_damage() -> void:
	await _fresh()
	var goblin := _dummy("goblin", Vector2(30, 0))
	var soldier := _dummy("soldier", Vector2(60, 0))
	_main.chain.bind(goblin, soldier)
	goblin.take_hit(10, 1.0, OPEN, false)
	_check(soldier.armor == 100 and soldier.health == 35, "8.1-1: half of 10 reaches the soldier's health past its armor")
	_check(goblin.health == 20, "8.1-2: shared damage does not come back")
	soldier.take_hit(15, 3.0, OPEN, true)
	_check(goblin.health == 12 and soldier.armor == 55, "the armor multiplier is not shared: 15 shares 8")

	await _fresh()
	goblin = _dummy("goblin", Vector2(24, 8))
	soldier = _dummy("soldier", Vector2(28, -10))
	_main.chain.bind(goblin, soldier)
	await _press("attack")
	await _until_free()
	_check(goblin.health == 15, "8.1-3: hitting both at once costs the goblin 10 + 5, has %d" % goblin.health)


func _check_bond_movement() -> void:
	await _fresh()
	var goblin := _dummy("goblin", Vector2(-60, 0))
	var soldier := _dummy("soldier", Vector2(60, 0))
	_main.chain.bind(goblin, soldier)
	var soldier_at := soldier.position
	await create_timer(0.6).timeout
	var gap := goblin.position.distance_to(soldier.position)
	_check(gap <= 64.5, "8.1-4: bound enemies are at most 64 apart, are %.1f" % gap)
	_check(soldier.position.distance_to(soldier_at) < 0.5, "8.1-4: the heavy one stays and the light one is dragged")

	await _fresh()
	var first := _dummy("goblin", Vector2(-60, 0))
	var second := _dummy("goblin", Vector2(60, 0))
	_main.chain.bind(first, second)
	await create_timer(0.6).timeout
	_check(absf((first.position.x + second.position.x) / 2.0 - OPEN.x) < 1.0, "8.1-4: equals are dragged equally")
	_check(first.position.distance_to(second.position) <= 64.5, "8.1-4: equals end at most 64 apart")

	await _fresh()
	var rooted := _main.spawn_enemy("goblin", OPEN + Vector2(40, 10))
	_main.chain.bind(_main.room.pillars[3], rooted)
	var at := rooted.position
	rooted.take_hit(10, 1.0, OPEN, false)
	await create_timer(3.7).timeout
	_check(rooted.position == at, "8.1-5: an enemy bound to a pillar does not move, even when hit")
	await create_timer(1.0).timeout
	_check(rooted.position != at, "8.1-5: it moves again after 4 seconds")


func _check_bond_lifetime() -> void:
	await _fresh()
	var chain := _main.chain
	var a := _dummy("goblin", Vector2(30, 0))
	var b := _dummy("goblin", Vector2(30, 30))
	var c := _dummy("soldier", Vector2(30, -30))
	chain.bind(a, b)
	chain.bind(a, c)
	a.take_hit(10, 1.0, OPEN, false)
	_check(b.health == 30 and c.health == 35, "8.1-6: a new bond replaces the old one")
	a.take_hit(30, 1.0, OPEN, false)
	_check(c.health == 20, "8.1-6: the killing hit still shares half")
	a.set_physics_process(true)
	await _ticks(30)
	_check(chain.bond_a == null and chain.bond_b == null, "8.1-6: a death ends the bond")
	_check(not is_instance_valid(a), "the dead enemy is gone")
	chain.bind(b, c)
	await create_timer(5.7).timeout
	_check(chain.bond_a != null, "a bond between enemies still holds before 6 seconds")
	await create_timer(0.5).timeout
	_check(chain.bond_a == null, "a bond between enemies ends after 6 seconds")


func _check_targets() -> void:
	await _fresh()
	var chain := _main.chain
	var pillars := _main.room.pillars
	# The first pillar is at tile (5, 3); stand left of it with an enemy hidden right behind it.
	_main.player.position = pillars[0].position + Vector2(-30, 0)
	var hidden := _main.spawn_enemy("goblin", pillars[0].position + Vector2(30, 0))
	hidden.set_physics_process(false)
	_main.player.facing = Vector2.RIGHT
	await _ticks(2)
	_check(chain.aim == pillars[0], "the pillar in front is the target")
	chain.held = pillars[0]
	chain._hold_left = 3.0
	await _ticks(2)
	_check(chain.aim == null, "8.1-7: neither a hidden enemy nor, while holding a pillar, another pillar is a target")
	# Between two pillars of the same column, 32 from each.
	_main.player.position = (pillars[0].position + pillars[2].position) / 2.0
	_main.player.facing = Vector2.DOWN
	await _ticks(2)
	_check(chain.aim == null, "8.1-7: a pillar is no target while another is held")
	chain.held = null
	await _ticks(2)
	_check(chain.aim == pillars[2], "the same pillar is a target with a free hand")
	_main.player.facing = Vector2.RIGHT
	_main.player.position = OPEN
	var near := _dummy("goblin", Vector2(40, 0))
	_dummy("goblin", Vector2(60, 0))
	await _ticks(2)
	_check(chain.aim == near, "the nearest enemy ahead is the target")
	_main.player.facing = Vector2.UP
	await _ticks(2)
	_check(chain.aim == null, "nothing beside or behind the player is a target")


func _check_chain_button() -> void:
	await _fresh()
	var chain := _main.chain
	var player := _main.player
	var goblin := _dummy("goblin", Vector2(0, -60))
	var soldier := _dummy("soldier", Vector2(0, 60))
	player.facing = Vector2.UP
	await _ticks(2)
	_check(chain.next_act() == Chain.Act.HOOK, "with a target and nothing held the button hooks")
	await _press("chain")
	await _until_free()
	await _ticks(1)
	_check(chain.held == goblin, "the hook catches the goblin")
	_check(chain.next_act() == Chain.Act.PULL, "facing only the held goblin the button pulls")
	player.facing = Vector2.DOWN
	await _ticks(2)
	_check(chain.next_act() == Chain.Act.BIND, "facing another enemy the button binds")
	await _press("chain")
	await _until_free()
	await _ticks(1)
	_check(chain.bond_a == goblin and chain.bond_b == soldier and chain.held == null, "binding ties both and frees the hand")
	chain.release_bond()

	player.facing = Vector2.UP
	goblin.position = OPEN + Vector2(0, -60)
	goblin.set_physics_process(true)
	goblin._enter(Enemy.State.RECOVER, 5.0)
	chain.held = goblin
	chain._hold_left = 3.0
	await _ticks(1)
	await _press("chain")
	await create_timer(0.25).timeout
	_check(goblin.position.distance_to(OPEN + Vector2(0, -14)) < 3.0, "8.1-8: a pulled goblin lands in front of the player")
	_check(goblin.state == Enemy.State.STAGGER, "a pulled goblin is stunned")
	_check(player.position == OPEN, "8.1-8: pulling a goblin does not move the player")
	goblin.free()

	player.facing = Vector2.DOWN
	chain.held = soldier
	chain._hold_left = 3.0
	await _ticks(2)
	_check(chain.next_act() == Chain.Act.LEAP, "with a heavy enemy held the button leaps")
	await _press("chain")
	await _until_free()
	var gap := player.position.distance_to(soldier.position)
	_check(absf(gap - 16.0) < 3.0 and soldier.position == OPEN + Vector2(0, 60), "8.1-8: the player flies to a soldier, gap %.1f" % gap)

	player.position = OPEN
	chain.held = soldier
	chain._hold_left = 3.0
	soldier.position = OPEN + Vector2(0, 120)
	await _ticks(2)
	_check(chain.held == null, "a held target beyond 110 slips away")
	player.facing = Vector2.RIGHT
	chain.held = _dummy("goblin", Vector2(30, 0))
	chain._hold_left = 3.0
	await _ticks(2)
	_check(chain.next_act() == Chain.Act.BIND and chain.aim is Pillar, "a pillar ahead is a target to bind to")
	chain.held.free()
	chain.held = null
	player.facing = Vector2.UP
	await _ticks(2)
	await _press("chain")
	_check(player.state == Player.State.MISS, "without any target the chain misses")


func _check_dodge_wait() -> void:
	await _fresh()
	var player := _main.player
	await _press("dodge")
	_check(player.state == Player.State.DODGE, "a dodge starts")
	_check(player.dodge_fraction() < 0.2, "the dodge gauge empties")
	await _until_free()
	await _press("dodge")
	_check(player.state == Player.State.FREE, "a second dodge has to wait")
	await create_timer(0.55).timeout
	_check(player.dodge_fraction() == 1.0, "the dodge gauge fills again")
	await _press("dodge")
	_check(player.state == Player.State.DODGE, "after half a second it works again")


func _check_heat_gain() -> void:
	await _fresh()
	var heat := _main.heat
	await _press("attack")
	await _until_free()
	_check(heat.value == 0, "a swing that hits nothing gives no heat")
	_dummy("soldier", Vector2(30, 8))
	var goblin := _dummy("goblin", Vector2(30, -12))
	await _press("attack")
	await _until_free()
	_check(heat.value == 5, "a swing gives 5 however many it hits, got %d" % heat.value)
	await _press("chain")
	await _until_free()
	await _ticks(1)
	_check(_main.chain.held != null and heat.value == 11, "a hook gives 6")
	await _press("chain")
	await _until_free()
	await _ticks(1)
	_check(_main.chain.bond_a != null and heat.value == 17, "a bond gives 6")
	await create_timer(1.0).timeout
	_check(heat.value == 17 and goblin.health == 20, "heat does not cool by itself, and calm chains do not burn")


func _check_scorch() -> void:
	await _fresh()
	var heat := _main.heat
	var goblin := _dummy("goblin", Vector2(30, 0))
	heat.value = 59
	await _press("attack")
	await _until_free()
	_check(goblin.health == 20, "at 59 a hit still does 10")
	await _press("attack")
	await _until_free()
	_check(goblin.health == 7, "from 60 on it does 13")
	var soldier := _dummy("soldier", Vector2(0, 60))
	_main.chain.bind(soldier, _main.room.pillars[2])
	var free := _dummy("goblin", Vector2(0, -60))
	await create_timer(2.0).timeout
	_check(absi(soldier.health - 30) <= 1 and soldier.armor == 100, "a bound enemy burns 5 a second past its armor, has %d" % soldier.health)
	_check(free.health == 30, "an enemy without a chain does not burn")


func _check_rampage() -> void:
	await _fresh()
	var heat := _main.heat
	var player := _main.player
	var soldier := _dummy("soldier", Vector2(30, 0))
	heat.value = 98
	await _press("attack")
	await _until_free()
	_check(heat.is_rampaging() and heat.value == 100, "100 heat starts a rampage")
	_check(soldier.armor == 87, "the hit that starts it still does 13")
	await _press("attack")
	await _until_free()
	_check(soldier.armor == 67, "a rampage doubles damage instead of adding to the scorch")
	await _press("purge")
	_check(player.state == Player.State.FREE, "there is no purge in a rampage")
	heat.rampage_left = 5.0
	await create_timer(4.8).timeout
	_check(heat.is_rampaging() and player.max_health == 100, "a rampage lasts 5 seconds")
	await create_timer(0.4).timeout
	_check(not heat.is_rampaging() and heat.value == 0, "after it the heat is gone")
	_check(player.max_health == 80 and player.health == 80, "a scar takes 20 of the maximum health")
	for expected: int in [60, 40, 40]:
		heat.add(100)
		heat.rampage_left = 0.01
		await _ticks(3)
		_check(player.max_health == expected, "scars stop at three, expected %d, got %d" % [expected, player.max_health])


func _check_purge() -> void:
	for sample: Array in [[20, 2], [59, 6], [60, 18], [99, 30]]:
		await _fresh()
		_main.player.health = 50
		_main.heat.value = sample[0]
		await _press("purge")
		_check(_main.player.state == Player.State.PURGE, "a purge starts at %d" % sample[0])
		await _until_free()
		_check(_main.player.health == 50 + int(sample[1]) and _main.heat.value == 0, "purging %d heals %d" % sample)
	await _fresh()
	_main.heat.value = 19
	await _press("purge")
	_check(_main.player.state == Player.State.FREE, "19 heat is too little to purge")

	_main.heat.value = 30
	var goblin := _main.spawn_enemy("goblin", OPEN + Vector2(0, -30))
	goblin._enter(Enemy.State.TELEGRAPH, 5.0)
	var far := _dummy("goblin", Vector2(0, 60))
	await _press("purge")
	await _press("dodge")
	_check(_main.player.state == Player.State.PURGE, "a dodge does not cancel a purge")
	await create_timer(0.55).timeout
	_check(goblin.health == 20 and goblin.state == Enemy.State.STAGGER, "a purge hits for 10 and breaks a telegraph")
	_check(absf(goblin.position.y - (OPEN.y - 70.0)) < 4.0, "a purge pushes 40 away, moved to %.1f" % (goblin.position.y - OPEN.y))
	_check(far.health == 30, "a purge reaches 48")


## The real keys, through the input map: Z attacks, X dodges, C throws, Space purges.
func _check_keys() -> void:
	await _fresh()
	_main.heat.value = 50
	_dummy("soldier", Vector2(60, 0))
	for pair: Array in [[KEY_Z, Player.State.WINDUP], [KEY_X, Player.State.DODGE], [KEY_C, Player.State.THROW], [KEY_SPACE, Player.State.PURGE]]:
		await _until_free()
		await _ticks(2)
		for pressed: bool in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = pair[0]
			event.pressed = pressed
			root.push_input(event)
		await _ticks(2)
		_check(_main.player.state == pair[1], "%s starts its action" % OS.get_keycode_string(pair[0]))


func _check_waves_and_restart() -> void:
	_main.free()
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate() as CombatRoom
	root.add_child(_main)
	current_scene = _main
	await _ticks(2)
	_check(_types() == ["goblin", "goblin", "goblin", "goblin"], "the first wave is four goblins")
	for enemy in _main.living_enemies():
		_check(enemy.position.distance_to(_main.player.position) >= 75.0, "enemies appear away from the player")
		enemy.take_hit(30, 1.0, OPEN, false)
	await create_timer(1.2).timeout
	_check(_main.living_enemies().is_empty(), "the next wave waits")
	await create_timer(0.6).timeout
	_check(_types() == ["goblin", "goblin", "goblin", "soldier"], "the second wave has three goblins and a soldier")
	for enemy in _main.living_enemies():
		enemy.take_shared(100)
	await create_timer(1.8).timeout
	_check(_types() == ["goblin", "goblin", "soldier", "soldier"], "the third wave has two goblins and two soldiers")
	_check(not _main.has_ended(), "the fight goes on until the last wave falls")
	for enemy in _main.living_enemies():
		enemy.take_shared(100)
	await _ticks(3)
	_check(_main.result == CombatRoom.Result.CLEAR, "beating the last wave clears the room")
	_main.restart()
	await _ticks(5)
	_main = current_scene as CombatRoom
	_check(_main.wave == 1 and not _main.has_ended() and _main.player.health == 100, "a restart begins again")
	_main.player.take_hit(100)
	await _ticks(3)
	_check(_main.result == CombatRoom.Result.DOWN, "losing all health ends the fight")


func _types() -> Array:
	var types := _main.living_enemies().map(func(enemy: Enemy) -> String: return enemy.type)
	types.sort()
	return types


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
