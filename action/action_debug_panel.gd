class_name ActionDebugPanel
extends PanelContainer
## The test room's debug panel (Tab on keyboard, View on a controller).
## Spawns enemies and dummies, resets the room and flips cheats. While it is
## open the player stands still; the room keeps running so you can watch.

var room: Node
var _toggles: Dictionary = {}       # name -> Button
var _first: Button


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	offset_left = -280
	offset_right = -20
	offset_top = -270
	offset_bottom = 270
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.88)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var title := Label.new()
	title.text = "DEBUG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	_first = _button(box, "Spawn husk", func() -> void: room.spawn_husk_near_player())
	_button(box, "Spawn dummy", func() -> void: room.spawn_dummy_near_player())
	_button(box, "Kill all enemies", func() -> void: room.kill_all_enemies())
	_button(box, "Reset room", func() -> void: room.reset_room())
	_button(box, "Fill mana", func() -> void: room.player.gain_mana(ActionTuning.MANA_MAX))
	var dj := _toggle(box, "Double jump", func(on: bool) -> void: room.player.double_jump_enabled = on)
	dj.button_pressed = true
	var m := _toggle(box, "Music", func(on: bool) -> void: room.music.set_enabled(on))
	m.button_pressed = true
	_toggle(box, "God mode", func(on: bool) -> void: room.player.god_mode = on)
	_toggle(box, "Infinite mana", func(on: bool) -> void: room.player.infinite_mana = on)
	_toggle(box, "Slow motion", func(on: bool) -> void: room.slow_motion = on)
	_toggle(box, "Show hitboxes", func(on: bool) -> void: room.show_hitboxes = on)
	var hint := Label.new()
	hint.text = "Numbers: action/action_tuning.gd"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
	box.add_child(hint)
	_button(box, "Close", close)


func _button(parent: Container, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _toggle(parent: Container, text: String, on_change: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 34)
	b.toggled.connect(func(on: bool) -> void:
		on_change.call(on)
		b.text = "%s: %s" % [text, "ON" if on else "off"])
	b.text = "%s: off" % text
	parent.add_child(b)
	_toggles[text] = b
	return b


## Presses a toggle by its name, as a click would.
func set_toggle(text: String, on: bool) -> void:
	(_toggles[text] as Button).button_pressed = on


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	visible = true
	_first.grab_focus()


func close() -> void:
	visible = false
	if get_viewport() and get_viewport().gui_get_focus_owner():
		get_viewport().gui_get_focus_owner().release_focus()
