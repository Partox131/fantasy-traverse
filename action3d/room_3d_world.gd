class_name Room3DWorld
extends Node3D
## The 3D room's scenery: floor, walls, vault block and platforms built from
## the 2D room's own rectangles (so the 3D shapes always match what you
## collide with), plus a back wall with pillars and torches, lights and fog.
## Nothing here collides; collision still happens in the 2D room.

const S := Room3D.S
const FLOOR_FRONT := 3.0            # how far the floor reaches toward the camera (metres)
const BACK_Z := -4.0                # the back wall
const PILLAR_STEP := 4.0
const TORCH_COLOR := Color(1.0, 0.62, 0.3)

var _torches: Array[OmniLight3D] = []
var _clock: float = 0.0
var stone: StandardMaterial3D
var wood: StandardMaterial3D


func _ready() -> void:
	stone = _material(Color(0.3, 0.285, 0.28), 0.95, 1.0)
	wood = _material(Color(0.4, 0.27, 0.17), 0.85, 2.5)
	_environment()
	var solids: Array[Rect2] = ActionRoom.SOLIDS
	for i in solids.size():
		var r := solids[i]
		if i == 3:                  # the vault block sits on the play line
			_block(r, -1.2, 1.2, stone)
		else:                       # floor and walls run the whole depth of the room
			_block(r, BACK_Z, FLOOR_FRONT, stone)
	for r: Rect2 in ActionRoom.PLATFORMS:
		_platform(r)
	_back_wall()
	_signs()


func _process(delta: float) -> void:
	_clock += delta
	for i in _torches.size():
		var t := _torches[i]
		t.light_energy = 2.2 + 0.25 * sin(_clock * 9.0 + i * 1.7) + 0.15 * sin(_clock * 23.0 + i)


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.025, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.38, 0.48)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.07, 0.07, 0.11)
	env.fog_depth_begin = 15.0
	env.fog_depth_end = 34.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_color = Color(0.72, 0.78, 1.0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _material(color: Color, roughness: float, uv_scale: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	var ramp := Gradient.new()
	ramp.set_color(0, color * 0.8)
	ramp.set_color(1, color * 1.08)
	tex.color_ramp = ramp
	var bump := NoiseTexture2D.new()
	bump.noise = noise
	bump.seamless = true
	bump.as_normal_map = true
	bump.bump_strength = 3.0
	bump.width = 256
	bump.height = 256
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.normal_enabled = true
	m.normal_texture = bump
	m.roughness = roughness
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * (0.35 * uv_scale)
	return m


## A box covering a 2D rectangle, from z0 to z1 in depth.
func _block(r: Rect2, z0: float, z1: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(r.size.x * S, r.size.y * S, z1 - z0)
	mi.mesh = b
	mi.material_override = mat
	var top_left := Room3D.to3d(r.position)
	mi.position = Vector3(top_left.x + b.size.x / 2.0, top_left.y - b.size.y / 2.0, (z0 + z1) / 2.0)
	add_child(mi)
	return mi


func _platform(r: Rect2) -> void:
	var deck := _block(r, -0.8, 0.8, wood)
	# two beams hold it up from behind, back to the wall
	for x in [r.position.x + 14.0, r.end.x - 14.0]:
		var beam := MeshInstance3D.new()
		var b := BoxMesh.new()
		var len := absf(BACK_Z - -0.8)
		b.size = Vector3(0.14, 0.14, len)
		beam.mesh = b
		beam.material_override = wood
		var p := Room3D.to3d(Vector2(x, r.position.y))
		beam.position = Vector3(p.x, p.y - r.size.y * S - 0.12, BACK_Z + len / 2.0)
		add_child(beam)
	deck.name = "Platform"


func _back_wall() -> void:
	var span := Rect2(-640, -900, 3840, 1700)
	var wall := _block(span, BACK_Z - 0.5, BACK_Z, stone)
	wall.name = "BackWall"
	var left := -200.0 * S
	var right := (ActionRoom.SIZE.x + 200.0) * S
	var x := left + 1.0
	var i := 0
	while x < right:
		var pillar := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.9, 16.0, 0.9)
		pillar.mesh = b
		pillar.material_override = stone
		pillar.position = Vector3(x, 8.0, BACK_Z + 0.3)
		add_child(pillar)
		# a torch halfway between this pillar and the next
		var tx := x + PILLAR_STEP / 2.0
		if tx < right - 1.0 and i % 2 == 0:
			_torch(Vector3(tx, 3.2, BACK_Z + 0.25))
		x += PILLAR_STEP
		i += 1


func _torch(at: Vector3) -> void:
	var holder := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.12, 0.45, 0.12)
	holder.mesh = b
	holder.material_override = wood
	holder.position = at
	add_child(holder)
	var flame := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.3
	flame.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = TORCH_COLOR * 3.0
	flame.material_override = m
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = at + Vector3(0, 0.33, 0)
	add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = TORCH_COLOR
	light.omni_range = 7.0
	light.omni_attenuation = 1.4
	light.position = at + Vector3(0, 0.4, 0.6)
	add_child(light)
	_torches.append(light)


func _signs() -> void:
	for sign: Array in [[Vector2(380, 250), "TRAINING DUMMIES"], [Vector2(1250, 400), "VAULT"], [Vector2(1850, 250), "ARENA"]]:
		var l := Label3D.new()
		l.text = sign[1]
		l.font_size = 72
		l.pixel_size = 0.01
		l.modulate = Color(0.95, 0.85, 0.6)
		l.outline_size = 0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.shaded = true
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var width: float = (sign[1] as String).length() * 0.62
		var at := Room3D.to3d(sign[0], BACK_Z + 0.82) + Vector3(width / 2.0, 1.2, 0)
		l.position = at
		add_child(l)
		# a wooden board behind the words, hung in front of the pillars
		var board := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(width + 0.6, 1.0, 0.08)
		board.mesh = b
		board.material_override = wood
		board.position = at + Vector3(0, 0, -0.06)
		add_child(board)


func torch_count() -> int:
	return _torches.size()
