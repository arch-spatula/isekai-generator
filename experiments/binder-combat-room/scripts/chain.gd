class_name Chain
extends Node2D
## The player's chain: one button hooks a target, binds it to a second one, or pulls.
## Which of them happens depends only on whether something is hooked and whether there is
## another target where the player faces; `next_act()` is also what the HUD announces.
## At most one bond exists. Targets are enemies and pillars.

enum Act { MISS, HOOK, BIND, PULL, LEAP }

const PULSE_TIME := 0.15
const PILLAR_HIT_SLACK := 12.0
const LINK_STEP := 4.0
## A chain blinks for this long before it lets go.
const WARN_TIME := 1.5

## What the button would catch now, or null.
var aim: Node2D = null
## What the player is holding by the chain, or null.
var held: Node2D = null
## The bond. `bond_a` is always an enemy; `bond_b` is an enemy or a pillar. Both null without one.
var bond_a: Enemy = null
var bond_b: Node2D = null

var _main: CombatRoom
var _data: Dictionary
var _bond_data: Dictionary
var _palette: Dictionary
var _hold_left: float = 0.0
var _bond_left: float = 0.0
var _thrown_at: Node2D = null
var _pulse: float = 0.0


func setup(main: CombatRoom, balance: Dictionary) -> void:
	_main = main
	_data = balance.chain
	_bond_data = balance.bond
	_palette = balance.palette
	z_index = 1


func next_act() -> Act:
	if aim != null:
		return Act.HOOK if held == null else Act.BIND
	if held == null:
		return Act.MISS
	return Act.LEAP if _is_heavy(held) else Act.PULL


func press() -> void:
	_prune()
	aim = _find_aim()
	var player := _main.player
	match next_act():
		Act.HOOK, Act.BIND:
			_thrown_at = aim
			player.enter_throw(_data.throwTime)
		Act.MISS:
			player.enter_miss(_data.missTime)
		Act.PULL:
			(held as Enemy).pull_to(_pull_point(), _data.pullTime)
			held = null
		Act.LEAP:
			var offset := held.global_position - player.global_position
			var length := maxf(offset.length() - float(_data.leapDistance), 0.0)
			player.leap(offset.normalized() * length, _data.leapTime)
			held = null


func cancel_throw() -> void:
	_thrown_at = null


func finish_throw() -> void:
	_prune()
	var target := _thrown_at
	_thrown_at = null
	if target == null or not _within_hold(target):
		return
	if held == null:
		held = target
		_hold_left = _data.holdTime
	else:
		bind(held, target)
		held = null
	_main.heat.add(int(_main.balance.heat.perChain))


func bind(first: Node2D, second: Node2D) -> void:
	if first is Pillar:
		bind(second, first)
		return
	bond_a = first as Enemy
	bond_b = second
	_bond_left = _bond_data.pillarTime if second is Pillar else _bond_data.enemyTime
	_pulse = PULSE_TIME


## Living enemies that are held or bound.
func chained_enemies() -> Array[Enemy]:
	var chained: Array[Enemy] = []
	for target: Variant in [held, bond_a, bond_b]:
		if _usable(target) and target is Enemy and not target in chained:
			chained.append(target)
	return chained


## How much of the hold's time is left, from 1 to 0.
func hold_fraction() -> float:
	return clampf(_hold_left / float(_data.holdTime), 0.0, 1.0) if held != null else 0.0


func release_bond() -> void:
	bond_a = null
	bond_b = null


func is_rooted(enemy: Enemy) -> bool:
	return bond_a == enemy and bond_b is Pillar


## Passes part of a direct hit on `enemy` to the enemy bound to it.
func share(enemy: Enemy, damage: int) -> void:
	if bond_a == null or bond_b is Pillar or (enemy != bond_a and enemy != bond_b):
		return
	var other: Enemy = bond_b if enemy == bond_a else bond_a
	other.take_shared(roundi(damage * float(_bond_data.share)))
	_pulse = PULSE_TIME


func _physics_process(delta: float) -> void:
	_prune()
	_pulse = maxf(_pulse - delta, 0.0)
	_hold_left -= delta
	if held != null and (_hold_left <= 0.0 or not _within_hold(held)):
		held = null
	_bond_left -= delta
	if bond_a != null and _bond_left <= 0.0:
		release_bond()
	if bond_a != null and bond_b is Enemy:
		_keep_length(delta)
	aim = _find_aim()
	queue_redraw()


