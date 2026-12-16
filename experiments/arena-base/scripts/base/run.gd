class_name Run
extends RefCounted
## What carries from one room of a run to the next. Each room is the scene loaded anew, so this lives in static
## variables. `reset` starts a new run; the room fills in what is left unset from data/balance.json.
## A game keeps its own things to carry (a weapon, companions, ...) in `carried`, by its own keys.

## The room the player is in, from 1.
static var room: int = 1
## The kind of room: "fight", "elite", "shop" or "boss" in the base; a game may add kinds.
static var kind: String = "fight"
## Health carried in; below 0 means full.
static var health: int = -1
static var gold: int = 0
## Below 0 means the starting number.
static var potions: int = -1
## The side of the room the player left by ("left", "right", "top" or "bottom"); the next room lets them in on the
## opposite side. Empty in the first room, which starts at its `P`.
static var entry: String = ""
## The whole run so far, in seconds.
static var time: float = 0.0
## The game's own things, emptied by `reset`.
static var carried: Dictionary = {}
static var rng := RandomNumberGenerator.new()


static func reset(seed: int = -1) -> void:
	room = 1
	kind = "fight"
	health = -1
	gold = 0
	potions = -1
	time = 0.0
	entry = ""
	carried = {}
	if seed < 0:
		rng.randomize()
	else:
		rng.seed = seed


## The kinds the two exits offer for the room after `from`: a boss alone, or two different picks from `run.choices`.
static func choices_after(from: int, balance: Dictionary) -> Array[String]:
	var next := from + 1
	var bosses: Dictionary = balance.run.bosses
	if bosses.has(str(next)):
		return ["boss"]
	var pool: Array = balance.run.choices.duplicate()
	var picked: Array[String] = []
	for i in 2:
		var kind_at := pool[rng.randi_range(0, pool.size() - 1)] as String
		picked.append(kind_at)
		pool.erase(kind_at)
	return picked
