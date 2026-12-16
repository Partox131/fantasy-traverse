class_name ActionFx
extends Node2D
## Short-lived effects drawn in world space: floating damage numbers and spark
## bursts. One node draws them all. The room calls step().

const T := preload("res://action/action_tuning.gd")

## Told about every effect, so another view (the 2.5D room) can draw its own.
signal number_made(pos: Vector2, text: String, color: Color)
signal burst_made(pos: Vector2, color: Color, count: int)

var _numbers: Array = []            # {pos, vel, text, color, left}
var _sparks: Array = []             # {pos, vel, color, left, total}
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	z_index = 50


func number(pos: Vector2, text: String, color: Color) -> void:
	_numbers.append({"pos": pos + Vector2(randf_range(-10, 10), 0), "vel": Vector2(randf_range(-30, 30), -140), "text": text, "color": color, "left": T.NUMBER_TIME})
	number_made.emit(pos, text, color)


func burst(pos: Vector2, color: Color, count: int) -> void:
	burst_made.emit(pos, color, count)
	for i in count:
		var a := randf() * TAU
		var spd := randf_range(120, 520)
		var life := randf_range(0.2, 0.5)
		_sparks.append({"pos": pos, "vel": Vector2.from_angle(a) * spd, "color": color, "left": life, "total": life})


func live_count() -> int:
	return _numbers.size() + _sparks.size()


func step(delta: float) -> void:
	for i in range(_numbers.size() - 1, -1, -1):
		var n: Dictionary = _numbers[i]
		n.left -= delta
		n.pos += n.vel * delta
		n.vel.y += 200.0 * delta
		if n.left <= 0.0:
			_numbers.remove_at(i)
	for i in range(_sparks.size() - 1, -1, -1):
		var s: Dictionary = _sparks[i]
		s.left -= delta
		s.pos += s.vel * delta
		s.vel *= exp(-5.0 * delta)
		s.vel.y += 600.0 * delta
		if s.left <= 0.0:
			_sparks.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for s: Dictionary in _sparks:
		var a: float = s.left / s.total
		var c: Color = s.color
		draw_line(s.pos, s.pos - s.vel * 0.03, Color(c, a), 3.0)
	for n: Dictionary in _numbers:
		var a := clampf(n.left / T.NUMBER_TIME * 2.0, 0.0, 1.0)
		var c: Color = n.color
		draw_string_outline(_font, n.pos, n.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, 5, Color(0, 0, 0, a))
		draw_string(_font, n.pos, n.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(c, a))
