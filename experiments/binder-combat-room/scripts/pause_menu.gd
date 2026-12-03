class_name PauseMenu
extends Control
## Pause toggle, and restart while paused or after the fight has ended.

const FONT_SIZE := 8

var _main: CombatRoom
var _color: Color


func setup(main: CombatRoom, color: Color) -> void:
	_main = main
	_color = color
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_tree().paused = not get_tree().paused
		visible = get_tree().paused
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart") and (get_tree().paused or _main.has_ended()):
		get_viewport().set_input_as_handled()
		_main.restart()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.6))
	draw_string(get_theme_default_font(), Vector2(0, size.y / 2.0), "PAUSED   R: restart", HORIZONTAL_ALIGNMENT_CENTER, size.x, FONT_SIZE, _color)
