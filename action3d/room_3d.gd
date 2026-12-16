class_name Room3D
extends Node3D
## The 2.5D test room: the same action test room, drawn in 3D.
##
## The game itself still runs in the 2D room (ActionRoom): every rule, timer and
## number in ActionTuning works exactly as in the 2D build, and its HUD, debug
## panel and pause menu are reused as they are. This node hides the 2D drawing
## and shows the room instead as 3D models, lights and effects, with movement
## kept on one side-view line (z = 0). V switches between the 2D and 3D views
## so the two can be compared on the spot.
##
## World units: 64 pixels of the 2D room = 1 metre. The floor's top is y = 0.

const S := 1.0 / 64.0
const CAMERA_DISTANCE := 12.5       # metres in front of the play line
const CAMERA_PITCH := -9.0          # degrees, looking slightly down
const CAMERA_SMOOTHING := 9.0       # same as the 2D camera
const FLOOR_SHOWN := 1.4            # metres of floor below the play line the camera keeps in view
const CAMERA_FOV := 38.0
const ROOM_SCENE := preload("res://action/test_room.tscn")

var sim: ActionRoom                 # the 2D room that runs the game
var camera: Camera3D
var world: Room3DWorld
var fx: Room3DFx
var view_3d: bool = true            # false shows the plain 2D room instead
var _views: Dictionary = {}         # 2D actor -> its 3D view
var _player_view: PlayerView3D
var _hint: Label
var _cam_centre: Vector2            # smoothed point the camera looks at, in 2D room pixels
var _cam_started: bool = false


## A point in the 2D room as a point on the 3D play line.
static func to3d(p: Vector2, z: float = 0.0) -> Vector3:
	return Vector3(p.x * S, (ActionRoom.FLOOR_Y - p.y) * S, z)


func _ready() -> void:
	sim = ROOM_SCENE.instantiate()
	add_child(sim)
	sim.visible = false             # the 2D drawing; its HUD and menus stay
	world = Room3DWorld.new()
	add_child(world)
	camera = Camera3D.new()
	camera.fov = CAMERA_FOV
	camera.rotation_degrees.x = CAMERA_PITCH
	camera.far = 200.0
	add_child(camera)
	camera.make_current()
	fx = Room3DFx.new()
	add_child(fx)
	sim.fx.burst_made.connect(func(p: Vector2, c: Color, n: int) -> void: fx.burst(to3d(p, 0.2), c, n))
	sim.fx.number_made.connect(func(p: Vector2, t: String, c: Color) -> void: fx.number(to3d(p, 0.5), t, c))
	_player_view = PlayerView3D.new()
	_player_view.player = sim.player
	_player_view.room = sim
	add_child(_player_view)
	var ui := CanvasLayer.new()
	ui.layer = 9
	add_child(ui)
	_hint = Label.new()
	_hint.text = "V: switch 2D / 3D view"
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8, 0.8))
	_hint.anchor_left = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -200
	_hint.offset_top = -30
	ui.add_child(_hint)
	sync(0.0)


func _process(delta: float) -> void:
	sync(delta)


## Shows the 2D room (false) or the 3D room (true).
func set_view_3d(on: bool) -> void:
	view_3d = on
	sim.visible = not on
	world.visible = on
	fx.visible = on
	_player_view.visible = on
	for v: Node3D in _views.values():
		v.visible = on


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_V:
		set_view_3d(not view_3d)
		get_viewport().set_input_as_handled()


## Moves every 3D view to where its 2D actor is now.
func sync(delta: float) -> void:
	var frozen := sim.freeze_left > 0.0
	_player_view.sync(delta, frozen)
	# views for actors that came and went
	var live := {}
	for a: Node in sim._actors.get_children():
		if a.is_queued_for_deletion():
			continue
		live[a] = true
		if not _views.has(a):
			var v := _make_view(a)
			if v == null:
				continue
			_views[a] = v
			add_child(v)
			v.visible = view_3d
	for a: Variant in _views.keys():
		if not live.has(a):
			(_views[a] as Node).queue_free()
			_views.erase(a)
	for a: Variant in _views:
		_views[a].sync(delta, frozen)
	fx.step(delta)
	_update_camera(delta)


func _make_view(a: Node) -> Node3D:
	if a is ActionHusk:
		var h := HuskView3D.new()
		h.husk = a
		return h
	if a is ActionDummy:
		var d := DummyView3D.new()
		d.dummy = a
		return d
	if a is ActionSpell:
		var s := SpellView3D.new()
		s.spell = a
		return s
	return null


## The 3D camera follows the same point as the 2D camera (ahead of the player,
## higher when looking up) with the same smoothing and shake, but keeps to the
## room's edges by what the 3D view can see.
func _update_camera(delta: float) -> void:
	var c := sim.camera
	if not _cam_started or delta <= 0.0:
		_cam_centre = c.global_position
		_cam_started = true
	else:
		_cam_centre = _cam_centre.lerp(c.global_position, 1.0 - exp(-CAMERA_SMOOTHING * delta))
	var look := to3d(_cam_centre + c.offset)
	var half_h := CAMERA_DISTANCE * tan(deg_to_rad(CAMERA_FOV) / 2.0)
	var aspect := 16.0 / 9.0
	var vp := get_viewport()
	if vp:
		var size := vp.get_visible_rect().size
		if size.y > 0.0:
			aspect = size.x / size.y
	var half_w := half_h * aspect
	var room_w := ActionRoom.SIZE.x * S
	look.x = clampf(look.x, half_w, room_w - half_w)
	look.y = maxf(look.y, half_h - FLOOR_SHOWN)
	var drop := CAMERA_DISTANCE * tan(deg_to_rad(-CAMERA_PITCH))
	camera.global_position = look + Vector3(0.0, drop, CAMERA_DISTANCE)


## How many 3D views are alive (for tests).
func view_count() -> int:
	return _views.size()


func view_of(actor: Variant) -> Node3D:
	return _views.get(actor)


func player_view() -> PlayerView3D:
	return _player_view
