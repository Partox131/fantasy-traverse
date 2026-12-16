class_name Room3DFx
extends Node3D
## Hit sparks and floating damage numbers in 3D. The 2D room's effects node
## announces each effect and the 3D room makes one here. Room3D calls step().

const T := preload("res://action/action_tuning.gd")
const SPARK_LIFE := 0.5

var _bursts: Array = []             # [CPUParticles3D, seconds left]
var _numbers: Array = []            # [Label3D, velocity, seconds left]
var _spark_mesh: Mesh
var _spark_mat: StandardMaterial3D


func _ready() -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, 0.22)
	_spark_mesh = b
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.vertex_color_use_as_albedo = true
	_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b.material = _spark_mat


func burst(at: Vector3, color: Color, count: int) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _spark_mesh
	p.amount = maxi(count, 1)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = SPARK_LIFE
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -12.0, 0)
	p.damping_min = 4.0
	p.damping_max = 8.0
	p.particle_flag_align_y = false
	p.flatness = 0.7                # mostly across the side-view plane
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(color * 2.0, 1.0))
	fade.set_color(1, Color(color, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)
	p.emitting = true
	_bursts.append([p, SPARK_LIFE + 0.2])


func number(at: Vector3, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 56
	l.pixel_size = 0.008
	l.outline_size = 14
	l.modulate = color
	l.no_depth_test = true
	l.position = at + Vector3(randf_range(-0.15, 0.15), 0, 0)
	add_child(l)
	_numbers.append([l, Vector3(randf_range(-0.5, 0.5), 2.2, 0), T.NUMBER_TIME])


func live_count() -> int:
	return _bursts.size() + _numbers.size()


func step(delta: float) -> void:
	for i in range(_bursts.size() - 1, -1, -1):
		var e: Array = _bursts[i]
		e[1] -= delta
		if e[1] <= 0.0:
			(e[0] as Node).queue_free()
			_bursts.remove_at(i)
	for i in range(_numbers.size() - 1, -1, -1):
		var n: Array = _numbers[i]
		var l: Label3D = n[0]
		n[2] -= delta
		l.position += n[1] * delta
		n[1].y -= 3.0 * delta
		var a := clampf(n[2] / T.NUMBER_TIME * 2.0, 0.0, 1.0)
		l.modulate.a = a
		l.outline_modulate.a = a
		if n[2] <= 0.0:
			l.queue_free()
			_numbers.remove_at(i)
