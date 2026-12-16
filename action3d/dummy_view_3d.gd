class_name DummyView3D
extends Node3D
## A training dummy in 3D, built from simple shapes: a post with a straw body
## and cross-bar, or a sack hanging on a chain. It rocks when hit and shows
## the same hit / total / dps text as the 2D dummy.

const S := Room3D.S
const SIZE := ActionDummy.SIZE

var dummy: ActionDummy
var _pivot: Node3D
var _label: Label3D
var _mats: Array[StandardMaterial3D] = []
var _colors: Array[Color] = []


func _ready() -> void:
	var w := SIZE.x * S
	var h := SIZE.y * S
	var straw := Color(0.72, 0.6, 0.38)
	var cloth := Color(0.55, 0.32, 0.28)
	var wood := Color(0.35, 0.25, 0.18)
	_pivot = Node3D.new()
	add_child(_pivot)
	if dummy.hanging:
		var chain := _box(Vector3(0.04, 400.0 * S, 0.04), Color(0.4, 0.38, 0.35))
		chain.position = Vector3(0, (400.0 * S) / 2.0 - 20.0 * S, 0)
		add_child(chain)
		_pivot.position = Vector3(0, -20.0 * S, 0)
		var sack := _capsule(w * 0.55, h * 0.75, cloth)
		sack.position = Vector3(0, -h * 0.375, 0)
		_pivot.add_child(sack)
		var knot := _sphere(14.0 * S, straw)
		knot.position = Vector3(0, -h * 0.82, 0)
		_pivot.add_child(knot)
	else:
		var post := _box(Vector3(0.12, h * 0.45, 0.12), wood)
		post.position = Vector3(0, h * 0.2, 0)
		add_child(post)
		_pivot.position = Vector3(0, h * 0.35, 0)
		var body := _capsule(w * 0.55, h * 0.55, cloth)
		body.position = Vector3(0, h * 0.25, 0)
		_pivot.add_child(body)
		var bar := _box(Vector3(w + 28.0 * S, 0.09, 0.09), straw)
		bar.position = Vector3(0, h * 0.03 + 0.25, 0)
		_pivot.add_child(bar)
		var head := _sphere(14.0 * S, straw)
		head.position = Vector3(0, h * 0.5 + 14.0 * S + 0.05, 0)
		_pivot.add_child(head)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.pixel_size = 0.006
	_label.outline_size = 10
	_label.modulate = Color(0.9, 0.9, 0.95)
	_label.no_depth_test = true
	_label.position = Vector3(0, (h + 1.0) if not dummy.hanging else (-h - 0.7), 0.3)
	add_child(_label)


func sync(_delta: float, _frozen: bool) -> void:
	if not is_instance_valid(dummy):
		return
	global_position = Room3D.to3d(dummy.global_position)
	# 2D rotation is clockwise with y down; around z in 3D that is the other way
	_pivot.rotation.z = -dummy._wobble * (0.5 if dummy.hanging else 1.0)
	var flash := dummy.flash_left > 0.0
	for i in _mats.size():
		_mats[i].albedo_color = Color.WHITE if flash else _colors[i]
		_mats[i].emission_enabled = flash
	_label.text = "hit %d   total %d\n%.0f dps" % [dummy.last_hit, dummy.total, dummy.dps()]


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.emission = Color(1, 1, 1)
	m.emission_energy_multiplier = 0.25
	_mats.append(m)
	_colors.append(color)
	return m


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(color)
	return mi


func _capsule(radius: float, height: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = maxf(height, radius * 2.0)
	mi.mesh = c
	mi.material_override = _mat(color)
	return mi


func _sphere(radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	mi.mesh = s
	mi.material_override = _mat(color)
	return mi
