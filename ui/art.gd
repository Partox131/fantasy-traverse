class_name Art
extends RefCounted
## The one place that knows where character art lives.
## The battle scene asks for a character and an animation name; it never sees a
## file path. To replace the placeholders, point CHARACTERS at new sheets (or
## return hand-made SpriteFrames from frames()) and keep the animation names.
##
## Animation names every character provides:
##   idle, death, attack_1, attack_2, attack_3
## Party members also: hurt, block, dodge (and jump, fall for the action room)
## The boss also: appear, hit, shout
## The soldier also: run, dash (the knight placeholder has neither)

const KNIGHT_DIR := "res://assets/placeholder/knight/"
const BOSS_DIR := "res://assets/placeholder/boss/"
const SOLDIER_DIR := "res://assets/characters/soldier/"

## Each animation is a list of strips played back to back.
## A strip is [file, columns, frame_count]; frames run left to right, top to bottom.
const CHARACTERS: Dictionary = {
	&"knight": {
		"dir": KNIGHT_DIR,
		"frame_size": Vector2i(112, 96),
		"scale": 3.0,
		"pixel_art": true,
		"flip_h": false,
		"fps": 12.0,
		"anims": {
			&"idle": {"strips": [["idle.png", 14, 14]], "loop": true},
			&"attack_1": {"strips": [["attack_1.png", 8, 8]], "loop": false},
			&"attack_2": {"strips": [["attack_2.png", 9, 9]], "loop": false},
			&"attack_3": {"strips": [["attack_3.png", 11, 11]], "loop": false},
			&"hurt": {"strips": [["hurt.png", 8, 8]], "loop": false},
			&"block": {"strips": [["block.png", 6, 6]], "loop": false},
			# no roll in the free pack: a quick hop stands in for the dodge
			&"dodge": {"strips": [["jump_start.png", 3, 3], ["jump_transition.png", 3, 3], ["jump_fall.png", 3, 3]], "loop": false},
			&"death": {"strips": [["death.png", 15, 15]], "loop": false},
			# the action test room also uses these
			&"jump": {"strips": [["jump_start.png", 3, 3], ["jump_transition.png", 3, 3]], "loop": false},
			&"fall": {"strips": [["jump_fall.png", 3, 3]], "loop": true},
		},
	},
	# The game's own player character (test version). Same frame layout, file names
	# and frame counts as the knight, so either can stand in for the other.
	&"soldier": {
		"dir": SOLDIER_DIR,
		"frame_size": Vector2i(112, 96),
		"scale": 3.0,
		"pixel_art": true,
		"flip_h": false,
		"fps": 12.0,
		"anims": {
			&"idle": {"strips": [["idle.png", 14, 14]], "loop": true},
			&"attack_1": {"strips": [["attack_1.png", 8, 8]], "loop": false},
			&"attack_2": {"strips": [["attack_2.png", 9, 9]], "loop": false},
			&"attack_3": {"strips": [["attack_3.png", 11, 11]], "loop": false},
			&"hurt": {"strips": [["hurt.png", 8, 8]], "loop": false},
			&"block": {"strips": [["block.png", 6, 6]], "loop": false},
			&"dodge": {"strips": [["dash.png", 3, 3]], "loop": false},
			&"death": {"strips": [["death.png", 15, 15]], "loop": false},
			&"jump": {"strips": [["jump_start.png", 3, 3], ["jump_transition.png", 3, 3]], "loop": false},
			&"fall": {"strips": [["jump_fall.png", 3, 3]], "loop": true},
			&"run": {"strips": [["run.png", 8, 8]], "loop": true},
			&"dash": {"strips": [["dash.png", 3, 3]], "loop": false},
		},
	},
	&"boss": {
		"dir": BOSS_DIR,
		"frame_size": Vector2i(256, 192),
		"scale": 1.6,
		"pixel_art": false,
		"flip_h": true,   # drawn facing right; the party stands to its left
		"fps": 24.0,
		"anims": {
			&"idle": {"strips": [["idle.png", 5, 30]], "loop": true},
			&"appear": {"strips": [["appear.png", 4, 24]], "loop": false},
			&"attack_1": {"strips": [["attack_01.png", 4, 24]], "loop": false},
			&"attack_2": {"strips": [["attack_02.png", 4, 24]], "loop": false},
			&"attack_3": {"strips": [["attack_03.png", 6, 30]], "loop": false},
			&"shout": {"strips": [["shout.png", 5, 30]], "loop": false},
			&"hit": {"strips": [["hit.png", 4, 16]], "loop": false},
			&"death": {"strips": [["death.png", 5, 30]], "loop": false},
		},
	},
}

static var _cache: Dictionary = {}


## SpriteFrames for a character, built once from its sheets.
static func frames(character: StringName) -> SpriteFrames:
	if _cache.has(character):
		return _cache[character]
	var spec: Dictionary = CHARACTERS[character]
	var size: Vector2i = spec.frame_size
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for anim: StringName in spec.anims:
		var a: Dictionary = spec.anims[anim]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, spec.fps)
		sf.set_animation_loop(anim, a.loop)
		for strip: Array in a.strips:
			var sheet: Texture2D = load(spec.dir + strip[0])
			for i in strip[2]:
				var at := AtlasTexture.new()
				at.atlas = sheet
				at.region = Rect2(Vector2(i % strip[1], i / strip[1]) * Vector2(size), size)
				sf.add_frame(anim, at)
	_cache[character] = sf
	return sf


## A ready-to-place sprite for a character, playing idle.
static func sprite(character: StringName) -> AnimatedSprite2D:
	var spec: Dictionary = CHARACTERS[character]
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames(character)
	s.scale = Vector2.ONE * spec.scale
	s.flip_h = spec.flip_h
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if spec.pixel_art else CanvasItem.TEXTURE_FILTER_LINEAR
	s.play(&"idle")
	return s


## Seconds an animation takes at normal speed.
static func duration(character: StringName, anim: StringName) -> float:
	var sf := frames(character)
	return sf.get_frame_count(anim) / sf.get_animation_speed(anim)
