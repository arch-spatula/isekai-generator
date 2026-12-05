class_name InputSetup
extends RefCounted
## Registers the input actions at startup, so project.godot carries no serialized events.
## Moving, attacking, dodging, pausing and restarting are the same in every game; skills are passed in.
## The keyboard layout: arrow keys under the right hand. Under the left, the lower row is pressed most: the attack on X
## and the dodge on C under the strong fingers, the hero's own core move on Z under the little finger. The row above,
## A S D F, holds the skills.

const KEYS := {
	"move_up": [KEY_UP],
	"move_down": [KEY_DOWN],
	"move_left": [KEY_LEFT],
	"move_right": [KEY_RIGHT],
	"attack": [KEY_X],
	"dodge": [KEY_C],
	"pause": [KEY_ESCAPE],
	"restart": [KEY_R],
}

const PAD_BUTTONS := {
	"move_up": JOY_BUTTON_DPAD_UP,
	"move_down": JOY_BUTTON_DPAD_DOWN,
	"move_left": JOY_BUTTON_DPAD_LEFT,
	"move_right": JOY_BUTTON_DPAD_RIGHT,
	"attack": JOY_BUTTON_X,
	"dodge": JOY_BUTTON_A,
	"pause": JOY_BUTTON_START,
	"restart": JOY_BUTTON_BACK,
}

const PAD_AXES := {
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
}


static func register(skill_keys: Dictionary, skill_buttons: Dictionary) -> void:
	var keys := KEYS.merged(skill_keys)
	var buttons := PAD_BUTTONS.merged(skill_buttons)
	for action: String in keys:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action)
		for keycode: int in keys[action]:
			var key := InputEventKey.new()
			key.physical_keycode = keycode as Key
			InputMap.action_add_event(action, key)
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action] as JoyButton
		InputMap.action_add_event(action, button)
		if PAD_AXES.has(action):
			var motion := InputEventJoypadMotion.new()
			motion.axis = PAD_AXES[action][0] as JoyAxis
			motion.axis_value = PAD_AXES[action][1]
			InputMap.action_add_event(action, motion)
