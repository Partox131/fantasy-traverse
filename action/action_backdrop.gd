class_name ActionBackdrop
extends Node2D
## Distant ruins behind the test room, drawn with shapes (scrolls slower than
## the room, for depth). Stand-in until real background art.

func _draw() -> void:
	# sky: dark bands from top to bottom
	var top := Color(0.06, 0.06, 0.1)
	var bottom := Color(0.15, 0.13, 0.2)
	for i in 12:
		var t := i / 11.0
		draw_rect(Rect2(-600, -400 + i * 100, 2800, 101), top.lerp(bottom, t))
	# far arches
	var far := Color(0.1, 0.1, 0.15)
	for i in 9:
		var x := -300 + i * 300.0
		draw_rect(Rect2(x, 120, 40, 700), far)
		draw_rect(Rect2(x + 260, 120, 40, 700), far)
		draw_arc(Vector2(x + 150, 140), 130, PI, TAU, 24, far, 28.0)
