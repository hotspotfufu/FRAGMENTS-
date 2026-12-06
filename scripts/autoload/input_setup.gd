extends Node
## Registers every input action at startup, for keyboard + mouse and gamepad.
## Doing it in code keeps project.godot readable and makes rebinding easy later.

const STICK_DEADZONE := 0.2


func _ready() -> void:
	# Movement (left stick / WASD / arrows)
	_keys("move_forward", [KEY_W, KEY_UP])
	_keys("move_back", [KEY_S, KEY_DOWN])
	_keys("move_left", [KEY_A, KEY_LEFT])
	_keys("move_right", [KEY_D, KEY_RIGHT])
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)

	# Camera (right stick; the mouse is read directly by the camera rig)
	_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)

	# Actions
	_keys("sprint", [KEY_SHIFT])
	_buttons("sprint", [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_SHOULDER])
	_keys("interact", [KEY_E])
	_buttons("interact", [JOY_BUTTON_A])
	_keys("scan", [KEY_F])
	_buttons("scan", [JOY_BUTTON_Y])
	_mouse("scan", MOUSE_BUTTON_RIGHT)
	_keys("inventory", [KEY_TAB, KEY_I])
	_buttons("inventory", [JOY_BUTTON_BACK])
	_keys("pause", [KEY_ESCAPE, KEY_P])
	_buttons("pause", [JOY_BUTTON_START])

	# Development only: preview the suit -> core transformation.
	_keys("debug_transform", [KEY_T])
	_keys("debug_toggle_help", [KEY_H])


func _ensure(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, STICK_DEADZONE)


func _keys(action: StringName, keys: Array) -> void:
	_ensure(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)


func _buttons(action: StringName, buttons: Array) -> void:
	_ensure(action)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(action, e)


func _axis(action: StringName, axis: JoyAxis, direction: float) -> void:
	_ensure(action)
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = direction
	InputMap.action_add_event(action, e)


func _mouse(action: StringName, button: MouseButton) -> void:
	_ensure(action)
	var e := InputEventMouseButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)
