class_name ActionHusk
extends CharacterBody2D
## The basic enemy: wanders near where it spawned, chases when it sees you,
## rears back and glows (the telegraph), lunges, then stands open for a moment.
## Touching it hurts. Drawn with shapes until it gets real art.
## The room calls step() once per physics frame. The origin is at the feet.

enum State { PATROL, CHASE, WINDUP, LUNGE, RECOVER, STAGGER, DEAD }

const T := preload("res://action/action_tuning.gd")

signal killed(husk: ActionHusk)

var room: Node
var state: State = State.PATROL
var hp: int = T.HUSK_HP
var facing: int = -1
var home_x: float = 0.0
var state_left: float = 0.0
var flash_left: float = 0.0
var fade_left: float = 0.0
var _bob: float = 0.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = T.HUSK_SIZE
	shape.shape = rect
	shape.position = Vector2(0, -T.HUSK_SIZE.y / 2.0)
	add_child(shape)
	# husks walk through each other and through the player; contact is checked by the room
	collision_layer = 2
	collision_mask = 1
	home_x = global_position.x


func is_alive() -> bool:
	return state != State.DEAD


func hurt_rect() -> Rect2:
	return Rect2(global_position + Vector2(-T.HUSK_SIZE.x / 2.0, -T.HUSK_SIZE.y), T.HUSK_SIZE)


## The part that hurts the player on touch (a little smaller than the body).
func contact_rect() -> Rect2:
	return hurt_rect().grow(-6.0)


func is_dangerous() -> bool:
	return state != State.DEAD


func take_hit(hit: Dictionary) -> void:
	if state == State.DEAD:
		return
	hp -= hit.damage
	flash_left = T.FLASH_TIME
	if room:
		room.spawn_number(hurt_rect().get_center() + Vector2(0, -40), str(hit.damage), Color(1, 0.95, 0.8))
	var kb: Vector2 = hit.get("knockback", Vector2.ZERO) * T.HUSK_KNOCKBACK_SCALE
	if hp <= 0:
		state = State.DEAD
		fade_left = T.HUSK_DEATH_FADE
		velocity = Vector2(kb.x * 1.5, -320.0)
		if room:
			room.spawn_burst(hurt_rect().get_center(), Color(0.95, 0.6, 0.3), 26)
		killed.emit(self)
		return
	# a lunge is committed: hits land but don't stop it
	if state == State.LUNGE or state == State.WINDUP:
		return
	velocity.x = kb.x
	if kb.y < 0.0:
		velocity.y = kb.y * 0.6
	state = State.STAGGER
	state_left = T.HUSK_STAGGER


func step(delta: float) -> void:
	flash_left = maxf(flash_left - delta, 0.0)
	_bob += delta
	velocity.y = minf(velocity.y + T.GRAVITY * delta, T.MAX_FALL_SPEED)
	var player: Node2D = room.player if room else null
	match state:
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			fade_left -= delta
			move_and_slide()
			queue_redraw()
			if fade_left <= 0.0:
				queue_free()
			return
		State.PATROL:
			velocity.x = facing * T.HUSK_PATROL_SPEED
			if (global_position.x > home_x + T.HUSK_PATROL_RANGE and facing > 0) \
					or (global_position.x < home_x - T.HUSK_PATROL_RANGE and facing < 0) or is_on_wall():
				facing = -facing
			if _sees(player):
				state = State.CHASE
		State.CHASE:
			if not _sees(player, 1.4):
				state = State.PATROL
				home_x = global_position.x
			else:
				var dx := player.global_position.x - global_position.x
				facing = 1 if dx > 0.0 else -1
				velocity.x = facing * T.HUSK_CHASE_SPEED
				if absf(dx) <= T.HUSK_ATTACK_RANGE and is_on_floor():
					state = State.WINDUP
					state_left = T.HUSK_WINDUP
					velocity.x = 0.0
		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			state_left -= delta
			if state_left <= 0.0:
				state = State.LUNGE
				state_left = T.HUSK_LUNGE_TIME
				velocity = Vector2(facing * T.HUSK_LUNGE_SPEED, -T.HUSK_LUNGE_HOP)
		State.LUNGE:
			velocity.x = facing * T.HUSK_LUNGE_SPEED
			state_left -= delta
			if state_left <= 0.0:
				state = State.RECOVER
				state_left = T.HUSK_RECOVER
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			state_left -= delta
			if state_left <= 0.0:
				state = State.CHASE if _sees(player) else State.PATROL
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
			state_left -= delta
			if state_left <= 0.0:
				state = State.CHASE if _sees(player) else State.PATROL
	move_and_slide()
	queue_redraw()


