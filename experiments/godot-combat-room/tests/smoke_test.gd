extends SceneTree
## Headless smoke test: builds the room from data/slots.json and checks it against the data.
## Run after `godot --headless --path . --import`:
##   godot --headless --path . -s res://tests/smoke_test.gd
## Exits 0 when every check passes and 1 otherwise.

var _failures: PackedStringArray = []


func _initialize() -> void:
	var slots := Slots.load_slots()
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate() as CombatRoom
	root.add_child(main)
	await process_frame
	_check(main.enemies.size() == slots.enemies.size(), "enemy count matches slots")
	for i in main.enemies.size():
		_check(main.enemies[i].type == slots.enemies[i].type, "enemy %d type matches slots" % i)
	_check(main.player.forms.size() == slots.forms.size(), "form count matches slots")
	_check(main.player.can_switch() == (slots.forms.size() == 2), "switching is available only with two forms")
	for form: Dictionary in slots.forms:
		if form.shape == "projectile":
			_check(EffectPlayer.has_effect(form.effect), "effect %s exists" % form.effect)
	_check(EffectPlayer.has_effect(CombatRoom.HIT_EFFECT), "hit effect exists")
	_check_thrust_matches_drawing()
	await _check_attack_lands(main)
	await _check_block(main)
	if main.player.can_switch():
		await _check_switching(main)
	for message in _failures:
		printerr("FAIL: " + message)
	print("smoke: %d failure(s)" % _failures.size())
	quit(1 if _failures.size() > 0 else 0)


func _check_attack_lands(main: CombatRoom) -> void:
	for enemy in main.enemies:
		enemy.set_physics_process(false)
	var target: Enemy = null
	for enemy in main.enemies:
		if enemy.type != "shielder":
			target = enemy
			break
	var player := main.player
	var form := player.current_form()
	player.facing = Vector2.RIGHT
	target.global_position = player.global_position + Vector2.RIGHT * float(form.range) * 0.5
	var before := target.health
	player.start_attack()
	await create_timer(float(form.windup) + 0.1).timeout
	_check(target.health < before, "first form attack damages an enemy in reach")
	target.set_physics_process(true)
	var hit_at := target.global_position
	target._enter(Enemy.State.RECOVER, 1.0)
	await create_timer(0.15).timeout
	_check(target.global_position.x > hit_at.x, "a hit pushes the enemy away")
	_check(target.visible == target.is_alive(), "only a living enemy stays visible after the flash")
	_check(Engine.time_scale == 1.0, "the hit stop ends")
	target.set_physics_process(false)


## A hit on the shield does no damage but nudges the shielder, less than a landed hit does.
func _check_block(main: CombatRoom) -> void:
	for enemy in main.enemies:
		if enemy.type != "shielder":
			continue
		var start := enemy.global_position
		main.player.global_position = start + Vector2.LEFT * 20.0
		enemy.facing = Vector2.LEFT
		enemy._enter(Enemy.State.TELEGRAPH, 1.0)
		var before := enemy.health
		enemy.set_physics_process(true)
		_check(not enemy.take_hit(1, start + Vector2.LEFT * 20.0), "a shielder blocks a hit from the front")
		await create_timer(0.2).timeout
		var blocked := enemy.global_position.x - start.x
		_check(enemy.health == before, "a blocked hit does no damage")
		start = enemy.global_position
		_check(enemy.take_hit(1, start + Vector2.RIGHT * 20.0), "a shielder is hit from behind")
		await create_timer(0.2).timeout
		var landed := start.x - enemy.global_position.x
		enemy.set_physics_process(false)
		_check(blocked > 0.0 and blocked < landed, "a blocked hit pushes less than a landed one")
		enemy._enter(Enemy.State.RECOVER, 1.0)
		_check(enemy.take_hit(1, enemy.global_position + Vector2.LEFT * 20.0), "a shielder is open from the front after its bash")


## A thrust draws a `range` by `width` strip. An enemy square that overlaps it is hit; one just outside is not.
func _check_thrust_matches_drawing() -> void:
	var form := {"shape": "thrust", "range": 40.0, "width": 10.0}
	for facing: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var side := facing.orthogonal()
		_check(MeleeSwing.reaches(form, facing, facing * 45.0), "thrust %s hits at its tip" % facing)
		_check(not MeleeSwing.reaches(form, facing, facing * 47.0), "thrust %s misses past its tip" % facing)
		for sign: float in [-1.0, 1.0]:
			_check(MeleeSwing.reaches(form, facing, facing * 20.0 + side * sign * 10.0), "thrust %s hits at its edge" % facing)
			_check(not MeleeSwing.reaches(form, facing, facing * 20.0 + side * sign * 12.0), "thrust %s misses beside it" % facing)


func _check_switching(main: CombatRoom) -> void:
	var player := main.player
	await create_timer(1.0).timeout
	_check(player.state == Player.State.FREE, "player is free after the attack")
	player.start_switch(Vector2.ZERO)
	_check(player.form_index == 1, "a switch changes the form")
	await create_timer(float(main.slots.formSwitch.duration) + 0.05).timeout
	player.start_switch(Vector2.ZERO)
	_check(player.state == Player.State.FOCUS_BREAK, "an early second switch breaks focus")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
