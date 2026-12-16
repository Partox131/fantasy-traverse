class_name Controls
## Every input action, its default keyboard key and controller button, and the
## player's own rebinds (saved to CONFIG_PATH). Call setup() once at start-up.
##
## On a controller the party is commanded with a chord: hold LB (Blade) or
## RB (Sage), then press X / Y / B for that member's ability 1 / 2 / 3.
##
## Each row belongs to a mode: the battle prototype, the action test room, or
## both. The pause menu's controls page lists only its own mode's rows, so one
## key can serve different actions in different modes.

const KB := "kb"
const PAD := "pad"
const MODE_BATTLE := "battle"
const MODE_ACTION := "action"
const MODE_BOTH := "both"

## Rows of the controls screen, in order. A device whose default is null has no
## binding for that row (keyboard keys pick member and ability in one press;
## the controller uses the hold + face button chord instead).
const ACTIONS: Array[Dictionary] = [
	{"id": &"blade_1", "label": "Blade: Strike", "kb": KEY_Q, "pad": null, "mode": MODE_BATTLE},
	{"id": &"blade_2", "label": "Blade: Cleave", "kb": KEY_W, "pad": null, "mode": MODE_BATTLE},
	{"id": &"blade_3", "label": "Blade: Execute", "kb": KEY_E, "pad": null, "mode": MODE_BATTLE},
	{"id": &"sage_1", "label": "Sage: Bolt", "kb": KEY_A, "pad": null, "mode": MODE_BATTLE},
	{"id": &"sage_2", "label": "Sage: Mend", "kb": KEY_S, "pad": null, "mode": MODE_BATTLE},
	{"id": &"sage_3", "label": "Sage: Storm", "kb": KEY_D, "pad": null, "mode": MODE_BATTLE},
	{"id": &"blade_hold", "label": "Hold for Blade", "kb": null, "pad": "b:%d" % JOY_BUTTON_LEFT_SHOULDER, "mode": MODE_BATTLE},
	{"id": &"sage_hold", "label": "Hold for Sage", "kb": null, "pad": "b:%d" % JOY_BUTTON_RIGHT_SHOULDER, "mode": MODE_BATTLE},
	{"id": &"pad_1", "label": "Ability 1", "kb": null, "pad": "b:%d" % JOY_BUTTON_X, "mode": MODE_BATTLE},
	{"id": &"pad_2", "label": "Ability 2", "kb": null, "pad": "b:%d" % JOY_BUTTON_Y, "mode": MODE_BATTLE},
	{"id": &"pad_3", "label": "Ability 3", "kb": null, "pad": "b:%d" % JOY_BUTTON_B, "mode": MODE_BATTLE},
	{"id": &"dodge", "label": "Dodge", "kb": KEY_SPACE, "pad": "a:%d:+" % JOY_AXIS_TRIGGER_LEFT, "mode": MODE_BATTLE},
	{"id": &"parry", "label": "Parry", "kb": KEY_J, "pad": "a:%d:+" % JOY_AXIS_TRIGGER_RIGHT, "mode": MODE_BATTLE},
	{"id": &"act_left", "label": "Move left", "kb": KEY_LEFT, "pad": "a:%d:-" % JOY_AXIS_LEFT_X, "mode": MODE_ACTION},
	{"id": &"act_right", "label": "Move right", "kb": KEY_RIGHT, "pad": "a:%d:+" % JOY_AXIS_LEFT_X, "mode": MODE_ACTION},
	{"id": &"act_up", "label": "Look / aim up", "kb": KEY_UP, "pad": "a:%d:-" % JOY_AXIS_LEFT_Y, "mode": MODE_ACTION},
	{"id": &"act_down", "label": "Aim down", "kb": KEY_DOWN, "pad": "a:%d:+" % JOY_AXIS_LEFT_Y, "mode": MODE_ACTION},
	{"id": &"act_jump", "label": "Jump", "kb": KEY_SPACE, "pad": "b:%d" % JOY_BUTTON_A, "mode": MODE_ACTION},
	{"id": &"act_attack", "label": "Attack", "kb": KEY_J, "pad": "b:%d" % JOY_BUTTON_X, "mode": MODE_ACTION},
	{"id": &"act_dash", "label": "Dash", "kb": KEY_K, "pad": "a:%d:+" % JOY_AXIS_TRIGGER_RIGHT, "mode": MODE_ACTION},
	{"id": &"act_spell", "label": "Spell", "kb": KEY_L, "pad": "b:%d" % JOY_BUTTON_B, "mode": MODE_ACTION},
	{"id": &"act_debug", "label": "Debug panel", "kb": KEY_TAB, "pad": "b:%d" % JOY_BUTTON_BACK, "mode": MODE_ACTION},
	{"id": &"pause", "label": "Pause", "kb": KEY_ESCAPE, "pad": "b:%d" % JOY_BUTTON_START, "mode": MODE_BOTH},
	{"id": &"restart", "label": "Restart after a fight", "kb": KEY_R, "pad": "b:%d" % JOY_BUTTON_BACK, "mode": MODE_BATTLE},
]

const PAD_BUTTON_NAMES: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad Up", JOY_BUTTON_DPAD_DOWN: "D-pad Down",
	JOY_BUTTON_DPAD_LEFT: "D-pad Left", JOY_BUTTON_DPAD_RIGHT: "D-pad Right",
}
const PAD_AXIS_NAMES: Dictionary = {
	JOY_AXIS_LEFT_X: "Left stick X", JOY_AXIS_LEFT_Y: "Left stick Y",
	JOY_AXIS_RIGHT_X: "Right stick X", JOY_AXIS_RIGHT_Y: "Right stick Y",
	JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT",
}
const DEADZONE := 0.5

