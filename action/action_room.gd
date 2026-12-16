class_name ActionRoom
extends Node2D
## The action test room: a side-view sandbox for trying movement, attacks,
## spells, enemies and effects one feature at a time.
##
## Left side: training dummies (one on the ground, one hanging for up attacks
## and pogo practice). Middle: a block to jump and dash over. Right side: an
## arena with platforms and husks. The debug panel (Tab / View) spawns things
## and flips cheats. Every gameplay number is in ActionTuning.
##
## step() advances the whole room by one frame; _physics_process calls it, and
## tests call it directly with use_device_input off.

const T := preload("res://action/action_tuning.gd")
const SIZE := Vector2(2560, 720)
const FLOOR_Y := 640.0
const PLAYER_SPAWN := Vector2(200, FLOOR_Y)
const HUSK_SPAWNS: Array[Vector2] = [Vector2(1950, FLOOR_Y), Vector2(2300, FLOOR_Y)]
const DUMMY_SPOTS: Array[Vector2] = [Vector2(620, FLOOR_Y)]
const HANGING_DUMMY_SPOTS: Array[Vector2] = [Vector2(1010, 330)]
## Solid blocks [x, y, w, h]: floor, walls and the vault block.
const SOLIDS: Array[Rect2] = [
	Rect2(-200, FLOOR_Y, 2960, 200),
	Rect2(-200, -600, 200, 1300),
	Rect2(2560, -600, 200, 1300),
	Rect2(1260, 540, 90, 100),
]
## Platforms you can jump up through and stand on.
const PLATFORMS: Array[Rect2] = [
	Rect2(780, 450, 150, 14),
	Rect2(1600, 500, 200, 14),
	Rect2(1990, 400, 200, 14),
	Rect2(2300, 300, 160, 14),
]

signal room_reset

var use_device_input: bool = true
var show_hitboxes: bool = false
## Slows the whole game (Engine.time_scale), physics included.
var slow_motion: bool = false:
	set(on):
		slow_motion = on
		Engine.time_scale = T.SLOW_MOTION_SCALE if on else 1.0
var freeze_left: float = 0.0        # hit-stop: the room holds still
var shake: float = 0.0
var device: String = Controls.KB

var player: ActionPlayer
var camera: Camera2D
var fx: ActionFx
var music: ActionMusic
var _actors: Node2D                 # husks, dummies and spells live here
var _hud: ActionHud
var _debug: ActionDebugPanel
var _pause_menu: PauseMenu
var _pending := {"jump": false, "attack": false, "dash": false, "spell": false}


func _ready() -> void:
	Controls.setup()
	_build_world()
	_actors = Node2D.new()
	add_child(_actors)
	player = ActionPlayer.new()
	player.room = self
	player.spawn_point = PLAYER_SPAWN
	player.position = PLAYER_SPAWN
	add_child(player)
	player.damaged.connect(_on_player_damaged)
	fx = ActionFx.new()
	add_child(fx)
	music = ActionMusic.new()
	add_child(music)
	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_right = int(SIZE.x)
	camera.limit_top = -200
	camera.limit_bottom = int(SIZE.y) + 40
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	add_child(camera)
	camera.global_position = player.global_position + Vector2(0, -120)
	camera.reset_smoothing()
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	_hud = ActionHud.new()
	_hud.room = self
	ui.add_child(_hud)
	_debug = ActionDebugPanel.new()
	_debug.room = self
	ui.add_child(_debug)
	var pause_layer := CanvasLayer.new()
	pause_layer.layer = 20
	add_child(pause_layer)
	_pause_menu = PauseMenu.new()
	_pause_menu.mode = Controls.MODE_ACTION
	pause_layer.add_child(_pause_menu)
	_pause_menu.restart_requested.connect(reset_room)
	_pause_menu.bindings_changed.connect(func() -> void: _hud.refresh_prompts())
	_populate()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _build_world() -> void:
	var back := Parallax2D.new()
	back.scroll_scale = Vector2(0.35, 0.6)
	back.z_index = -20
	back.add_child(ActionBackdrop.new())
	add_child(back)
	for r: Rect2 in SOLIDS:
		_add_body(r, false)
	for r: Rect2 in PLATFORMS:
		_add_body(r, true)


func _add_body(r: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)


func _populate() -> void:
	for p in DUMMY_SPOTS:
		spawn_dummy(p, false)
	for p in HANGING_DUMMY_SPOTS:
		spawn_dummy(p, true)
	for p in HUSK_SPAWNS:
		spawn_husk(p)


## Puts everything back the way the room started.
func reset_room() -> void:
	for c in _actors.get_children():
		_actors.remove_child(c)
		c.queue_free()
	player.respawn()
	player.mana = 0
	freeze_left = 0.0
	_populate()
	room_reset.emit()


# --- what lives in the room --------------------------------------------------------

func spawn_husk(at: Vector2) -> ActionHusk:
	var h := ActionHusk.new()
	h.room = self
	h.position = at
	_actors.add_child(h)
	return h


func spawn_dummy(at: Vector2, hanging: bool = false) -> ActionDummy:
	var d := ActionDummy.new()
	d.room = self
	d.hanging = hanging
	d.position = at
	_actors.add_child(d)
	return d


func spawn_spell(at: Vector2, direction: int) -> ActionSpell:
	var s := ActionSpell.new()
	s.room = self
	s.direction = direction
	s.position = at
	_actors.add_child(s)
	return s


## A husk a few steps in front of the player, kept inside the room.
func spawn_husk_near_player() -> ActionHusk:
	var x := clampf(player.global_position.x + player.facing * 380.0, 80.0, SIZE.x - 80.0)
	return spawn_husk(Vector2(x, FLOOR_Y - 200.0))


