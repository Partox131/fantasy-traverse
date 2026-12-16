class_name SpellView3D
extends Node3D
## The spell bolt in 3D: a glowing orb that lights up the room as it flies,
## with a fading trail behind it.

const TRAIL := 8

var spell: ActionSpell
var _trail: Array[MeshInstance3D] = []


func _ready() -> void:
	var core := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.4
	core.mesh = s
	core.material_override = _glow_mat(Color(0.75, 0.9, 1.0), 1.0, 4.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)
	var halo := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.36
	hs.height = 0.72
	halo.mesh = hs
	halo.material_override = _glow_mat(Color(0.35, 0.6, 1.0), 0.35, 2.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = Color(0.45, 0.7, 1.0)
	light.light_energy = 3.0
	light.omni_range = 4.0
	add_child(light)
	for i in TRAIL:
		var t := MeshInstance3D.new()
		var ts := SphereMesh.new()
		ts.radius = 0.1 + 0.16 * float(i + 1) / TRAIL
		ts.height = ts.radius * 2.0
		t.mesh = ts
		t.material_override = _glow_mat(Color(0.35, 0.6, 1.0), 0.25 * float(i + 1) / TRAIL, 1.5)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.top_level = true
		t.visible = false
		add_child(t)
		_trail.append(t)


func _glow_mat(color: Color, alpha: float, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color * energy, alpha)
	return m


func sync(_delta: float, _frozen: bool) -> void:
	if not is_instance_valid(spell):
		return
	global_position = Room3D.to3d(spell.global_position)
	var points: Array = spell._trail
	for i in _trail.size():
		var k := points.size() - _trail.size() + i
		_trail[i].visible = k >= 0 and visible
		if k >= 0:
			_trail[i].global_position = Room3D.to3d(points[k])
