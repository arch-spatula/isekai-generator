class_name CombatRoom
extends Node2D
## Builds the room from data/balance.json, sends the waves, and decides when the fight has ended.

enum Result { FIGHTING, CLEAR, DOWN }

const HIT_EFFECT := "impacts/hit-spark"
## The hit-spark sheet's pivot is on the ground, this far below the burst.
const HIT_EFFECT_LIFT := 20.0
const HIT_STOP := 0.07
const SHAKE_TIME := 0.1
const SHAKE_PIXELS := 1
const SPAWN_GAP := 24.0

var balance: Dictionary
var room: Room
var player: Player
var chain: Chain
var heat: Heat
var shield: EarthShield
var effects: Node2D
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
	InputSetup.register()
	balance = Balance.load_balance()
	RenderingServer.set_default_clear_color(Color(balance.palette.wall))
	room = Room.new()
	room.build(balance.palette)
	add_child(room)
	shield = EarthShield.new()
	shield.setup(self, balance)
	add_child(shield)
	_enemies = Node2D.new()
	add_child(_enemies)
	player = Player.new()
	player.setup(self, balance)
	player.position = room.player_start()
	add_child(player)
	chain = Chain.new()
	chain.setup(self, balance)
	add_child(chain)
	heat = Heat.new()
	heat.setup(self, balance)
	add_child(heat)
	effects = Node2D.new()
	add_child(effects)
	var ui := CanvasLayer.new()
	add_child(ui)
	var hud := Hud.new()
	hud.setup(self, balance.palette)
	ui.add_child(hud)
	var pause := PauseMenu.new()
	pause.setup(self, Color(balance.palette.ui))
	ui.add_child(pause)
	_start_next_wave()


func living_enemies() -> Array[Enemy]:
	var living: Array[Enemy] = []
	for enemy: Enemy in _enemies.get_children():
		if enemy.is_alive():
			living.append(enemy)
	return living


func spawn_enemy(type: String, at: Vector2) -> Enemy:
	var enemy := Enemy.new()
	enemy.setup(self, type, balance)
	enemy.position = at
	_enemies.add_child(enemy)
	return enemy


## `calm` while the heat is low, then the scorch color, then blinking white in a rampage.
func heat_color(calm: Color) -> Color:
	if heat.is_rampaging():
		return Color(balance.palette.rampage if fmod(heat.rampage_left, 0.2) > 0.1 else balance.palette.scorch)
	return Color(balance.palette.scorch) if heat.is_scorching() else calm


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
	get_viewport().canvas_transform.origin = offset


func _hit_stop() -> void:
	Engine.time_scale = 0.0
	await get_tree().create_timer(HIT_STOP, true, false, true).timeout
	Engine.time_scale = 1.0
