class_name BattleScene
extends Control
## The one-fight prototype: placeholder sprites, HUD and input mapping.
## All gameplay rules live in core/; this only draws and forwards input.

const MEMBER_ACTIONS: Array = [
	[&"blade_1", &"blade_2", &"blade_3"],
	[&"sage_1", &"sage_2", &"sage_3"],
]
const PAD_ACTIONS: Array[StringName] = [&"pad_1", &"pad_2", &"pad_3"]
const HOLD_ACTIONS: Array[StringName] = [&"blade_hold", &"sage_hold"]

const BG_COLOR := Color(0.08, 0.08, 0.10)
const PARTY_COLORS: Array[Color] = [Color(0.55, 0.25, 0.25), Color(0.25, 0.35, 0.60)]
const ENEMY_COLOR := Color(0.35, 0.30, 0.20)
const DEAD_COLOR := Color(0.2, 0.2, 0.2)
const TARGET_COLOR := Color(1.0, 0.85, 0.2)
const ABILITY_BG := Color(0.18, 0.18, 0.22)
const ABILITY_READY := Color(0.30, 0.45, 0.30)
const COOLDOWN_COLOR := Color(0, 0, 0, 0.6)
const WINDUP_BG := Color(0.15, 0.15, 0.15)
const WINDUP_FILL := Color(0.75, 0.2, 0.2)
const DODGE_ZONE := Color(0.25, 0.6, 0.9, 0.55)
const PARRY_ZONE := Color(0.95, 0.95, 0.3, 0.75)
const HP_FILL := Color(0.35, 0.8, 0.35)
const CAST_FILL := Color(0.95, 0.75, 0.3)
const LULL_COLOR := Color(0.3, 0.7, 0.45)
const REST_COLOR := Color(0.4, 0.4, 0.45)
const EMPOWER_COLOR := Color(1.0, 0.8, 0.3)
const FLASH_TIME := 0.8

## Each attack family gets its own colour and shape, so it can be read before it lands.
const ATTACK_COLORS: Dictionary = {
	&"swipe": Color(0.95, 0.55, 0.15),
	&"flurry": Color(0.7, 0.35, 0.9),
	&"slam": Color(0.85, 0.15, 0.2),
	&"spear": Color(0.3, 0.8, 0.95),
	&"curse": Color(0.45, 0.9, 0.55),
	&"lunge": Color(0.95, 0.85, 0.35),
	&"crush": Color(0.95, 0.3, 0.6),
}
const ATTACK_NAMES: Dictionary = {
	&"swipe": "SWIPE  (one target)",
	&"flurry": "FLURRY  (3 fast hits, same target)",
	&"slam": "SLAM  (everyone)",
	&"spear": "SPEAR  (one target)",
	&"curse": "CURSE  (everyone, slow)",
	&"lunge": "LUNGE  (one target, fast)",
	&"crush": "CRUSH  (one target, heavy)",
}
const DEFENSE_TAGS: Dictionary = {"DODGE_ONLY": "DODGE ONLY", "PARRY_ONLY": "PARRY ONLY"}
const ENEMY_COLORS: Dictionary = {
	"Warden": Color(0.35, 0.30, 0.20),
	"Hexer": Color(0.22, 0.32, 0.28),
	"Stalker": Color(0.38, 0.34, 0.18),
	"Gatekeeper": Color(0.32, 0.16, 0.20),
}
const STAGGER_COLOR := Color(1.0, 0.8, 0.3)
const PHASE_COLOR := Color(0.95, 0.3, 0.3)
const HIT_FLASH := Color(1, 1, 1)
const SHAKE_PER_DAMAGE := 0.35
const SHAKE_DECAY := 0.25         # seconds for a shake to settle
const NUMBER_RISE := 60.0         # damage numbers float up this far
const NUMBER_TIME := 0.9

const PARTY_POS: Array[Vector2] = [Vector2(60, 110), Vector2(60, 390)]
const PARTY_SIZE := Vector2(380, 240)
const ENEMY_POS := Vector2(800, 200)
const ENEMY_SIZE := Vector2(360, 300)
const WINDUP_POS := Vector2(800, 130)
const WINDUP_SIZE := Vector2(360, 28)
const ABILITY_SIZE := Vector2(112, 90)

