class_name ActionPlayer
extends CharacterBody2D
## The player in the action test room: run, variable jump, dash, a three-swing
## melee combo with up and down (pogo) attacks, and a spell paid for with mana
## that melee hits charge.
##
## The room calls step() once per physics frame; nothing moves on its own. Input
## comes from the in_* fields: read_device_input() fills them from the real
## controls, and tests set them directly. The node's origin is at the feet.

enum State { NORMAL, DASH, CAST, HURT, DEAD }
enum Aim { SIDE, UP, DOWN }

const T := preload("res://action/action_tuning.gd")
const SIZE := Vector2(28, 62)
const SPRITE_SCALE := 1.8
const SPRITE_FEET := 36.0           # feet sit this far below the frame centre (same on the knight and soldier sheets)
const CHARACTER := &"soldier"       # which Art character the player is drawn as; &"knight" brings the placeholder back

signal damaged(amount: int)
signal died
signal spell_cast

var room: Node                      # ActionRoom; the player asks it for targets and effects

# --- input for this frame ---------------------------------------------------------
var in_move: float = 0.0
var in_up: bool = false
var in_down: bool = false
var in_jump_pressed: bool = false
var in_jump_held: bool = false
var in_attack_pressed: bool = false
var in_dash_pressed: bool = false
var in_spell_pressed: bool = false
var input_enabled: bool = true

# --- state --------------------------------------------------------------------------
var state: State = State.NORMAL
var facing: int = 1
var hp: int = T.PLAYER_HP
var mana: int = 0
var god_mode: bool = false
var infinite_mana: bool = false

var coyote_left: float = 0.0
var jump_buffer_left: float = 0.0
var attack_buffer_left: float = 0.0  # an attack pressed a moment too early still comes out
var jumping: bool = false           # rising from a jump (not a pogo), so release can cut it
var dash_left: float = 0.0
var dash_cooldown_left: float = 0.0
var air_dashes: int = T.AIR_DASHES
var air_jumps: int = T.AIR_JUMPS
var double_jump_enabled: bool = true
var attack_left: float = 0.0        # >0 while a swing is playing
var attack_time: float = 0.0        # seconds into the current swing
var attack_cooldown_left: float = 0.0
var attack_aim: Aim = Aim.SIDE
var combo_index: int = 0            # which swing of COMBO is playing (side attacks)
var combo_window_left: float = 0.0
var recoil_left: float = 0.0
var cast_left: float = 0.0
var hurt_left: float = 0.0
var invulnerable_left: float = 0.0
var dead_left: float = 0.0
var spawn_point: Vector2 = Vector2.ZERO

var _hit_this_swing: Array = []
var sprite: AnimatedSprite2D
var _ghosts: Array = []             # dash afterimages: [Sprite2D, seconds left]
var _ghost_tick: float = 0.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	shape.position = Vector2(0, -SIZE.y / 2.0)
	add_child(shape)
	floor_snap_length = 8.0
	collision_layer = 4             # the player; enemies don't block it, the room checks touches
	collision_mask = 1              # the world
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = Art.frames(CHARACTER)
	sprite.scale = Vector2.ONE * SPRITE_SCALE
	sprite.offset = Vector2(0, -SPRITE_FEET)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.play(&"idle")


## Fills the in_* fields from the real controls (keyboard or controller).
func read_device_input() -> void:
	if not input_enabled:
		clear_input()
		return
	in_move = Input.get_axis(&"act_left", &"act_right")
	in_up = Input.is_action_pressed(&"act_up")
	in_down = Input.is_action_pressed(&"act_down")
	in_jump_pressed = Input.is_action_just_pressed(&"act_jump")
	in_jump_held = Input.is_action_pressed(&"act_jump")
	in_attack_pressed = Input.is_action_just_pressed(&"act_attack")
	in_dash_pressed = Input.is_action_just_pressed(&"act_dash")
	in_spell_pressed = Input.is_action_just_pressed(&"act_spell")


