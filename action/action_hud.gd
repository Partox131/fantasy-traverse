class_name ActionHud
extends Control
## On-screen info for the test room: health masks and the mana orb top left,
## the controls along the bottom, and which cheats are on top right.

const T := preload("res://action/action_tuning.gd")

var room: Node
var _hint: Label
var _status: Label
var _hurt_flash: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint = _label(15, Color(0.75, 0.75, 0.8))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -34
	_hint.offset_bottom = -10
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status = _label(15, Color(1.0, 0.85, 0.45))
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_status.offset_left = -420
	_status.offset_right = -20
	_status.offset_top = 16
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	refresh_prompts()


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func refresh_prompts() -> void:
	if room == null or _hint == null:
		return
	var d: String = room.device
	var move := "%s/%s" % [Controls.label(&"act_left", d), Controls.label(&"act_right", d)] if d == Controls.KB else "Left stick"
	_hint.text = "%s move   %s jump   %s attack (hold %s / %s to aim)   %s dash   %s spell   %s debug   %s pause" % [
		move, Controls.label(&"act_jump", d), Controls.label(&"act_attack", d),
		Controls.label(&"act_up", d), Controls.label(&"act_down", d),
		Controls.label(&"act_dash", d), Controls.label(&"act_spell", d),
		Controls.label(&"act_debug", d), Controls.label(&"pause", d)]


func flash_hurt() -> void:
	_hurt_flash = 0.35


func _process(delta: float) -> void:
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if room:
		var on: Array[String] = []
		if room.player.god_mode: on.append("GOD MODE")
		if room.player.infinite_mana: on.append("INFINITE MANA")
		if room.slow_motion: on.append("SLOW MOTION")
		if room.show_hitboxes: on.append("HITBOXES")
		_status.text = "  ".join(on)
	queue_redraw()


func _draw() -> void:
	if room == null:
		return
	var p: ActionPlayer = room.player
	# mana orb
	var orb := Vector2(52, 56)
	draw_circle(orb, 34, Color(0, 0, 0, 0.55))
	var fill := float(p.mana) / T.MANA_MAX
	if p.infinite_mana:
		fill = 1.0
	if fill > 0.0:
		# fill from the bottom: a chord of the circle
		var level := orb.y + 30.0 - 60.0 * fill
		var pts := PackedVector2Array()
		for i in 33:
			var a := TAU * i / 32.0
			var q := orb + Vector2(cos(a), sin(a)) * 30.0
			q.y = maxf(q.y, level)
			pts.append(q)
		draw_colored_polygon(pts, Color(0.55, 0.8, 1.0, 0.9) if p.mana >= T.SPELL_COST or p.infinite_mana else Color(0.4, 0.55, 0.75, 0.9))
	draw_arc(orb, 32, 0, TAU, 40, Color(0.85, 0.85, 0.9), 3.0, true)
	# a notch per spell's worth
	for i in range(1, int(T.MANA_MAX / T.SPELL_COST)):
		var y := orb.y + 30.0 - 60.0 * float(i * T.SPELL_COST) / T.MANA_MAX
		var half := sqrt(maxf(900.0 - pow(y - orb.y, 2), 0.0))
		draw_line(Vector2(orb.x - half, y), Vector2(orb.x - half + 8, y), Color(0.85, 0.85, 0.9, 0.7), 2.0)
	# health masks
	for i in T.PLAYER_HP:
		var c := Vector2(108 + i * 34, 46)
		var full := i < p.hp
		var mask := PackedVector2Array([c + Vector2(-11, -10), c + Vector2(11, -10), c + Vector2(13, 4), c + Vector2(0, 16), c + Vector2(-13, 4)])
		draw_colored_polygon(mask, Color(0.95, 0.95, 1.0) if full else Color(0.2, 0.2, 0.25, 0.8))
		if full:
			draw_circle(c + Vector2(-5, -1), 2.5, Color(0.1, 0.1, 0.15))
			draw_circle(c + Vector2(5, -1), 2.5, Color(0.1, 0.1, 0.15))
	if _hurt_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.0, 0.0, _hurt_flash * 0.5))