## Character art comes from Art; these only say who is drawn where.
const PARTY_ART: Array[StringName] = [&"soldier", &"soldier"]
const PARTY_TINT: Array[Color] = [Color.WHITE, Color(0.6, 0.75, 1.0)]
const PARTY_SPRITE_POS: Array[Vector2] = [Vector2(600, 215), Vector2(600, 495)]
const ENEMY_SPRITE_POS := Vector2(985, 345)
const SHAPE_ALPHA := 0.6
## Which boss animation winds up each attack family.
const ATTACK_ANIMS: Dictionary = {
	&"swipe": &"attack_1", &"spear": &"attack_1",
	&"flurry": &"attack_2", &"lunge": &"attack_2",
	&"slam": &"attack_3", &"crush": &"attack_3",
	&"curse": &"shout",
}

var battle: Battle
## Which entry of Tuning.ENEMIES is being fought.
var fight_index: int = 0

var _outlines: Array[ColorRect] = []
var _bodies: Array[ColorRect] = []
var _hp_bars: Array[ProgressBar] = []
var _hp_labels: Array[Label] = []
var _ability_boxes: Array = []      # per member: Array of ColorRect
var _cooldown_fills: Array = []     # per member: Array of ColorRect
var _cast_bars: Array = []          # per member: Array of ProgressBar
var _enemy_body: ColorRect
var _enemy_hp: ProgressBar
var _enemy_hp_label: Label
var _windup_fill: ColorRect
var _dodge_zone: ColorRect
var _parry_zone: ColorRect
var _attack_label: Label
var _next_label: Label
var _empower_label: Label
var _swipe_shape: ColorRect
var _flurry_shapes: Array[ColorRect] = []
var _slam_shape: ColorRect
var _flash_label: Label
var _banner: Label
var _ability_labels: Array = []    # per member: Array of Label
var _hold_labels: Array[Label] = []
var _hint_label: Label
var _pause_menu: PauseMenu
var _party_sprites: Array[AnimatedSprite2D] = []
var _boss: AnimatedSprite2D
## Which device the player last used: drives every on-screen button prompt.
var device: String = Controls.KB
var _fight_label: Label
var _intro_label: Label
var _tag_label: Label
var _glyphs: Dictionary = {}       # family -> ColorRect for families without their own shapes
var _hitstop_left: float = 0.0
var _shake: float = 0.0
var _enemy_flash: float = 0.0
var _party_flash: Array[float] = [0.0, 0.0]
var _numbers: Array = []           # [Label, seconds left]
var _flash_left: float = 0.0
var _windup_total: float = 1.0


func _ready() -> void:
	Controls.setup()
	_build()
	_pause_menu = PauseMenu.new()
	add_child(_pause_menu)
	_pause_menu.restart_requested.connect(_new_battle)
	_pause_menu.skip_requested.connect(func() -> void:
		fight_index = (fight_index + 1) % Tuning.ENEMIES.size()
		_new_battle())
	_pause_menu.bindings_changed.connect(_refresh_prompts)
	_new_battle()
	_refresh_prompts()


func _process(delta: float) -> void:
	if _hitstop_left > 0.0:
		_hitstop_left -= delta     # hit-stop: the fight holds still for a beat
	else:
		battle.tick(delta)
	_refresh(delta)
	_animate(delta)


func _unhandled_input(event: InputEvent) -> void:
	var used := Controls.device_of(event)
	if used != "" and used != device:
		device = used
		_refresh_prompts()
	var handled := false
	if event.is_action_pressed(&"pause"):
		_pause_menu.open()
		handled = true
	# Controller: hold a shoulder button to pick the member, then a face button.
	for a in PAD_ACTIONS.size():
		if event.is_action_pressed(PAD_ACTIONS[a]):
			var m := _held_member()
			if m >= 0:
				_command(m, a)
			handled = true
	for m in MEMBER_ACTIONS.size():
		for a in MEMBER_ACTIONS[m].size():
			if event.is_action_pressed(MEMBER_ACTIONS[m][a]):
				_command(m, a)
				handled = true
	if event.is_action_pressed(&"dodge"):
		_defend(Battle.Defense.DODGE)
		handled = true
	if event.is_action_pressed(&"parry"):
		_defend(Battle.Defense.PARRY)
		handled = true
	if event.is_action_pressed(&"restart"):
		if battle.state == Battle.State.WON:
			fight_index = (fight_index + 1) % Tuning.ENEMIES.size()
		if battle.state != Battle.State.RUNNING:
			_new_battle()
		handled = true
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()


