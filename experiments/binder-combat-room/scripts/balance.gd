class_name Balance
extends RefCounted
## Reads data/balance.json, the only place for the numbers in docs/spec/binder-combat-room.md.

const PATH := "res://data/balance.json"


static func load_balance() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert(parsed is Dictionary, "data/balance.json must hold a JSON object")
	return parsed