static var config_path: String = "user://controls.cfg"

## Current binding per action and device, as stored strings (see _encode).
static var _bindings: Dictionary = {}


## Builds every action from the defaults, then applies saved rebinds.
static func setup() -> void:
	_bindings.clear()
	for a: Dictionary in ACTIONS:
		_bindings[a.id] = {KB: _encode_default(a.kb, true), PAD: _encode_default(a.pad, false)}
	var cfg := ConfigFile.new()
	if cfg.load(config_path) == OK:
		for a: Dictionary in ACTIONS:
			for device: String in [KB, PAD]:
				if _bindings[a.id][device] != "" and cfg.has_section_key(device, String(a.id)):
					_bindings[a.id][device] = cfg.get_value(device, String(a.id))
	_apply_all()


## The rows that belong to a mode (MODE_BATTLE or MODE_ACTION), in order.
static func actions_for(mode: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for a: Dictionary in ACTIONS:
		if a.mode == mode or a.mode == MODE_BOTH:
			rows.append(a)
	return rows


## Restores the defaults and forgets the saved rebinds.
static func reset_to_defaults() -> void:
	if FileAccess.file_exists(config_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(config_path))
	setup()


## True if this device has a binding slot for the action.
static func is_bindable(action: StringName, device: String) -> bool:
	return _bindings.has(action) and _bindings[action][device] != ""


## Binds the event to the action for the event's device and saves. Returns false
## if the event can't be a binding (wrong device, a stick barely moved, a mouse).
static func rebind(action: StringName, event: InputEvent) -> bool:
	var device := device_of(event)
	if device == "" or not is_bindable(action, device):
		return false
	var code := _encode_event(event)
	if code == "":
		return false
	_bindings[action][device] = code
	_apply(action)
	_save()
	return true


## KB, PAD or "" for the device an event came from.
static func device_of(event: InputEvent) -> String:
	if event is InputEventKey:
		return KB
	if event is InputEventJoypadButton:
		return PAD
	if event is InputEventJoypadMotion and absf(event.axis_value) >= DEADZONE:
		return PAD
	return ""


## Short text for an action's binding on a device, e.g. "Q", "LB", "RT".
static func label(action: StringName, device: String) -> String:
	if not _bindings.has(action):
		return "?"
	var code: String = _bindings[action][device]
	if code == "":
		return "-"
	if device == KB:
		# Show the key as printed on the player's layout (e.g. AZERTY); the
		# headless test runner has no layout, so it shows the US name.
		var k := code.to_int() as Key
		if DisplayServer.get_name() != "headless":
			k = DisplayServer.keyboard_get_keycode_from_physical(k)
		return OS.get_keycode_string(k)
	var parts := code.split(":")
	if parts[0] == "b":
		return PAD_BUTTON_NAMES.get(parts[1].to_int(), "Button %s" % parts[1])
	var name: String = PAD_AXIS_NAMES.get(parts[1].to_int(), "Axis %s" % parts[1])
	return name if parts[1].to_int() in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] else "%s %s" % [name, parts[2]]


## What to press for a member's ability on this device: "Q" or "LB + X".
static func ability_label(member_index: int, ability_index: int, device: String) -> String:
	if device == KB:
		return label([&"blade_1", &"blade_2", &"blade_3", &"sage_1", &"sage_2", &"sage_3"][member_index * 3 + ability_index], KB)
	var hold: StringName = [&"blade_hold", &"sage_hold"][member_index]
	return "%s + %s" % [label(hold, PAD), label([&"pad_1", &"pad_2", &"pad_3"][ability_index], PAD)]


# --- storage ----------------------------------------------------------------

static func _encode_default(value: Variant, is_kb: bool) -> String:
	if value == null:
		return ""
	return str(value) if is_kb else String(value)


static func _encode_event(event: InputEvent) -> String:
	if event is InputEventKey:
		var k: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return "" if k == KEY_NONE else str(k)
	if event is InputEventJoypadButton:
		return "b:%d" % event.button_index
	if event is InputEventJoypadMotion and absf(event.axis_value) >= DEADZONE:
		return "a:%d:%s" % [event.axis, "+" if event.axis_value > 0.0 else "-"]
	return ""


static func _decode(code: String, device: String) -> InputEvent:
	if code == "":
		return null
	if device == KB:
		var k := InputEventKey.new()
		k.physical_keycode = code.to_int() as Key
		return k
	var parts := code.split(":")
	if parts[0] == "b":
		var b := InputEventJoypadButton.new()
		b.button_index = parts[1].to_int() as JoyButton
		b.device = -1
		return b
	var m := InputEventJoypadMotion.new()
	m.axis = parts[1].to_int() as JoyAxis
	m.axis_value = 1.0 if parts[2] == "+" else -1.0
	m.device = -1
	return m


static func _apply_all() -> void:
	for a: Dictionary in ACTIONS:
		_apply(a.id)


static func _apply(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)
	InputMap.action_erase_events(action)
	InputMap.action_set_deadzone(action, DEADZONE)
	for device: String in [KB, PAD]:
		var ev := _decode(_bindings[action][device], device)
		if ev:
			InputMap.action_add_event(action, ev)


static func _save() -> void:
	var cfg := ConfigFile.new()
	for a: Dictionary in ACTIONS:
		for device: String in [KB, PAD]:
			if _bindings[a.id][device] != "":
				cfg.set_value(device, String(a.id), _bindings[a.id][device])
	cfg.save(config_path)
