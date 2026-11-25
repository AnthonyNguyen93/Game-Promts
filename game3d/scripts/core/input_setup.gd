class_name InputSetup
extends RefCounted

## Registers VỰC XANH PC controls (Section 06) cleanly and idempotently.

static func ensure_actions() -> void:
	_bind_key("move_forward", [KEY_W, KEY_UP])
	_bind_key("move_back", [KEY_S, KEY_DOWN])
	_bind_key("move_left", [KEY_A, KEY_LEFT])
	_bind_key("move_right", [KEY_D, KEY_RIGHT])
	_bind_key("jump_or_swim_up", [KEY_SPACE])
	_bind_key("swim_down", [KEY_CTRL])
	_bind_key("sprint_or_fast_swim", [KEY_SHIFT])
	_bind_key("interact", [KEY_E])
	_bind_key("pause", [KEY_ESCAPE])
	_bind_mouse("primary_use", MOUSE_BUTTON_LEFT)
	_bind_mouse("secondary_use", MOUSE_BUTTON_RIGHT)


static func _bind_key(action_name: String, keycodes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for code in keycodes:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		if not _has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)


static func _bind_mouse(action_name: String, button_index: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button_index
	if not _has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)


static func _has_event(action_name: String, target: InputEvent) -> bool:
	for existing in InputMap.action_get_events(action_name):
		if existing.is_match(target):
			return true
	return false