func clear_input() -> void:
	in_move = 0.0
	in_up = false
	in_down = false
	in_jump_pressed = false
	in_jump_held = false
	in_attack_pressed = false
	in_dash_pressed = false
	in_spell_pressed = false


## Everything the player does in one frame.
func step(delta: float) -> void:
	_tick_timers(delta)
	if state == State.DEAD:
		dead_left -= delta
		velocity.x = move_toward(velocity.x, 0.0, T.GROUND_DECEL * delta)
		_fall(delta)
		move_and_slide()
		if dead_left <= 0.0:
			respawn()
		_animate(delta)
		return
	var on_floor := is_on_floor()
	if on_floor:
		coyote_left = T.COYOTE_TIME
		air_dashes = T.AIR_DASHES
		air_jumps = T.AIR_JUMPS
		if velocity.y >= 0.0:
			jumping = false
	if in_jump_pressed:
		jump_buffer_left = T.JUMP_BUFFER
	if in_attack_pressed:
		attack_buffer_left = T.ATTACK_BUFFER
	match state:
		State.DASH:
			velocity = Vector2(facing * T.DASH_SPEED, 0.0)
			dash_left -= delta
			if dash_left <= 0.0:
				state = State.NORMAL
				velocity.x = facing * T.RUN_SPEED
		State.CAST:
			velocity = velocity.move_toward(Vector2.ZERO, 3000.0 * delta)
			cast_left -= delta
			if cast_left <= 0.0:
				state = State.NORMAL
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, T.AIR_ACCEL * 0.5 * delta)
			_fall(delta)
			hurt_left -= delta
			if hurt_left <= 0.0:
				state = State.NORMAL
		State.NORMAL:
			_run(delta, on_floor)
			_try_jump()
			if jumping and velocity.y < -T.JUMP_RELEASE_VELOCITY and not (in_jump_held or in_jump_pressed):
				velocity.y = -T.JUMP_RELEASE_VELOCITY
			_fall(delta)
			if in_dash_pressed:
				_try_dash(on_floor)
			if state == State.NORMAL and attack_buffer_left > 0.0:
				_try_attack(on_floor)
			if state == State.NORMAL and in_spell_pressed:
				_try_spell()
	move_and_slide()
	if attack_left > 0.0:
		_update_attack(delta)
	_animate(delta)


func _tick_timers(delta: float) -> void:
	coyote_left = maxf(coyote_left - delta, 0.0)
	jump_buffer_left = maxf(jump_buffer_left - delta, 0.0)
	attack_buffer_left = maxf(attack_buffer_left - delta, 0.0)
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	attack_cooldown_left = maxf(attack_cooldown_left - delta, 0.0)
	combo_window_left = maxf(combo_window_left - delta, 0.0)
	recoil_left = maxf(recoil_left - delta, 0.0)
	invulnerable_left = maxf(invulnerable_left - delta, 0.0)


func _run(delta: float, on_floor: bool) -> void:
	if recoil_left > 0.0:
		return                      # the hit pushed us back; input waits a beat
	var target := in_move * T.RUN_SPEED
	var rate: float
	if not on_floor:
		rate = T.AIR_ACCEL
	elif absf(target) > 0.01:
		rate = T.GROUND_ACCEL
	else:
		rate = T.GROUND_DECEL
	velocity.x = move_toward(velocity.x, target, rate * delta)
	if absf(in_move) > 0.01 and attack_left <= 0.0:
		facing = 1 if in_move > 0.0 else -1


func _try_jump() -> void:
	if jump_buffer_left > 0.0 and coyote_left > 0.0:
		velocity.y = -T.JUMP_VELOCITY
		jump_buffer_left = 0.0
		coyote_left = 0.0
		jumping = true
	elif in_jump_pressed and double_jump_enabled and air_jumps > 0:
		# double jump: only on a fresh press in the air, so a press buffered
		# just before landing stays a normal jump
		air_jumps -= 1
		velocity.y = -T.DOUBLE_JUMP_VELOCITY
		jump_buffer_left = 0.0
		jumping = true
		_play(&"jump", true)
		if room:
			room.spawn_burst(global_position, Color(0.8, 0.9, 1.0), 12)


