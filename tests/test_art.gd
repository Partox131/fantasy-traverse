extends GutTest
## Placeholder art: every sheet loads and the fight drives the right animations.

const PARTY_ANIMS: Array[StringName] = [&"idle", &"attack_1", &"attack_2", &"attack_3", &"hurt", &"block", &"dodge", &"death"]
const BOSS_ANIMS: Array[StringName] = [&"idle", &"appear", &"attack_1", &"attack_2", &"attack_3", &"shout", &"hit", &"death"]

var scene: BattleScene


func before_all() -> void:
	Controls.config_path = "user://test_controls.cfg"


func after_all() -> void:
	Controls.config_path = "user://controls.cfg"


func before_each() -> void:
	scene = preload("res://ui/battle_scene.tscn").instantiate()
	add_child_autofree(scene)


func _press(action: StringName) -> void:
	var ev := InputEventAction.new(); ev.action = action; ev.pressed = true
	scene._unhandled_input(ev)


func _assert_anims(character: StringName, names: Array[StringName]) -> void:
	var sf := Art.frames(character)
	for a in names:
		assert_true(sf.has_animation(a), "%s has %s" % [character, a])
		assert_gt(sf.get_frame_count(a), 0, "%s %s has frames" % [character, a])
		for f in sf.get_frame_count(a):
			assert_not_null(sf.get_frame_texture(a, f), "%s %s frame %d" % [character, a, f])


func test_knight_has_every_animation_the_fight_uses() -> void:
	_assert_anims(&"knight", PARTY_ANIMS)


func test_soldier_has_every_animation_the_knight_has_plus_run_and_dash() -> void:
	var names: Array[StringName] = PARTY_ANIMS.duplicate()
	names.append_array([&"jump", &"fall", &"run", &"dash"])
	_assert_anims(&"soldier", names)


func test_soldier_sheets_match_the_knight_layout() -> void:
	var knight: Dictionary = Art.CHARACTERS[&"knight"]
	var soldier: Dictionary = Art.CHARACTERS[&"soldier"]
	assert_eq(soldier.frame_size, knight.frame_size)
	assert_eq(soldier.fps, knight.fps)
	for a: StringName in [&"idle", &"attack_1", &"attack_2", &"attack_3", &"hurt", &"block", &"death", &"jump", &"fall"]:
		assert_eq(Art.frames(&"soldier").get_frame_count(a), Art.frames(&"knight").get_frame_count(a), str(a))


func test_boss_has_every_animation_the_fight_uses() -> void:
	_assert_anims(&"boss", BOSS_ANIMS)


func test_frames_stay_inside_their_sheets() -> void:
	for character: StringName in Art.CHARACTERS:
		var sf := Art.frames(character)
		for a in sf.get_animation_names():
			for f in sf.get_frame_count(a):
				var at: AtlasTexture = sf.get_frame_texture(a, f)
				var sheet := Rect2(Vector2.ZERO, at.atlas.get_size())
				assert_true(sheet.encloses(at.region), "%s %s frame %d" % [character, a, f])


func test_casting_swings_the_matching_attack() -> void:
	_press(&"blade_2")
	assert_eq(scene._party_sprites[0].animation, &"attack_2")
	assert_eq(scene._party_sprites[1].animation, &"idle")


func test_every_attack_family_has_a_boss_animation() -> void:
	for e: Dictionary in Tuning.ENEMIES:
		var patterns: Array = [e.pattern]
		for ph: Dictionary in e.get("phases", []):
			patterns.append(ph.pattern)
		for pattern: Array in patterns:
			for a: Dictionary in pattern:
				assert_true(BattleScene.ATTACK_ANIMS.has(a.family), "%s %s" % [e.name, a.family])
				assert_true(BOSS_ANIMS.has(BattleScene.ATTACK_ANIMS.get(a.family, &"")), str(a.family))


func test_boss_winds_up_with_the_attack_it_telegraphs() -> void:
	var seen: Array = []
	scene.battle.attack_telegraphed.connect(func(_id: StringName, _t: Array, _tti: float) -> void:
		var family: StringName = scene.battle.brain.current_attack().family
		seen.append(family)
		assert_eq(scene._boss.animation, BattleScene.ATTACK_ANIMS[family], str(family)))
	for i in 200: scene.battle.tick(0.05)
	assert_true(seen.has(&"swipe") and seen.has(&"flurry") and seen.has(&"slam"), str(seen))


func test_a_landed_hit_plays_hurt_on_its_target() -> void:
	scene._on_attack_resolved(&"swipe", [1], Battle.Outcome.HIT)
	assert_eq(scene._party_sprites[1].animation, &"hurt")
	assert_eq(scene._party_sprites[0].animation, &"idle")


func test_a_secured_parry_raises_the_shield() -> void:
	for i in 19: scene.battle.tick(0.05)          # just inside the swipe's parry window
	var target: int = scene.battle.brain.current_targets()[0]
	_press(&"parry")
	assert_eq(scene._party_sprites[target].animation, &"block")


func test_the_fallen_play_death() -> void:
	scene.battle.party[0].take_damage(1000)
	scene.battle.enemy.take_damage(1000)
	scene._refresh(0.0)
	assert_eq(scene._party_sprites[0].animation, &"death")
	assert_eq(scene._boss.animation, &"death")
