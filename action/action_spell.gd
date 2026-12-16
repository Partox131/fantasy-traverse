class_name ActionSpell
extends Node2D
## The player's spell: a bolt that flies straight, passes through enemies
## (hitting each once) and bursts on walls. The room calls step().

const T := preload("res://action/action_tuning.gd")

var room: Node
var direction: int = 1
var life: float = T.SPELL_LIFETIME
var done: bool = false
var _hit: Array = []
var _trail: Array = []              # recent positions, newest last


func rect() -> Rect2:
	return Rect2(global_position - T.SPELL_SIZE / 2.0, T.SPELL_SIZE)


func step(delta: float) -> void:
	if done:
		return
	_trail.append(global_position)
	if _trail.size() > 8:
		_trail.pop_front()
	global_position.x += direction * T.SPELL_SPEED * delta
	life -= delta
	var r := rect()
	if room:
		for target: Node in room.hittables():
			if target in _hit or not target.is_alive():
				continue
			if r.intersects(target.hurt_rect()):
				_hit.append(target)
				target.take_hit({"damage": T.SPELL_DAMAGE, "knockback": Vector2(direction * T.SPELL_KNOCKBACK, -80.0), "source": self})
				room.hit_feedback(target.hurt_rect().get_center(), T.SPELL_HITSTOP, T.SHAKE_ON_HIT)
		if room.hits_solid(r):
			room.spawn_burst(global_position, Color(0.5, 0.8, 1.0), 14)
			_finish()
			return
	if life <= 0.0:
		_finish()
		return
	queue_redraw()


func _finish() -> void:
	done = true
	queue_free()


func _draw() -> void:
	for i in _trail.size():
		var p: Vector2 = _trail[i] - global_position
		var a := float(i + 1) / _trail.size()
		draw_circle(p, 6.0 + 10.0 * a, Color(0.35, 0.6, 1.0, 0.25 * a))
	draw_circle(Vector2.ZERO, 18.0, Color(0.4, 0.7, 1.0, 0.45))
	draw_circle(Vector2(direction * 4.0, 0), 11.0, Color(0.75, 0.9, 1.0))
	draw_circle(Vector2(direction * 6.0, 0), 5.0, Color.WHITE)