func _fall(delta: float) -> void:
	var g := T.GRAVITY * (T.FALL_GRAVITY_MULT if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, T.MAX_FALL_SPEED)


func _try_dash(on_floor: bool) -> void:
	if dash_cooldown_left > 0.0 or (not on_floor and air_dashes <= 0):
		return
	if absf(in_move) > 0.01:
		facing = 1 if in_move > 0.0 else -1
	if not on_floor:
		air_dashes -= 1
	state = State.DASH
	dash_left = T.DASH_TIME
	dash_cooldown_left = T.DASH_COOLDOWN
	attack_left = 0.0
	jumping = false
	velocity = Vector2(facing * T.DASH_SPEED, 0.0)


func _try_attack(on_floor: bool) -> void:
	if attack_left > 0.0 or attack_cooldown_left > 0.0:
		return
	if in_up:
		attack_aim = Aim.UP
	elif in_down and not on_floor:
		attack_aim = Aim.DOWN
	else:
		attack_aim = Aim.SIDE
		combo_index = (combo_index + 1) % T.COMBO.size() if combo_window_left > 0.0 else 0
	attack_buffer_left = 0.0
	attack_left = T.ATTACK_TIME
	attack_time = 0.0
	_hit_this_swing.clear()
	_play(current_swing().anim if attack_aim == Aim.SIDE else &"attack_2", true)


## The combo entry for the swing being played.
func current_swing() -> Dictionary:
	if attack_aim == Aim.SIDE:
		return T.COMBO[combo_index]
	return {"damage": T.UP_DOWN_DAMAGE, "knockback": T.COMBO[0].knockback, "hitstop": T.COMBO[0].hitstop}


func _update_attack(delta: float) -> void:
	attack_time += delta
	attack_left -= delta
	if attack_time >= T.ATTACK_ACTIVE_START and attack_time <= T.ATTACK_ACTIVE_END + delta * 0.5:
		_check_hits()
	if attack_left <= 0.0:
		attack_left = 0.0
		var finisher := attack_aim == Aim.SIDE and combo_index == T.COMBO.size() - 1
		attack_cooldown_left = T.ATTACK_COOLDOWN + (T.COMBO_FINISHER_COOLDOWN if finisher else 0.0)
		combo_window_left = 0.0 if finisher or attack_aim != Aim.SIDE else T.COMBO_WINDOW


## Where the current swing can hit, in global coordinates.
func attack_rect() -> Rect2:
	var c := global_position + Vector2(0, -SIZE.y / 2.0)
	match attack_aim:
		Aim.UP:
			return Rect2(c + Vector2(-T.UP_REACH.x / 2.0, -SIZE.y / 2.0 - T.UP_REACH.y + 10.0), T.UP_REACH)
		Aim.DOWN:
			return Rect2(c + Vector2(-T.DOWN_REACH.x / 2.0, SIZE.y / 2.0 - 10.0), T.DOWN_REACH)
	var x := c.x + (SIZE.x / 2.0 - 10.0 if facing > 0 else -SIZE.x / 2.0 + 10.0 - T.SIDE_REACH.x)
	return Rect2(Vector2(x, c.y - T.SIDE_REACH.y / 2.0), T.SIDE_REACH)


func hurt_rect() -> Rect2:
	return Rect2(global_position + Vector2(-SIZE.x / 2.0, -SIZE.y), SIZE)


func is_attack_active() -> bool:
	return attack_left > 0.0 and attack_time >= T.ATTACK_ACTIVE_START and attack_time <= T.ATTACK_ACTIVE_END


