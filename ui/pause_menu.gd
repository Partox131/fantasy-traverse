class_name PauseMenu
extends Control
## Pause overlay: Resume, Controls (rebind any key or button), Restart, Quit.
## Runs while the tree is paused. Works with mouse, keyboard or controller.
## Set mode (Controls.MODE_BATTLE or MODE_ACTION) before adding it to the tree:
## it picks the buttons and which controls are listed.

signal restart_requested
signal skip_requested
signal bindings_changed

const DIM := Color(0, 0, 0, 0.7)
const BATTLE_SCENE := "res://ui/battle_scene.tscn"
const ACTION_SCENE := "res://action/test_room.tscn"

var mode: String = Controls.MODE_BATTLE
const LISTEN_TEXT := "press a key..."
const LISTEN_PAD_TEXT := "press a button..."

var _main: VBoxContainer
var _controls: VBoxContainer
var _rows: Dictionary = {}          # action -> {"kb": Button, "pad": Button}
var _listen_action: StringName = &""
var _listen_device: String = ""
var _hint: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_build_main()
	_build_controls()
	visible = false


func open() -> void:
	visible = true
	get_tree().paused = true
	_show_main()


func close() -> void:
	_stop_listening()
	visible = false
	get_tree().paused = false


func is_listening() -> bool:
	return _listen_action != &""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if is_listening():
		_capture(event)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		if _controls.get_parent().visible:
			_show_main()
		else:
			close()
		get_viewport().set_input_as_handled()


# --- main page ----------------------------------------------------------------

func _build_main() -> void:
	_main = _column("PAUSED")
	_button(_main, "Resume", close)
	_button(_main, "Controls", _show_controls)
	if mode == Controls.MODE_ACTION:
		_button(_main, "Reset room", func() -> void:
			close()
			restart_requested.emit())
		_button(_main, "Old battle prototype", func() -> void:
			close()
			get_tree().change_scene_to_file(BATTLE_SCENE))
	else:
		_button(_main, "Restart fight", func() -> void:
			close()
			restart_requested.emit())
		_button(_main, "Skip to next fight", func() -> void:
			close()
			skip_requested.emit())
		_button(_main, "Action test room", func() -> void:
			close()
			get_tree().change_scene_to_file(ACTION_SCENE))
	_button(_main, "Quit game", func() -> void: get_tree().quit())


func _show_main() -> void:
	_stop_listening()
	_controls.get_parent().visible = false
	_main.get_parent().visible = true
	(_main.get_child(1) as Button).grab_focus()


# --- controls page ------------------------------------------------------------

func _build_controls() -> void:
	_controls = _column("CONTROLS")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 2)
	_controls.add_child(grid)
	for header: String in ["Action", "Keyboard", "Controller"]:
		var h := Label.new()
		h.text = header
		h.add_theme_font_size_override("font_size", 15)
		h.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
		grid.add_child(h)
	for a: Dictionary in Controls.actions_for(mode):
		var name := Label.new()
		name.text = a.label
		name.add_theme_font_size_override("font_size", 15)
		grid.add_child(name)
		var row := {}
		for device: String in [Controls.KB, Controls.PAD]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(170, 0)
			b.add_theme_font_size_override("font_size", 15)
			b.disabled = not Controls.is_bindable(a.id, device)
			b.pressed.connect(_start_listening.bind(a.id, device))
			grid.add_child(b)
			row[device] = b
		_rows[a.id] = row
	_hint = Label.new()
	_hint.text = "Pick a binding, then press the new key or button. Esc cancels."
	_hint.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
	_controls.add_child(_hint)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	_controls.add_child(buttons)
	_button(buttons, "Reset to defaults", func() -> void:
		Controls.reset_to_defaults()
		_refresh_rows()
		bindings_changed.emit())
	_button(buttons, "Back", _show_main)
	_refresh_rows()


func _show_controls() -> void:
	_main.get_parent().visible = false
	_controls.get_parent().visible = true
	_refresh_rows()
	(_rows[Controls.actions_for(mode)[0].id][Controls.KB] as Button).grab_focus()


func _refresh_rows() -> void:
	for action: StringName in _rows:
		for device: String in [Controls.KB, Controls.PAD]:
			var b: Button = _rows[action][device]
			b.text = Controls.label(action, device) if not b.disabled else ""


func _start_listening(action: StringName, device: String) -> void:
	_listen_action = action
	_listen_device = device
	(_rows[action][device] as Button).text = LISTEN_TEXT if device == Controls.KB else LISTEN_PAD_TEXT


func _stop_listening() -> void:
	_listen_action = &""
	_listen_device = ""
	if _rows:
		_refresh_rows()


## Takes the next key or controller press as the new binding. Escape cancels,
## and so does anything from the other device.
func _capture(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		_stop_listening()
		return
	if Controls.device_of(event) != _listen_device:
		return
	var action := _listen_action
	var device := _listen_device
	if Controls.rebind(action, event):
		bindings_changed.emit()
	_stop_listening()
	(_rows[action][device] as Button).grab_focus()


# --- helpers ----------------------------------------------------------------

func _column(title: String) -> VBoxContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 32)
	box.add_child(t)
	centre.add_child(box)
	return box


func _button(parent: Container, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 40)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b
