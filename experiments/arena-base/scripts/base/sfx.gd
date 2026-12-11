class_name Sfx
extends Node
## Plays the sounds in assets/sfx (made by tools/sfx/render.mjs) on a few shared players.
## The same sound again within `REPEAT_GAP` is skipped, so a swing through five enemies is one hit, not five.
## Each play shifts the pitch a little so repeats do not sound the same.

const DIRECTORY := "res://assets/sfx/"
const PLAYERS := 8
const REPEAT_GAP := 0.05
const PITCH_JITTER := 0.06

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
## When each sound last played, in seconds since the start.
var _last: Dictionary = {}


func _ready() -> void:
	for file in ResourceLoader.list_directory(DIRECTORY):
		if file.ends_with(".wav"):
			_streams[file.get_basename()] = load(DIRECTORY + file)
	for i in PLAYERS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound: String) -> void:
	assert(_streams.has(sound), "no sound named " + sound)
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound, -INF)) < REPEAT_GAP:
		return
	_last[sound] = now
	var player := _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = _streams[sound]
	player.pitch_scale = 1.0 + randf_range(-PITCH_JITTER, PITCH_JITTER)
	player.play()


func has_played(sound: String) -> bool:
	return _last.has(sound)


func forget() -> void:
	_last.clear()