func spawn_dummy_near_player() -> ActionDummy:
	var x := clampf(player.global_position.x + player.facing * 200.0, 80.0, SIZE.x - 80.0)
	return spawn_dummy(Vector2(x, FLOOR_Y))


func kill_all_enemies() -> void:
	for h in husks():
		h.take_hit({"damage": 9999, "knockback": Vector2.ZERO})


func husks() -> Array:
	return _actors.get_children().filter(func(n: Node) -> bool: return n is ActionHusk and not n.is_queued_for_deletion())


func dummies() -> Array:
	return _actors.get_children().filter(func(n: Node) -> bool: return n is ActionDummy)


func spells() -> Array:
	return _actors.get_children().filter(func(n: Node) -> bool: return n is ActionSpell and not n.done)


## Everything the player's attacks can hit.
func hittables() -> Array:
	return _actors.get_children().filter(func(n: Node) -> bool:
		return (n is ActionHusk or n is ActionDummy) and not n.is_queued_for_deletion() and n.is_alive())


func hits_solid(r: Rect2) -> bool:
	for s: Rect2 in SOLIDS:
		if s.intersects(r):
			return true
	return false


# --- feel ----------------------------------------------------------------------------

## A landed hit: freeze the room for a beat, shake the camera, throw sparks.
func hit_feedback(at: Vector2, hitstop: float, shake_amount: float) -> void:
	freeze_left = maxf(freeze_left, hitstop)
	shake = maxf(shake, shake_amount)
	fx.burst(at, Color(1, 0.95, 0.8), 10)


func spawn_number(at: Vector2, text: String, color: Color) -> void:
	fx.number(at, text, color)


func spawn_burst(at: Vector2, color: Color, count: int) -> void:
	fx.burst(at, color, count)


func _on_player_damaged(_amount: int) -> void:
	freeze_left = maxf(freeze_left, T.HURT_HITSTOP)
	shake = maxf(shake, T.SHAKE_ON_HURT)
	fx.burst(player.hurt_rect().get_center(), Color(1, 0.3, 0.3), 16)
	_hud.flash_hurt()


# --- the frame -----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if use_device_input:
		player.input_enabled = not _debug.visible
		player.read_device_input()
	_update_camera(delta)
	if freeze_left > 0.0:
		freeze_left -= delta
		# keep presses made during the freeze so they aren't lost
		_pending.jump = _pending.jump or player.in_jump_pressed
		_pending.attack = _pending.attack or player.in_attack_pressed
		_pending.dash = _pending.dash or player.in_dash_pressed
		_pending.spell = _pending.spell or player.in_spell_pressed
		return
	player.in_jump_pressed = player.in_jump_pressed or _pending.jump
	player.in_attack_pressed = player.in_attack_pressed or _pending.attack
	player.in_dash_pressed = player.in_dash_pressed or _pending.dash
	player.in_spell_pressed = player.in_spell_pressed or _pending.spell
	for k in _pending:
		_pending[k] = false
	player.step(delta)
	for a in _actors.get_children():
		if not a.is_queued_for_deletion():
			a.step(delta)
	fx.step(delta)
	_check_contacts()


func _check_contacts() -> void:
	var body := player.hurt_rect()
	for h in husks():
		if h.is_dangerous() and h.contact_rect().intersects(body):
			player.take_damage(T.HUSK_CONTACT_DAMAGE, h.global_position.x)
			return


func _update_camera(delta: float) -> void:
	var look := Vector2(player.facing * 60.0, -110.0)
	if player.in_up and absf(player.velocity.x) < 1.0 and player.is_on_floor():
		look.y -= 120.0
	camera.global_position = player.global_position + look
	shake = maxf(shake - T.SHAKE_DECAY * delta, 0.0)
	camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))


func _unhandled_input(event: InputEvent) -> void:
	var used := Controls.device_of(event)
	if used != "" and used != device:
		device = used
		_hud.refresh_prompts()
	if event.is_action_pressed(&"pause"):
		if _debug.visible:
			_debug.close()
		else:
			_pause_menu.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"act_debug"):
		_debug.toggle()
		get_viewport().set_input_as_handled()


# --- drawing the room ----------------------------------------------------------------

func _draw() -> void:
	var stone := Color(0.16, 0.15, 0.19)
	var edge := Color(0.32, 0.3, 0.36)
	for r: Rect2 in SOLIDS:
		draw_rect(r, stone)
		draw_line(r.position, r.position + Vector2(r.size.x, 0), edge, 3.0)
	# floor bricks
	for i in range(0, int(SIZE.x), 64):
		draw_line(Vector2(i, FLOOR_Y + 4), Vector2(i, FLOOR_Y + 30), Color(0.12, 0.11, 0.14), 2.0)
	for r: Rect2 in PLATFORMS:
		draw_rect(r, Color(0.3, 0.24, 0.2))
		draw_line(r.position, r.position + Vector2(r.size.x, 0), Color(0.5, 0.42, 0.34), 3.0)
		for x in [r.position.x + 10.0, r.end.x - 10.0]:
			draw_line(Vector2(x, r.end.y), Vector2(x, r.end.y + 18.0), Color(0.25, 0.2, 0.17), 3.0)
	# zone names painted on the back wall
	var font := ThemeDB.fallback_font
	for sign: Array in [[Vector2(380, 250), "TRAINING DUMMIES"], [Vector2(1250, 400), "VAULT"], [Vector2(1850, 250), "ARENA"]]:
		draw_string(font, sign[0], sign[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.3, 0.29, 0.36))