func _check_hits() -> void:
	if room == null:
		return
	var rect := attack_rect()
	var swing := current_swing()
	var landed := false
	for target: Node in room.hittables():
		if target in _hit_this_swing or not target.is_alive():
			continue
		if not rect.intersects(target.hurt_rect()):
			continue
		_hit_this_swing.append(target)
		var dir := Vector2(facing, 0.0)
		if attack_aim == Aim.UP:
			dir = Vector2(0, -1)
		elif attack_aim == Aim.DOWN:
			dir = Vector2(0, 1)
		target.take_hit({"damage": swing.damage, "knockback": dir * swing.knockback, "source": self})
		gain_mana(T.MANA_PER_HIT)
		landed = true
		var finisher := attack_aim == Aim.SIDE and combo_index == T.COMBO.size() - 1
		room.hit_feedback(target.hurt_rect().get_center(), swing.hitstop,
				T.SHAKE_ON_FINISHER if finisher else T.SHAKE_ON_HIT)
	if not landed:
		return
	match attack_aim:
		Aim.DOWN:
			velocity.y = -T.POGO_VELOCITY
			jumping = false
			air_dashes = T.AIR_DASHES
			air_jumps = T.AIR_JUMPS
			dash_cooldown_left = 0.0
		Aim.SIDE:
			recoil_left = T.RECOIL_TIME
			velocity.x = -facing * T.RECOIL_SPEED


func gain_mana(amount: int) -> void:
	mana = clampi(mana + amount, 0, T.MANA_MAX)


func _try_spell() -> void:
	if not infinite_mana and mana < T.SPELL_COST:
		return
	if not infinite_mana:
		mana -= T.SPELL_COST
	state = State.CAST
	cast_left = T.SPELL_CAST_TIME
	attack_left = 0.0
	jumping = false
	velocity = Vector2(-facing * T.SPELL_RECOIL_SPEED, 0.0)
	_play(&"attack_3", true)
	if room:
		room.spawn_spell(global_position + Vector2(facing * 30.0, -SIZE.y / 2.0), facing)
	spell_cast.emit()


## An enemy or hazard hits the player. from_x says which side the hit came from.
func take_damage(amount: int, from_x: float) -> bool:
	if state == State.DEAD or invulnerable_left > 0.0:
		return false
	if state == State.DASH and T.DASH_INVULNERABLE:
		return false
	if not god_mode:
		hp = maxi(hp - amount, 0)
	damaged.emit(amount)
	var away := 1.0 if global_position.x >= from_x else -1.0
	velocity = Vector2(away * T.HURT_KNOCKBACK.x, T.HURT_KNOCKBACK.y)
	attack_left = 0.0
	jumping = false
	invulnerable_left = T.HURT_INVULNERABLE
	if hp <= 0:
		state = State.DEAD
		dead_left = T.RESPAWN_DELAY
		_play(&"death", true)
		died.emit()
	else:
		state = State.HURT
		hurt_left = T.HURT_STUN
		_play(&"hurt", true)
	return true


func respawn() -> void:
	global_position = spawn_point
	velocity = Vector2.ZERO
	hp = T.PLAYER_HP
	state = State.NORMAL
	invulnerable_left = 0.5
	attack_left = 0.0
	_play(&"idle", true)


# --- looks --------------------------------------------------------------------------

func _play(anim: StringName, restart: bool = false) -> void:
	if sprite == null:
		return
	if restart or sprite.animation != anim:
		sprite.play(anim)
		if restart:
			sprite.frame = 0