## Dead enemies leave the chain before they are freed.
func _prune() -> void:
	if not _usable(held):
		held = null
	if not _usable(_thrown_at):
		_thrown_at = null
	if bond_a != null and not (_usable(bond_a) and _usable(bond_b)):
		release_bond()


func _usable(target: Variant) -> bool:
	if not is_instance_valid(target):
		return false
	return target is Pillar or (target as Enemy).is_alive()


func _is_heavy(target: Node2D) -> bool:
	return target is Pillar or (target as Enemy).heavy or is_rooted(target as Enemy)


func _within_hold(target: Node2D) -> bool:
	return target.global_position.distance_to(_main.player.global_position) <= float(_data.holdRange)


func _pull_point() -> Vector2:
	var player := _main.player
	var point := player.global_position + player.facing * float(_data.pullDistance)
	if _main.room.is_wall(point):
		point = player.global_position + (held.global_position - player.global_position).normalized() * float(_data.pullDistance)
	return point


## Pulls the bound enemies together while they are too far apart. The lighter one moves; the other
## only makes up for what a wall kept the lighter one from doing.
func _keep_length(delta: float) -> void:
	var first := bond_a
	var second := bond_b as Enemy
	var limit := float(_bond_data.dragSpeed) * delta
	if first.heavy == second.heavy:
		var half := minf(_excess() / 2.0, limit)
		var toward := (second.global_position - first.global_position).normalized()
		first.drag(toward * half)
		second.drag(-toward * half)
		return
	var light := second if first.heavy else first
	var weighty := first if first.heavy else second
	var wanted := minf(_excess(), limit)
	var before := _excess()
	light.drag((weighty.global_position - light.global_position).normalized() * wanted)
	var missing := wanted - (before - _excess())
	if missing > 0.01:
		weighty.drag((light.global_position - weighty.global_position).normalized() * missing)


func _excess() -> float:
	return maxf(bond_a.global_position.distance_to(bond_b.global_position) - float(_bond_data.maxLength), 0.0)


func _find_aim() -> Node2D:
	var player := _main.player
	if not player.is_alive():
		return null
	var candidates: Array[Node2D] = []
	candidates.append_array(_main.living_enemies())
	if not held is Pillar:
		candidates.append_array(_main.room.pillars)
	var best: Node2D = null
	var best_distance := float(_data.throwRange)
	for candidate in candidates:
		var offset := candidate.global_position - player.global_position
		if candidate == held or offset.length() > best_distance:
			continue
		if absf(player.facing.angle_to(offset)) > deg_to_rad(float(_data.aimDegrees)) + 0.001:
			continue
		if _is_clear(candidate):
			best = candidate
			best_distance = offset.length()
	return best


func _is_clear(target: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(_main.player.global_position, target.global_position, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return target is Pillar and (hit.position as Vector2).distance_to(target.global_position) <= PILLAR_HIT_SLACK


func _draw() -> void:
	var player := _main.player
	var iron := _main.heat_color(Color(_palette.chain))
	if bond_a != null and _is_lit(_bond_left):
		_draw_links(bond_a.global_position, bond_b.global_position, Color.WHITE if _pulse > 0.0 else _main.heat_color(Color(_palette.bond)))
	if held != null and _is_lit(_hold_left):
		_draw_links(player.global_position, held.global_position, iron)
	if _thrown_at != null:
		_draw_links(player.global_position, _thrown_at.global_position, Color(iron, 0.6))
	elif player.state == Player.State.MISS:
		_draw_links(player.global_position, player.global_position + player.facing * float(_data.throwRange) * 0.6, Color(iron, 0.4))
	if aim != null:
		var mark := Color(_palette.ui) if held == null else Color(_palette.bond)
		if held != null:
			draw_line(held.global_position, aim.global_position, Color(mark, 0.35), 1.0)
		_draw_mark(aim.global_position, mark)


func _is_lit(time_left: float) -> bool:
	return time_left > WARN_TIME or fmod(time_left, 0.3) > 0.1


func _draw_links(from: Vector2, to: Vector2, color: Color) -> void:
	var count := maxi(int(from.distance_to(to) / LINK_STEP), 1)
	for i in count + 1:
		var at := from.lerp(to, float(i) / count).round()
		draw_rect(Rect2(at - Vector2.ONE, Vector2(2.0, 2.0)), color)


func _draw_mark(at: Vector2, color: Color) -> void:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var point := at + corner * 12.0
		draw_line(point, point - Vector2(corner.x * 4.0, 0.0), color, 1.0)
		draw_line(point, point - Vector2(0.0, corner.y * 4.0), color, 1.0)