func _sees(player: Node2D, range_scale: float = 1.0) -> bool:
	if player == null or player.state == ActionPlayer.State.DEAD:
		return false
	var d := player.global_position - global_position
	return absf(d.x) <= T.HUSK_SIGHT * range_scale and absf(d.y) <= T.HUSK_SIGHT_HEIGHT


func _draw() -> void:
	var s := T.HUSK_SIZE
	var alpha := 1.0
	if state == State.DEAD:
		alpha = clampf(fade_left / T.HUSK_DEATH_FADE, 0.0, 1.0)
	# squash and lean by state
	var lean := 0.0
	var squash := 1.0
	match state:
		State.WINDUP:
			var p := 1.0 - state_left / T.HUSK_WINDUP
			lean = -facing * 10.0 * p
			squash = 1.0 - 0.15 * p
		State.LUNGE:
			lean = facing * 14.0
			squash = 0.9
		State.PATROL, State.CHASE:
			squash = 1.0 + sin(_bob * (14.0 if state == State.CHASE else 8.0)) * 0.04
	var h := s.y * squash
	var body := Color(0.3, 0.27, 0.34, alpha)
	var shell := Color(0.62, 0.56, 0.66, alpha)
	if state == State.WINDUP:
		var p := 1.0 - state_left / T.HUSK_WINDUP
		body = body.lerp(Color(1.0, 0.45, 0.15, alpha), 0.35 + 0.4 * p)
	if flash_left > 0.0:
		body = Color(1, 1, 1, alpha)
		shell = Color(1, 1, 1, alpha)
	# body: a hunched shell
	var pts := PackedVector2Array([
		Vector2(-s.x / 2.0, 0), Vector2(s.x / 2.0, 0),
		Vector2(s.x / 2.0 + lean * 0.3, -h * 0.55),
		Vector2(s.x * 0.2 + lean, -h), Vector2(-s.x * 0.35 + lean, -h * 0.92),
		Vector2(-s.x / 2.0 + lean * 0.3, -h * 0.5)])
	draw_colored_polygon(pts, body)
	draw_polyline(pts + PackedVector2Array([pts[0]]), shell, 3.0, true)
	# eyes on the facing side
	var eye := Vector2(facing * s.x * 0.22 + lean * 0.8, -h * 0.72)
	var eye_col := Color(1.0, 0.9, 0.6, alpha) if state != State.WINDUP else Color(1, 0.3, 0.1, alpha)
	draw_circle(eye, 4.5, eye_col)
	draw_circle(eye + Vector2(-facing * 11.0, 2.0), 3.5, eye_col)
	# legs
	var step_off := sin(_bob * 14.0) * 5.0 if state == State.CHASE else 0.0
	draw_line(Vector2(-10, -4), Vector2(-12 + step_off, 0), shell, 4.0)
	draw_line(Vector2(10, -4), Vector2(12 - step_off, 0), shell, 4.0)
	if room and room.show_hitboxes and state != State.DEAD:
		var r := hurt_rect()
		draw_rect(Rect2(r.position - global_position, r.size), Color(1, 0.8, 0.2, 0.8), false, 2.0)
	# health pips over the head once it has been hurt
	if hp < T.HUSK_HP and state != State.DEAD:
		var w := 44.0
		var y := -h - 14.0
		draw_rect(Rect2(-w / 2.0, y, w, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, y, w * float(hp) / T.HUSK_HP, 5), Color(0.9, 0.3, 0.25))
