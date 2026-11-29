class_name Helpers

#############################
# Input
#############################

static func key(action: StringName) -> String:
	# Find the first key bound to an action and return its name
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var keycode: Key = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
			return OS.get_keycode_string(keycode)
	push_warning("No key bound to %s" % action)
	return "?"