func _command(member: int, ability: int) -> void:
	if battle.command(member, ability):
		# the swing is stretched over the cast, so the blow lands as the ability resolves
		var anim := StringName("attack_%d" % (ability + 1))
		var cast := battle.party[member].abilities[ability].cast_time
		_play(_party_sprites[member], anim, Art.duration(PARTY_ART[member], anim) / maxf(cast, Tuning.EPS))


func _defend(kind: Battle.Defense) -> void:
	if battle.defend(kind):
		var anim := &"dodge" if kind == Battle.Defense.DODGE else &"block"
		for i: int in battle.brain.current_targets():
			if battle.party[i].is_alive():
				_play(_party_sprites[i], anim)


## The member whose shoulder button is held, or -1. Blade wins if both are.
func _held_member() -> int:
	for m in HOLD_ACTIONS.size():
		if Input.is_action_pressed(HOLD_ACTIONS[m]):
			return m
	return -1


func _new_battle() -> void:
	battle = Battle.from_tuning(fight_index)
	battle.attack_telegraphed.connect(_on_attack_telegraphed)
	battle.attack_resolved.connect(_on_attack_resolved)
	battle.defense_whiffed.connect(_on_defense_whiffed)
	battle.ended.connect(_on_ended)
	battle.enemy_damaged.connect(_on_enemy_damaged)
	battle.party_damaged.connect(_on_party_damaged)
	battle.defense_ignored.connect(func(kind: Battle.Defense) -> void:
		_flash("CAN'T PARRY THIS" if kind == Battle.Defense.PARRY else "CAN'T DODGE THIS", WINDUP_FILL))
	battle.attack_feinted.connect(func(_id: StringName) -> void: _flash("FEINT", ATTACK_COLORS[&"lunge"]))
	battle.attack_interrupted.connect(func(_id: StringName) -> void:
		_play(_boss, &"hit")   # the swing is broken off
		_flash("INTERRUPTED", STAGGER_COLOR))
	battle.phase_changed.connect(func(n: String) -> void: _flash(n.to_upper() if n != "" else "PHASE 2", PHASE_COLOR))
	var e: Dictionary = Tuning.ENEMIES[fight_index]
	_fight_label.text = "Fight %d of %d:  %s" % [fight_index + 1, Tuning.ENEMIES.size(), e.name]
	_intro_label.text = e.get("intro", "")
	_banner.visible = false
	for s in _party_sprites:
		s.play(&"idle")
	_play(_boss, &"appear")
	_flash_left = 0.0
	_flash_label.text = ""
	_hitstop_left = 0.0
	_shake = 0.0
	for n: Array in _numbers:
		(n[0] as Label).queue_free()
	_numbers.clear()
	_refresh(0.0)


func _on_enemy_damaged(amount: int) -> void:
	if _boss.animation == &"idle" and battle.enemy.is_alive():
		_play(_boss, &"hit")   # never cut into a wind-up: that is how attacks are read
	_enemy_flash = 0.12
	_spawn_number(amount, ENEMY_POS + Vector2(ENEMY_SIZE.x / 2.0 - 20, 80), Color(1, 0.95, 0.7))
	if amount >= Tuning.HITSTOP_MIN_DAMAGE:
		_hitstop_left = Tuning.HITSTOP_TIME


func _on_party_damaged(member_index: int, amount: int) -> void:
	_party_flash[member_index] = 0.15
	_spawn_number(amount, PARTY_POS[member_index] + Vector2(PARTY_SIZE.x - 80, 60), Color(1, 0.4, 0.4))
	_shake = maxf(_shake, amount * SHAKE_PER_DAMAGE)
	if amount >= Tuning.HITSTOP_MIN_DAMAGE:
		_hitstop_left = Tuning.HITSTOP_TIME


