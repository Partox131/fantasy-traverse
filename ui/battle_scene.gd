class_name BattleScene
extends Control
## The one-fight prototype: placeholder shapes, HUD and input mapping.
## All gameplay rules live in core/; this only draws and forwards input.

const MEMBER_ACTIONS: Array = [
	[&"blade_1", &"blade_2", &"blade_3"],
	[&"sage_1", &"sage_2", &"sage_3"],
]
const MEMBER_KEYS: Array = [["Q", "W", "E"], ["A", "S", "D"]]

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
const FLASH_TIME := 0.8

const PARTY_POS: Array[Vector2] = [Vector2(60, 110), Vector2(60, 390)]
const PARTY_SIZE := Vector2(380, 240)
const ENEMY_POS := Vector2(800, 200)
const ENEMY_SIZE := Vector2(360, 300)
const WINDUP_POS := Vector2(800, 130)
const WINDUP_SIZE := Vector2(360, 28)
const ABILITY_SIZE := Vector2(112, 90)

var battle: Battle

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
var _flash_label: Label
var _banner: Label
var _flash_left: float = 0.0
var _windup_total: float = 1.0


func _ready() -> void:
	_build()
	_new_battle()


func _process(delta: float) -> void:
	battle.tick(delta)
	_refresh(delta)


func _unhandled_input(event: InputEvent) -> void:
	var handled := false
	for m in MEMBER_ACTIONS.size():
		for a in MEMBER_ACTIONS[m].size():
			if event.is_action_pressed(MEMBER_ACTIONS[m][a]):
				battle.command(m, a)
				handled = true
	if event.is_action_pressed(&"dodge"):
		battle.defend(Battle.Defense.DODGE)
		handled = true
	if event.is_action_pressed(&"parry"):
		battle.defend(Battle.Defense.PARRY)
		handled = true
	if event.is_action_pressed(&"restart"):
		if battle.state != Battle.State.RUNNING:
			_new_battle()
		handled = true
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()


func _new_battle() -> void:
	battle = Battle.from_tuning()
	battle.attack_telegraphed.connect(_on_attack_telegraphed)
	battle.attack_resolved.connect(_on_attack_resolved)
	battle.defense_whiffed.connect(_on_defense_whiffed)
	battle.ended.connect(_on_ended)
	_banner.visible = false
	_flash_left = 0.0
	_flash_label.text = ""
	_refresh(0.0)


func _on_attack_telegraphed(_attack_id: StringName, _targets: Array, time_to_impact: float) -> void:
	_windup_total = maxf(time_to_impact, Tuning.EPS)


func _on_attack_resolved(_attack_id: StringName, _targets: Array, outcome: Battle.Outcome) -> void:
	match outcome:
		Battle.Outcome.DODGED: _flash("DODGED", DODGE_ZONE)
		Battle.Outcome.PARRIED: _flash("PARRIED", PARRY_ZONE)
		_: _flash("HIT", WINDUP_FILL)


func _on_defense_whiffed() -> void:
	_flash("MISSED TIMING", Color(0.8, 0.8, 0.8))


func _on_ended(state: Battle.State) -> void:
	_banner.text = ("VICTORY" if state == Battle.State.WON else "DEFEATED") + "\nPress R to restart"
	_banner.visible = true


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

	_enemy_body.color = ENEMY_COLOR if battle.enemy.is_alive() else DEAD_COLOR
	_enemy_hp.max_value = battle.enemy.max_hp
	_enemy_hp.value = battle.enemy.hp
	_enemy_hp_label.text = "%s  %d / %d" % [battle.enemy.display_name, battle.enemy.hp, battle.enemy.max_hp]

	var tti := battle.brain.time_to_impact()
	var winding := tti != INF and battle.state == Battle.State.RUNNING
	_windup_fill.visible = winding
	_dodge_zone.visible = winding
	_parry_zone.visible = winding
	_attack_label.text = String(battle.brain.current_attack_id()).to_upper() if winding else ""
	if winding:
		var w := WINDUP_SIZE.x
		_windup_fill.size.x = w * clampf(1.0 - tti / _windup_total, 0.0, 1.0)
		var dw := w * minf(Tuning.DODGE_WINDOW / _windup_total, 1.0)
		var pw := w * minf(Tuning.PARRY_WINDOW / _windup_total, 1.0)
		_dodge_zone.position.x = WINDUP_POS.x + w - dw
		_dodge_zone.size.x = dw
		_parry_zone.position.x = WINDUP_POS.x + w - pw
		_parry_zone.size.x = pw

	if _flash_left > 0.0:
		_flash_left -= delta
		_flash_label.modulate.a = clampf(_flash_left / FLASH_TIME, 0.0, 1.0)
	else:
		_flash_label.modulate.a = 0.0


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
		for a in members[i].abilities.size():
			var bpos := pos + Vector2(12 + a * (ABILITY_SIZE.x + 10), 80)
			boxes.append(_rect(bpos, ABILITY_SIZE, ABILITY_BG))
			fills.append(_rect(bpos, ABILITY_SIZE, COOLDOWN_COLOR))
			_label(bpos + Vector2(8, 6), "[%s]\n%s" % [MEMBER_KEYS[i][a], members[i].abilities[a].name])
			var cast := _bar(bpos + Vector2(6, ABILITY_SIZE.y - 18), Vector2(ABILITY_SIZE.x - 12, 12), CAST_FILL)
			cast.max_value = 1.0
			cast.step = 0.0
			casts.append(cast)
		_ability_boxes.append(boxes)
		_cooldown_fills.append(fills)
		_cast_bars.append(casts)

	_enemy_body = _rect(ENEMY_POS, ENEMY_SIZE, ENEMY_COLOR)
	_enemy_hp_label = _label(ENEMY_POS + Vector2(12, 8), "")
	_enemy_hp = _bar(ENEMY_POS + Vector2(12, 40), Vector2(ENEMY_SIZE.x - 24, 18), HP_FILL)

	_rect(WINDUP_POS, WINDUP_SIZE, WINDUP_BG)
	_windup_fill = _rect(WINDUP_POS, WINDUP_SIZE, WINDUP_FILL)
	_dodge_zone = _rect(WINDUP_POS, WINDUP_SIZE, DODGE_ZONE)
	_parry_zone = _rect(WINDUP_POS, WINDUP_SIZE, PARRY_ZONE)
	_attack_label = _label(WINDUP_POS + Vector2(0, -30), "")

	_flash_label = _label(Vector2(520, 320), "")
	_flash_label.add_theme_font_size_override("font_size", 36)
	_banner = _label(Vector2(440, 560), "")
	_banner.add_theme_font_size_override("font_size", 40)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(Vector2(800, 660), "Space: dodge   J: parry   R: restart")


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
