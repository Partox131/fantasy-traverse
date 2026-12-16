class_name CharacterView3D
extends Node3D
## Shared bits for an animated 3D model that stands in for a 2D actor: loading
## the model, playing its animations, turning it to face left or right, and a
## colour overlay for hit flashes and telegraph glows.

const TURN_ANGLE := 70.0            # degrees: side-on, turned a little toward the camera
const TURN_RATE := 22.0

var model: Node3D
var anim: AnimationPlayer
var meshes: Array[MeshInstance3D] = []
var current: StringName = &""
var _overlay: StandardMaterial3D
var _yaw: float = 0.0
var _speed: float = 1.0


func load_model(scene: PackedScene, scale_to: float, hidden: Array = [], looping: Array = []) -> void:
	model = scene.instantiate()
	model.scale = Vector3.ONE * scale_to
	add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.name in hidden:
			mi.visible = false
			continue
		meshes.append(mi)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		anim = players[0]
		for n: StringName in looping:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_overlay.albedo_color = Color(0, 0, 0, 0)
	for mi in meshes:
		mi.material_overlay = _overlay


## Plays an animation. restart replays it from the start even if it is playing.
## speed is how fast it runs; from skips that far into it (0..1).
func play(name: StringName, speed: float = 1.0, restart: bool = false, blend: float = 0.08, from: float = 0.0) -> void:
	if anim == null or not anim.has_animation(name):
		return
	_speed = speed
	if name != current or restart:
		current = name
		anim.play(name, blend)
		if from > 0.0:
			anim.seek(anim.get_animation(name).length * from, true)
	anim.speed_scale = speed


## Holds the pose during hit-stop.
func freeze(frozen: bool) -> void:
	if anim:
		anim.speed_scale = 0.0 if frozen else _speed


## How long an animation is, in seconds at speed 1.
func length_of(name: StringName) -> float:
	if anim == null or not anim.has_animation(name):
		return 1.0
	return anim.get_animation(name).length


func face(facing: int, delta: float) -> void:
	var target := deg_to_rad(TURN_ANGLE) * facing
	if delta <= 0.0:
		_yaw = target
	else:
		_yaw = lerp_angle(_yaw, target, 1.0 - exp(-TURN_RATE * delta))
	model.rotation.y = _yaw


## The overlay: added on top of the model's own colours. Alpha 0 is off.
func set_overlay(color: Color) -> void:
	if _overlay:
		_overlay.albedo_color = color


func overlay() -> Color:
	return _overlay.albedo_color if _overlay else Color(0, 0, 0, 0)


## 1 is solid, 0 is gone.
func set_fade(alpha: float) -> void:
	for mi in meshes:
		mi.transparency = 1.0 - clampf(alpha, 0.0, 1.0)