func _spawn_number(amount: int, at: Vector2, color: Color) -> void:
	# numbers spawned close together stack upward instead of overlapping
	var stacked := _numbers.filter(func(n: Array) -> bool: return n[1] > NUMBER_TIME - 0.3).size()
	var l := _label(at + Vector2(randf_range(-20, 20), -34 * stacked), str(amount))
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	_numbers.append([l, NUMBER_TIME])


## Feel effects: shake, flashes and floating numbers. Never changes the fight.
func _animate(delta: float) -> void:
	_shake = maxf(_shake - delta * _shake / SHAKE_DECAY - delta, 0.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	_enemy_flash = maxf(_enemy_flash - delta, 0.0)
	if _enemy_flash > 0.0 and battle.enemy.is_alive():
		_enemy_body.color = _enemy_body.color.lerp(HIT_FLASH, 0.45)
	for i in _party_flash.size():
		_party_flash[i] = maxf(_party_flash[i] - delta, 0.0)
		if _party_flash[i] > 0.0 and battle.party[i].is_alive():
			_bodies[i].color = _bodies[i].color.lerp(HIT_FLASH, 0.45)
	for n: Array in _numbers.duplicate():
		var l: Label = n[0]
		n[1] -= delta
		l.position.y -= NUMBER_RISE * delta / NUMBER_TIME
		l.modulate.a = clampf(n[1] / NUMBER_TIME * 2.0, 0.0, 1.0)
		if n[1] <= 0.0:
			l.queue_free()
			_numbers.erase(n)


func _on_attack_telegraphed(_attack_id: StringName, _targets: Array, time_to_impact: float) -> void:
	_windup_total = maxf(time_to_impact, Tuning.EPS)
	# the boss's swing runs the whole wind-up and connects at impact
	var anim: StringName = ATTACK_ANIMS.get(battle.brain.current_attack().get("family", &""), &"attack_1")
	_play(_boss, anim, Art.duration(&"boss", anim) / _windup_total)


func _on_attack_resolved(_attack_id: StringName, targets: Array, outcome: Battle.Outcome) -> void:
	if outcome == Battle.Outcome.HIT:
		for i: int in targets:
			if battle.party[i].is_alive():
				_play(_party_sprites[i], &"hurt")
	match outcome:
		Battle.Outcome.DODGED: _flash("DODGED  x%d" % roundi(battle.empower_multiplier), DODGE_ZONE)
		Battle.Outcome.PARRIED: _flash("PARRIED  x%d" % roundi(battle.empower_multiplier), PARRY_ZONE)
		_: _flash("HIT", WINDUP_FILL)


func _on_defense_whiffed() -> void:
	_flash("MISSED TIMING", Color(0.8, 0.8, 0.8))


func _on_ended(state: Battle.State) -> void:
	var key := Controls.label(&"restart", device)
	if state == Battle.State.LOST:
		_banner.text = "DEFEATED\nPress %s to try again" % key
	elif fight_index + 1 < Tuning.ENEMIES.size():
		_banner.text = "VICTORY\nPress %s for the next fight" % key
	else:
		_banner.text = "ALL FIGHTS CLEARED\nPress %s to start over" % key
	_banner.visible = true


## Plays a one-shot animation; idle resumes when it ends (see _on_sprite_done).
func _play(s: AnimatedSprite2D, anim: StringName, speed: float = 1.0) -> void:
	s.play(anim, speed)


func _on_sprite_done(s: AnimatedSprite2D, alive: Callable) -> void:
	if s.animation != &"death" and alive.call():
		s.play(&"idle")


func _flash(text: String, color: Color) -> void:
	_flash_label.text = text
	_flash_label.add_theme_color_override("font_color", color)
	_flash_left = FLASH_TIME


# --- drawing ---------------------------------------------------------------

func _refresh(delta: float) -> void:
	var targets := battle.brain.current_targets()
	for i in battle.party.size():
		var m := battle.party[i]
		_outlines[i].visible = targets.has(i) and m.is_alive()
		_bodies[i].color = PARTY_COLORS[i] if m.is_alive() else DEAD_COLOR
		_hp_bars[i].max_value = m.max_hp
		_hp_bars[i].value = m.hp
		_hp_labels[i].text = "%s  %d / %d" % [m.display_name, m.hp, m.max_hp]
		for a in m.abilities.size():
			var ab := m.abilities[a]
			var box: ColorRect = _ability_boxes[i][a]
			box.color = ABILITY_READY if m.can_cast(a) else ABILITY_BG
			var fill: ColorRect = _cooldown_fills[i][a]
			var frac := m.cooldowns[a] / ab.cooldown if ab.cooldown > 0.0 else 0.0
			fill.size = Vector2(ABILITY_SIZE.x, ABILITY_SIZE.y * clampf(frac, 0.0, 1.0))
			var cast: ProgressBar = _cast_bars[i][a]
			cast.visible = m.casting_index == a
			if cast.visible:
				cast.value = 1.0 - m.cast_remaining / ab.cast_time

	var held := _held_member() if device == Controls.PAD else -1
	for i in _hold_labels.size():
		_hold_labels[i].text = "SELECTED" if held == i else ""

	for i in battle.party.size():
		if not battle.party[i].is_alive() and _party_sprites[i].animation != &"death":
			_party_sprites[i].play(&"death")
	if not battle.enemy.is_alive():
		if _boss.animation != &"death":
			_boss.play(&"death")

	_enemy_body.color = ENEMY_COLORS.get(battle.enemy.display_name, ENEMY_COLOR) if battle.enemy.is_alive() else DEAD_COLOR
	_enemy_hp.max_value = battle.enemy.max_hp
	_enemy_hp.value = battle.enemy.hp
	_enemy_hp_label.text = "%s  %d / %d" % [battle.enemy.display_name, battle.enemy.hp, battle.enemy.max_hp]

	var brain := battle.brain
	var tti := brain.time_to_impact()
	var running := battle.state == Battle.State.RUNNING
	var winding := tti != INF and running
	var attack := brain.current_attack()
	var family: StringName = attack.get("family", &"swipe")
	var w := WINDUP_SIZE.x
	_dodge_zone.visible = winding
	_parry_zone.visible = winding
	_windup_fill.visible = running
	if winding:
		_windup_fill.color = ATTACK_COLORS[family]
		_windup_fill.size.x = w * clampf(1.0 - tti / _windup_total, 0.0, 1.0)
		var dw := w * minf(Tuning.DODGE_WINDOW / _windup_total, 1.0)
		var pw := w * minf(Tuning.PARRY_WINDOW / _windup_total, 1.0)
		_dodge_zone.position.x = WINDUP_POS.x + w - dw
		_dodge_zone.size.x = dw
		_parry_zone.position.x = WINDUP_POS.x + w - pw
		_parry_zone.size.x = pw
		_attack_label.text = ATTACK_NAMES[family]
		_attack_label.add_theme_color_override("font_color", ATTACK_COLORS[family])
		var tags: Array[String] = []
		if attack.has("defense"):
			tags.append(DEFENSE_TAGS[attack.defense])
		if attack.has("interrupt"):
			tags.append("INTERRUPT: deal %d more" % battle.interrupt_remaining())
		_tag_label.text = "   ".join(tags)
	elif running:
		# resting: the bar drains to show how long until the next attack
		var kind := brain.rest_kind()
		var rest_color: Color = {&"lull": LULL_COLOR, &"stagger": STAGGER_COLOR, &"phase": PHASE_COLOR}.get(kind, REST_COLOR)
		_windup_fill.color = rest_color
		_windup_fill.size.x = w * clampf(brain.rest_remaining() / maxf(brain.rest_total(), Tuning.EPS), 0.0, 1.0)
		_attack_label.text = {&"lull": "LULL  plan your next moves", &"stagger": "STAGGERED  punish it",
			&"phase": "IT CHANGES ITS STANCE"}.get(kind, "recovering")
		_attack_label.add_theme_color_override("font_color", rest_color)
		_tag_label.text = ""
	else:
		_attack_label.text = ""
		_tag_label.text = ""
	_next_label.text = ("Next: " + ATTACK_NAMES[brain.next_attack().family]) if running else ""

	for f: StringName in _glyphs:
		(_glyphs[f] as ColorRect).visible = winding and family == f
	_swipe_shape.visible = winding and family == &"swipe"
	_slam_shape.visible = winding and family == &"slam"
	var hit_no := String(brain.current_attack_id()).get_slice("_", 1).to_int()
	for k in _flurry_shapes.size():
		_flurry_shapes[k].visible = winding and family == &"flurry"
		_flurry_shapes[k].color = ATTACK_COLORS[&"flurry"] if k < hit_no else REST_COLOR

	_empower_label.visible = battle.empower_multiplier > 1.0 and running
	_empower_label.text = "EMPOWERED  x%d next damage  (%.1fs)" % [roundi(battle.empower_multiplier), battle.empower_remaining]

	if _flash_left > 0.0:
		_flash_left -= delta
		_flash_label.modulate.a = clampf(_flash_left / FLASH_TIME, 0.0, 1.0)
	else:
		_flash_label.modulate.a = 0.0


## Rewrites every button prompt for the device in use and the current bindings.
func _refresh_prompts() -> void:
	var members := Tuning.PARTY
	for i in _ability_labels.size():
		for a in _ability_labels[i].size():
			var l: Label = _ability_labels[i][a]
			l.text = "[%s]\n%s" % [Controls.ability_label(i, a, device), members[i].abilities[a].name]
	_hint_label.text = "%s: dodge   %s: parry   %s: pause" % [
		Controls.label(&"dodge", device), Controls.label(&"parry", device), Controls.label(&"pause", device)]
	if battle and battle.state != Battle.State.RUNNING:
		_on_ended(battle.state)




func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := _rect(Vector2.ZERO, Vector2(1280, 720), BG_COLOR)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)

	var members := Tuning.PARTY
	for i in members.size():
		var pos := PARTY_POS[i]
		_outlines.append(_rect(pos - Vector2(6, 6), PARTY_SIZE + Vector2(12, 12), TARGET_COLOR))
		_bodies.append(_rect(pos, PARTY_SIZE, PARTY_COLORS[i]))
		_hp_labels.append(_label(pos + Vector2(12, 8), ""))
		_hp_bars.append(_bar(pos + Vector2(12, 40), Vector2(PARTY_SIZE.x - 24, 18), HP_FILL))
		var boxes: Array = []
		var fills: Array = []
		var casts: Array = []
		var labels: Array = []
		for a in members[i].abilities.size():
			var bpos := pos + Vector2(12 + a * (ABILITY_SIZE.x + 10), 80)
			boxes.append(_rect(bpos, ABILITY_SIZE, ABILITY_BG))
			fills.append(_rect(bpos, ABILITY_SIZE, COOLDOWN_COLOR))
			labels.append(_label(bpos + Vector2(8, 6), ""))
			var cast := _bar(bpos + Vector2(6, ABILITY_SIZE.y - 18), Vector2(ABILITY_SIZE.x - 12, 12), CAST_FILL)
			cast.max_value = 1.0
			cast.step = 0.0
			casts.append(cast)
		_ability_boxes.append(boxes)
		_cooldown_fills.append(fills)
		_cast_bars.append(casts)
		_ability_labels.append(labels)
		var hold := _label(pos + Vector2(PARTY_SIZE.x - 120, 8), "")
		hold.add_theme_color_override("font_color", TARGET_COLOR)
		_hold_labels.append(hold)

	_enemy_body = _rect(ENEMY_POS, ENEMY_SIZE, ENEMY_COLOR)

	for i in members.size():
		var s := Art.sprite(PARTY_ART[i])
		s.position = PARTY_SPRITE_POS[i]
		s.modulate = PARTY_TINT[i]
		var m := i
		s.animation_finished.connect(func() -> void: _on_sprite_done(s, func() -> bool: return battle.party[m].is_alive()))
		add_child(s)
		_party_sprites.append(s)
	_boss = Art.sprite(&"boss")
	_boss.position = ENEMY_SPRITE_POS
	_boss.animation_finished.connect(func() -> void: _on_sprite_done(_boss, func() -> bool: return battle.enemy.is_alive()))
	add_child(_boss)
	_enemy_hp_label = _label(ENEMY_POS + Vector2(12, 8), "")
	_enemy_hp = _bar(ENEMY_POS + Vector2(12, 40), Vector2(ENEMY_SIZE.x - 24, 18), HP_FILL)

	_rect(WINDUP_POS, WINDUP_SIZE, WINDUP_BG)
	_windup_fill = _rect(WINDUP_POS, WINDUP_SIZE, WINDUP_FILL)
	_dodge_zone = _rect(WINDUP_POS, WINDUP_SIZE, DODGE_ZONE)
	_parry_zone = _rect(WINDUP_POS, WINDUP_SIZE, PARRY_ZONE)
	_attack_label = _label(WINDUP_POS + Vector2(0, -30), "")
	_next_label = _label(WINDUP_POS + Vector2(0, 32), "")
	_next_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))

	# attack shapes drawn on the enemy while it winds up
	var centre := ENEMY_POS + ENEMY_SIZE / 2.0 + Vector2(0, 30)
	_swipe_shape = _rect(centre - Vector2(10, 90), Vector2(20, 180), ATTACK_COLORS[&"swipe"])
	_swipe_shape.pivot_offset = Vector2(10, 90)
	_swipe_shape.rotation_degrees = 40.0
	for k in 3:
		_flurry_shapes.append(_rect(centre + Vector2(-110 + k * 80, -30), Vector2(60, 60), ATTACK_COLORS[&"flurry"]))
	_slam_shape = _rect(Vector2(ENEMY_POS.x + 20, centre.y + 40), Vector2(ENEMY_SIZE.x - 40, 40), ATTACK_COLORS[&"slam"])
	# placeholder shapes for the other families, until real art arrives
	_glyphs[&"spear"] = _rect(centre - Vector2(6, 110), Vector2(12, 220), ATTACK_COLORS[&"spear"])
	_glyphs[&"curse"] = _rect(centre - Vector2(70, 70), Vector2(140, 140), ATTACK_COLORS[&"curse"])
	_glyphs[&"curse"].pivot_offset = Vector2(70, 70)
	_glyphs[&"curse"].rotation_degrees = 45.0
	_glyphs[&"lunge"] = _rect(centre - Vector2(150, 10), Vector2(300, 20), ATTACK_COLORS[&"lunge"])
	_glyphs[&"crush"] = _rect(centre - Vector2(90, 40), Vector2(180, 120), ATTACK_COLORS[&"crush"])
	_tag_label = _label(WINDUP_POS + Vector2(0, -62), "")
	_tag_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_tag_label.add_theme_font_size_override("font_size", 20)
	_fight_label = _label(Vector2(60, 8), "")
	_fight_label.add_theme_font_size_override("font_size", 22)
	_intro_label = _label(Vector2(60, 42), "")
	_intro_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
	# see-through, so the boss's own wind-up shows beneath them
	for shape: ColorRect in [_swipe_shape, _slam_shape] + _flurry_shapes + _glyphs.values():
		shape.modulate.a = SHAPE_ALPHA

	_empower_label = _label(Vector2(470, 70), "")
	_empower_label.add_theme_color_override("font_color", EMPOWER_COLOR)
	_empower_label.add_theme_font_size_override("font_size", 22)

	_flash_label = _label(Vector2(520, 320), "")
	_flash_label.add_theme_font_size_override("font_size", 36)
	_banner = _label(Vector2(440, 560), "")
	_banner.add_theme_font_size_override("font_size", 40)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label = _label(Vector2(800, 660), "")


func _rect(pos: Vector2, size_px: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size_px
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _label(pos: Vector2, text: String) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = text
	add_child(l)
	return l


func _bar(pos: Vector2, size_px: Vector2, fill_color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	b.add_theme_stylebox_override("fill", fill)
	b.position = pos
	b.size = size_px
	b.show_percentage = false
	add_child(b)
	return b
