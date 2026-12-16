class_name ActionDummy
extends Node2D
## A training dummy: takes every hit, never dies, and shows what you dealt.
## Above it: the last hit, the total, and damage per second over the last few
## seconds. A hanging dummy (hanging = true) sits in the air for up and down
## attacks and pogo practice. The origin is at its base (or its hook).

const T := preload("res://action/action_tuning.gd")
const SIZE := Vector2(40, 84)
const DPS_WINDOW := 3.0

var room: Node
var hanging: bool = false
var total: int = 0
var last_hit: int = 0
var flash_left: float = 0.0
var _wobble: float = 0.0
var _wobble_v: float = 0.0
var _hits: Array = []               # [time, damage]
var _clock: float = 0.0
var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_label.size = Vector2(160, 60)
	_label.position = Vector2(-80, (-SIZE.y - 70.0) if not hanging else SIZE.y + 30.0)
	add_child(_label)
	_refresh_label()


func is_alive() -> bool:
	return true


func hurt_rect() -> Rect2:
	var top := -SIZE.y if not hanging else 20.0
	return Rect2(global_position + Vector2(-SIZE.x / 2.0, top), SIZE)


func take_hit(hit: Dictionary) -> void:
	last_hit = hit.damage
	total += hit.damage
	_hits.append([_clock, hit.damage])
	flash_left = T.FLASH_TIME
	var kb: Vector2 = hit.get("knockback", Vector2.ZERO)
	_wobble_v += signf(kb.x) * 9.0 if kb.x != 0.0 else 5.0
	if room:
		room.spawn_number(hurt_rect().get_center() + Vector2(0, -30), str(hit.damage), Color(1, 0.95, 0.8))
	_refresh_label()


func dps() -> float:
	var sum := 0
	for h: Array in _hits:
		sum += h[1]
	return sum / DPS_WINDOW


func reset_stats() -> void:
	total = 0
	last_hit = 0
	_hits.clear()
	_refresh_label()


func step(delta: float) -> void:
	_clock += delta
	flash_left = maxf(flash_left - delta, 0.0)
	while not _hits.is_empty() and _clock - _hits[0][0] > DPS_WINDOW:
		_hits.pop_front()
	# a damped spring so hits make it rock
	_wobble_v += -_wobble * 120.0 * delta
	_wobble_v *= exp(-6.0 * delta)
	_wobble += _wobble_v * delta
	_refresh_label()
	queue_redraw()


func _refresh_label() -> void:
	if _label:
		_label.text = "hit %d   total %d\n%.0f dps" % [last_hit, total, dps()]


func _draw() -> void:
	var straw := Color(0.72, 0.6, 0.38)
	var cloth := Color(0.55, 0.32, 0.28)
	if flash_left > 0.0:
		straw = Color.WHITE
		cloth = Color.WHITE
	if hanging:
		draw_line(Vector2(0, -400), Vector2(0, 20), Color(0.4, 0.38, 0.35), 2.0)
		draw_set_transform(Vector2(0, 20), _wobble * 0.5, Vector2.ONE)
		draw_rect(Rect2(-SIZE.x / 2.0, 0, SIZE.x, SIZE.y * 0.75), cloth)
		draw_circle(Vector2(0, SIZE.y * 0.82), 14.0, straw)
		draw_line(Vector2(-SIZE.x / 2.0, SIZE.y * 0.35), Vector2(SIZE.x / 2.0, SIZE.y * 0.35), straw, 3.0)
	else:
		draw_rect(Rect2(-4, -SIZE.y * 0.4, 8, SIZE.y * 0.4), Color(0.35, 0.25, 0.18))
		draw_set_transform(Vector2(0, -SIZE.y * 0.35), _wobble, Vector2.ONE)
		draw_rect(Rect2(-SIZE.x / 2.0, -SIZE.y * 0.5, SIZE.x, SIZE.y * 0.5), cloth)
		draw_line(Vector2(-SIZE.x / 2.0 - 14.0, -SIZE.y * 0.38), Vector2(SIZE.x / 2.0 + 14.0, -SIZE.y * 0.38), straw, 5.0)
		draw_circle(Vector2(0, -SIZE.y * 0.5 - 14.0), 14.0, straw)
	draw_set_transform(Vector2.ZERO)
	if room and room.show_hitboxes:
		var r := hurt_rect()
		draw_rect(Rect2(r.position - global_position, r.size), Color(1, 0.8, 0.2, 0.8), false, 2.0)
