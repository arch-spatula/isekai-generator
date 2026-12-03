class_name CombatRoom
extends Node2D
## Builds the combat room from data/slots.json. Scenes and scripts stay fixed; only the data changes.

const HIT_EFFECT := "impacts/hit-spark"
## The hit-spark sheet's pivot is on the ground, this far below the burst.
const HIT_EFFECT_LIFT := 20.0
const HIT_STOP := 0.07
const SHAKE_TIME := 0.1
const SHAKE_PIXELS := 1

var slots: Dictionary
var room: Room
var player: Player
var enemies: Array[Enemy] = []
var effects: Node2D

var _shake: float = 0.0


func _ready() -> void:
	InputSetup.register()
	slots = Slots.load_slots()
	RenderingServer.set_default_clear_color(Color(slots.palette.wall))
	room = Room.new()
	room.build(slots.palette)
	add_child(room)
	player = Player.new()
	player.setup(self, slots)
	player.position = room.spawn_point("P")
	add_child(player)
	for i in slots.enemies.size():
		var enemy := Enemy.new()
		enemy.setup(self, slots.enemies[i], slots.palette)
		enemy.position = room.spawn_point(str(i + 1))
		add_child(enemy)
		enemies.append(enemy)
	effects = Node2D.new()
	add_child(effects)
	var ui := CanvasLayer.new()
	add_child(ui)
	var hud := Hud.new()
	hud.setup(self, slots)
	ui.add_child(hud)
	var pause := PauseMenu.new()
	pause.setup(Color(slots.palette.ui))
	ui.add_child(pause)


func alive_enemy_count() -> int:
	return enemies.filter(func(enemy: Enemy) -> bool: return enemy.is_alive()).size()


func spawn_projectile(from_player: bool, at: Vector2, velocity: Vector2, damage: int, radius: float, effect: String) -> void:
	var shot := Projectile.new()
	shot.setup(self, from_player, velocity, damage, radius)
	shot.position = at
	effects.add_child(shot)
	EffectPlayer.spawn(shot, effect, Vector2.ZERO, velocity.normalized())


## Feedback for a landed hit, all starting at the moment of damage: spark, freeze and screen shake.
func show_hit(at: Vector2, direction: Vector2) -> void:
	EffectPlayer.spawn(effects, HIT_EFFECT, at, direction, HIT_EFFECT_LIFT)
	_shake = SHAKE_TIME
	_hit_stop()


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
