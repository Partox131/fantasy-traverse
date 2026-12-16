class_name HuskView3D
extends CharacterView3D
## The husk in 3D: the KayKit skeleton minion (CC0). It walks on patrol, runs
## when it chases, and its jump-chop plays across the wind-up and the lunge,
## so the rear-back is the telegraph. The wind-up glows orange like the 2D husk;
## hits flash it white.

const MODEL := preload("res://assets/kaykit/Skeleton_Minion.glb")
const T := preload("res://action/action_tuning.gd")
const MODEL_SCALE := 0.55
const LOOPING := [&"Walking_D_Skeletons", &"Running_A", &"Idle_Combat", &"Idle"]
const LUNGE_ANIM := &"1H_Melee_Attack_Jump_Chop"

var husk: ActionHusk
var _last_state: int = -1
var _glow: OmniLight3D
var _bar_back: MeshInstance3D
var _bar: MeshInstance3D


func _ready() -> void:
	load_model(MODEL, MODEL_SCALE, [], LOOPING)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.45, 0.15)
	_glow.omni_range = 2.5
	_glow.light_energy = 0.0
	_glow.position = Vector3(0, 0.9, 0.4)
	add_child(_glow)
	_bar_back = _bar_mesh(Color(0, 0, 0, 0.6), 0.7)
	_bar = _bar_mesh(Color(0.9, 0.3, 0.25), 0.7)
	_bar.position.z = 0.01


func _bar_mesh(color: Color, width: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, 0.08)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 1.45, 0.3)
	mi.visible = false
	add_child(mi)
	return mi


func sync(delta: float, frozen: bool) -> void:
	var h := husk
	if not is_instance_valid(h):
		return
	global_position = Room3D.to3d(h.global_position)
	face(h.facing, delta)
	var entered := h.state != _last_state
	var windup_p := 0.0
	match h.state:
		ActionHusk.State.PATROL:
			play(&"Walking_D_Skeletons", 1.2)
		ActionHusk.State.CHASE:
			play(&"Running_A", 1.1)
		ActionHusk.State.WINDUP:
			# the whole jump-chop spans wind-up + lunge
			play(LUNGE_ANIM, length_of(LUNGE_ANIM) * 0.85 / (T.HUSK_WINDUP + T.HUSK_LUNGE_TIME), entered)
			windup_p = 1.0 - h.state_left / T.HUSK_WINDUP
		ActionHusk.State.LUNGE:
			play(LUNGE_ANIM)
		ActionHusk.State.RECOVER:
			play(&"Idle_Combat", 1.0, false, 0.25)
		ActionHusk.State.STAGGER:
			play(&"Hit_B", length_of(&"Hit_B") / (T.HUSK_STAGGER + 0.25), entered, 0.03)
		ActionHusk.State.DEAD:
			play(&"Death_C_Skeletons", 1.6, entered, 0.05)
	freeze(frozen)
	_glow.light_energy = windup_p * 3.0
	if h.flash_left > 0.0:
		set_overlay(Color(1, 1, 1, 0.9))
	elif h.state == ActionHusk.State.WINDUP:
		set_overlay(Color(1.0, 0.4, 0.1, 0.25 + 0.45 * windup_p))
	else:
		set_overlay(Color(0, 0, 0, 0))
	if h.state == ActionHusk.State.DEAD:
		set_fade(clampf(h.fade_left / T.HUSK_DEATH_FADE * 1.5, 0.0, 1.0))
	var hurt := h.hp < T.HUSK_HP and h.state != ActionHusk.State.DEAD
	_bar_back.visible = hurt
	_bar.visible = hurt
	if hurt:
		var f := clampf(float(h.hp) / T.HUSK_HP, 0.0, 1.0)
		_bar.scale.x = maxf(f, 0.001)
		_bar.position.x = -0.35 * (1.0 - f)
	_last_state = h.state
