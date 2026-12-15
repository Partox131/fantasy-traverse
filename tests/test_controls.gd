extends GutTest

const TEST_PATH := "user://test_controls.cfg"


func before_each() -> void:
	Controls.config_path = TEST_PATH
	Controls.reset_to_defaults()


func after_all() -> void:
	Controls.reset_to_defaults()
	Controls.config_path = "user://controls.cfg"


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true
	return e


func _button(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = true
	return e


func _axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v
	return e


func test_every_action_exists_after_setup() -> void:
	for a: Dictionary in Controls.ACTIONS:
		assert_true(InputMap.has_action(a.id), str(a.id))


func test_defaults_map_keyboard_and_controller() -> void:
	assert_true(InputMap.event_is_action(_key(KEY_Q), &"blade_1"))
	assert_true(InputMap.event_is_action(_key(KEY_SPACE), &"dodge"))
	assert_true(InputMap.event_is_action(_button(JOY_BUTTON_LEFT_SHOULDER), &"blade_hold"))
	assert_true(InputMap.event_is_action(_button(JOY_BUTTON_X), &"pad_1"))
	assert_true(InputMap.event_is_action(_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), &"parry"))
	assert_true(InputMap.event_is_action(_button(JOY_BUTTON_START), &"pause"))


func test_rebind_replaces_only_that_device() -> void:
	assert_true(Controls.rebind(&"dodge", _key(KEY_K)))
	assert_true(InputMap.event_is_action(_key(KEY_K), &"dodge"))
	assert_false(InputMap.event_is_action(_key(KEY_SPACE), &"dodge"))
	assert_true(InputMap.event_is_action(_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), &"dodge"))


func test_rebind_is_saved_and_reloaded() -> void:
	Controls.rebind(&"parry", _button(JOY_BUTTON_A))
	Controls.setup()
	assert_eq(Controls.label(&"parry", Controls.PAD), "A")


func test_reset_restores_defaults() -> void:
	Controls.rebind(&"blade_1", _key(KEY_Z))
	Controls.reset_to_defaults()
	assert_eq(Controls.label(&"blade_1", Controls.KB), "Q")


func test_cannot_bind_a_device_the_action_has_no_slot_for() -> void:
	assert_false(Controls.rebind(&"blade_1", _button(JOY_BUTTON_A)))
	assert_false(Controls.rebind(&"pad_1", _key(KEY_Z)))


func test_small_stick_nudge_is_not_a_binding() -> void:
	assert_false(Controls.rebind(&"dodge", _axis(JOY_AXIS_LEFT_X, 0.2)))


func test_prompts_per_device() -> void:
	assert_eq(Controls.ability_label(1, 2, Controls.KB), "D")
	assert_eq(Controls.ability_label(1, 2, Controls.PAD), "RB + B")
	assert_eq(Controls.label(&"dodge", Controls.PAD), "LT")
