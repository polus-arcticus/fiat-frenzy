## CONTROLLER. Registers the input actions in code, so the project file stays small.
class_name Controls
extends RefCounted


static func register() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("jump", KEY_SPACE)
	_key("sprint", KEY_SHIFT)
	_key("inventory", KEY_TAB)
	_key("chat", KEY_Q)
	_key("interact", KEY_E)
	_key("mount", KEY_F)
	_key("map", KEY_M)
	_key("view", KEY_V)
	_key("board", KEY_B)
	_key("phone", KEY_C)
	_key("flashlight", KEY_L)
	_key("gun_tree", KEY_U)
	_key("quest_log", KEY_J)
	_keys("skip", [KEY_ENTER, KEY_SPACE])
	_key("speed", KEY_T)
	_logical_key("release", KEY_ESCAPE)  # by what the key says, not where it sits: so a layout that moves Esc (caps:swapescape) still works
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", e)
	if not InputMap.has_action("invest"):
		InputMap.add_action("invest")
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("invest", e)


static func _key(action: String, keycode: Key) -> void:
	_keys(action, [keycode])


static func _keys(action: String, keycodes: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for keycode in keycodes:
		var e := InputEventKey.new()
		e.physical_keycode = keycode
		InputMap.action_add_event(action, e)


## A key matched by the symbol the system layout gives it (`keycode`), where `_key` matches the physical place on the keyboard
## (`physical_keycode`: right for WASD, which should stay under the left hand on any layout). Remapped keys like swapped Esc and
## Caps Lock report their new symbol here, and nothing in the physical position.
static func _logical_key(action: String, keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var e := InputEventKey.new()
	e.keycode = keycode
	InputMap.action_add_event(action, e)
