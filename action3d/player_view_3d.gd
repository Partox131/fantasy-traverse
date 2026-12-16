class_name PlayerView3D
extends CharacterView3D
## The player in 3D: the KayKit knight (CC0) placed where the 2D player is,
## with an animation picked from the 2D player's state, and a glowing slash arc
## that shows exactly where the swing's hitbox is.

const MODEL := preload("res://assets/kaykit/Knight.glb")
const T := preload("res://action/action_tuning.gd")
const S := Room3D.S
const MODEL_SCALE := 0.6            # about 1.4 m tall
const HIDDEN := [&"1H_Sword_Offhand", &"Badge_Shield", &"Rectangle_Shield", &"Spike_Shield", &"2H_Sword"]
const LOOPING := [&"Idle", &"Running_A", &"Jump_Idle"]
## The three swings of the combo, then up and down attacks.
const SWING_ANIMS := [&"1H_Melee_Attack_Slice_Diagonal", &"1H_Melee_Attack_Slice_Horizontal", &"1H_Melee_Attack_Chop"]
const UP_ANIM := &"1H_Melee_Attack_Chop"
const DOWN_ANIM := &"1H_Melee_Attack_Stab"
const SWING_SKIP := 0.25            # start the attack animations this far in, so the blow lines up with the hitbox
const SWING_SHOWN := 0.45           # seconds the attack animation takes on screen

var player: ActionPlayer
var room: ActionRoom
var _slash: MeshInstance3D
var _slash_mesh: ImmediateMesh
var _last_attack_left: float = 0.0
var _last_state: int = -1


func _ready() -> void:
	load_model(MODEL, MODEL_SCALE, HIDDEN, LOOPING)
	_slash_mesh = ImmediateMesh.new()
	_slash = MeshInstance3D.new()
	_slash.mesh = _slash_mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	_slash.material_override = m
	_slash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_slash)
	play(&"Idle")


func sync(delta: float, frozen: bool) -> void:
	var p := player
	global_position = Room3D.to3d(p.global_position)
	face(p.facing, delta)
	# blink while invulnerable after a hit, as in 2D
	model.visible = p.state == ActionPlayer.State.DEAD or p.invulnerable_left <= 0.0 or fmod(p.invulnerable_left, 0.12) > 0.05
	_pick_animation()
	freeze(frozen)
	_draw_slash()
	_last_attack_left = p.attack_left
	_last_state = p.state


func _pick_animation() -> void:
	var p := player
	var entered := p.state != _last_state
	match p.state:
		ActionPlayer.State.DEAD:
			play(&"Death_A", 1.0, entered)
			return
		ActionPlayer.State.HURT:
			play(&"Hit_A", length_of(&"Hit_A") / (T.HURT_STUN + 0.2), entered)
			return
		ActionPlayer.State.CAST:
			play(&"Spellcast_Shoot", length_of(&"Spellcast_Shoot") * 0.6 / T.SPELL_CAST_TIME, entered, 0.05, 0.3)
			return
		ActionPlayer.State.DASH:
			play(&"Dodge_Forward", length_of(&"Dodge_Forward") / (T.DASH_TIME + 0.08), entered, 0.04)
			return
	if p.attack_left > 0.0:
		var name: StringName = SWING_ANIMS[p.combo_index]
		if p.attack_aim == ActionPlayer.Aim.UP:
			name = UP_ANIM
		elif p.attack_aim == ActionPlayer.Aim.DOWN:
			name = DOWN_ANIM
		var started := p.attack_left > _last_attack_left + 0.0001
		var len := length_of(name)
		play(name, len * (1.0 - SWING_SKIP) / SWING_SHOWN, started, 0.04, SWING_SKIP)
		return
	# let the end of a swing finish playing unless the player moves
	if current in SWING_ANIMS or current == UP_ANIM or current == DOWN_ANIM:
		if anim.is_playing() and p.is_on_floor() and absf(p.velocity.x) < 20.0:
			return
	if not p.is_on_floor():
		play(&"Jump_Idle", 1.0)
	elif absf(p.velocity.x) > 20.0:
		play(&"Running_A", clampf(absf(p.velocity.x) / T.RUN_SPEED, 0.5, 1.2) * 1.25)
	else:
		play(&"Idle")


## The slash arc, ported from the 2D player's _draw: it sweeps across the hitbox
## while the swing is live.
func _draw_slash() -> void:
	_slash_mesh.clear_surfaces()
	var p := player
	if p.attack_left <= 0.0 or p.attack_time > T.ATTACK_ACTIVE_END + 0.06:
		return
	var r := p.attack_rect()
	var local := Rect2(r.position - p.global_position, r.size)
	var c := local.get_center()
	var t := clampf(p.attack_time / (T.ATTACK_ACTIVE_END + 0.06), 0.0, 1.0)
	var finisher := p.attack_aim == ActionPlayer.Aim.SIDE and p.combo_index == T.COMBO.size() - 1
	var col := Color(2.0, 1.6, 0.8) if finisher else Color(1.5, 1.7, 2.0)  # over 1 so it blooms
	var alpha := (0.95 if finisher else 0.8) * (1.0 - t)
	var radius := maxf(local.size.x, local.size.y) * 0.5
	var base := 0.0
	match p.attack_aim:
		ActionPlayer.Aim.SIDE:
			base = 0.0 if p.facing > 0 else PI
			c.x -= p.facing * radius * 0.4
		ActionPlayer.Aim.UP:
			base = -PI / 2.0
			c.y += radius * 0.4
		ActionPlayer.Aim.DOWN:
			base = PI / 2.0
			c.y -= radius * 0.4
	var flip := -1.0 if (p.combo_index % 2 == 1 and p.attack_aim == ActionPlayer.Aim.SIDE) else 1.0
	var a0 := base - 1.1 * flip
	var a1 := base + lerpf(-1.1, 1.1, ease(t, 0.4)) * flip
	var width := 0.4 if finisher else 0.3
	var segs := 18
	_slash_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in segs + 1:
		var k := float(i) / segs
		var a := lerpf(a0, a1, k)
		var dir := Vector2.from_angle(a)
		var outer := c + dir * radius
		var inner := c + dir * radius * (1.0 - width)
		var fade := Color(col, alpha * k)  # the leading edge is brightest
		_slash_mesh.surface_set_color(fade)
		_slash_mesh.surface_add_vertex(Vector3(outer.x * S, -outer.y * S, 0.3))
		_slash_mesh.surface_set_color(Color(col, 0.0))
		_slash_mesh.surface_add_vertex(Vector3(inner.x * S, -inner.y * S, 0.3))
	_slash_mesh.surface_end()


## True while the slash arc is showing (for tests).
func slash_visible() -> bool:
	return _slash_mesh.get_surface_count() > 0