func _animate(delta: float) -> void:
	if sprite == null:
		return
	sprite.flip_h = facing < 0
	# blink while invulnerable after a hit
	sprite.visible = state == State.DEAD or invulnerable_left <= 0.0 or fmod(invulnerable_left, 0.12) > 0.05
	var busy := attack_left > 0.0 or state in [State.CAST, State.HURT, State.DEAD]
	if busy:
		if attack_left > 0.0:
			sprite.speed_scale = Art.duration(CHARACTER, sprite.animation) / T.ATTACK_TIME
		else:
			sprite.speed_scale = 1.0
	elif state == State.DASH:
		_play(&"dodge")
		sprite.speed_scale = 2.0
	elif not is_on_floor():
		_play(&"jump" if velocity.y < 0.0 else &"fall")
		sprite.speed_scale = 1.0
	else:
		var moving := absf(velocity.x) > 20.0
		if moving and sprite.sprite_frames.has_animation(&"run"):
			_play(&"run")
			sprite.speed_scale = 1.3
		else:
			# a character with no run cycle (the knight placeholder): idle played fast stands in
			_play(&"idle")
			sprite.speed_scale = 2.2 if moving else 1.0
	# lean into the run
	sprite.rotation = clampf(velocity.x / T.RUN_SPEED, -1.0, 1.0) * 0.08 if is_on_floor() and not busy else 0.0
	if attack_left <= 0.0 and state == State.NORMAL and sprite.animation in [&"attack_1", &"attack_2", &"attack_3", &"hurt"]:
		_play(&"idle")
	_update_ghosts(delta)
	queue_redraw()


func _update_ghosts(delta: float) -> void:
	if state == State.DASH:
		_ghost_tick -= delta
		if _ghost_tick <= 0.0 and sprite.sprite_frames:
			_ghost_tick = 0.025
			var g := Sprite2D.new()
			g.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
			g.flip_h = sprite.flip_h
			g.scale = sprite.scale
			g.offset = sprite.offset
			g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			g.modulate = Color(0.55, 0.8, 1.0, 0.6)
			g.top_level = true
			g.global_position = global_position
			g.z_index = -1
			add_child(g)
			_ghosts.append([g, 0.2])
	for i in range(_ghosts.size() - 1, -1, -1):
		var e: Array = _ghosts[i]
		e[1] -= delta
		(e[0] as Sprite2D).modulate.a = maxf(e[1], 0.0) * 3.0
		if e[1] <= 0.0:
			(e[0] as Sprite2D).queue_free()
			_ghosts.remove_at(i)


func _draw() -> void:
	# slash arc while the swing is live: the placeholder sprite's own swing is small
	if attack_left > 0.0 and attack_time <= T.ATTACK_ACTIVE_END + 0.06:
		var r := attack_rect()
		var local := Rect2(r.position - global_position, r.size)
		var c := local.get_center()
		var t := clampf(attack_time / (T.ATTACK_ACTIVE_END + 0.06), 0.0, 1.0)
		var col := Color(1, 1, 1, 0.85 * (1.0 - t))
		var finisher := attack_aim == Aim.SIDE and combo_index == T.COMBO.size() - 1
		if finisher:
			col = Color(1.0, 0.85, 0.5, 0.9 * (1.0 - t))
		var radius := maxf(local.size.x, local.size.y) * 0.5
		var base := 0.0
		match attack_aim:
			Aim.SIDE:
				base = 0.0 if facing > 0 else PI
				c.x -= facing * radius * 0.4
			Aim.UP:
				base = -PI / 2.0
				c.y += radius * 0.4
			Aim.DOWN:
				base = PI / 2.0
				c.y -= radius * 0.4
		var flip := -1.0 if (combo_index % 2 == 1 and attack_aim == Aim.SIDE) else 1.0
		var sweep := lerpf(-1.1, 1.1, ease(t, 0.4)) * flip
		draw_arc(c, radius, base - 1.1 * flip, base + sweep, 18, col, 10.0 if finisher else 7.0, true)
		draw_arc(c, radius * 0.82, base - 1.0 * flip, base + sweep * 0.95, 18, Color(col, col.a * 0.5), 4.0, true)
	if room and room.show_hitboxes:
		var hr := hurt_rect()
		draw_rect(Rect2(hr.position - global_position, hr.size), Color(0.3, 1, 0.4, 0.8), false, 2.0)
		if is_attack_active():
			var ar := attack_rect()
			draw_rect(Rect2(ar.position - global_position, ar.size), Color(1, 0.3, 0.3, 0.8), false, 2.0)
