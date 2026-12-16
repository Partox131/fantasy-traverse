extends GutTest
## The action test room: movement, melee, pogo, spell, the husk, hit-stop,
## the debug panel and the room's controls. The room is stepped by hand, one
## 60 fps frame at a time, with the player's input set directly.

const T := preload("res://action/action_tuning.gd")
const DT := 1.0 / 60.0

var room: ActionRoom
var p: ActionPlayer


func before_all() -> void:
	Controls.config_path = "user://test_controls.cfg"


func after_all() -> void:
	Controls.config_path = "user://controls.cfg"


func before_each() -> void:
	room = preload("res://action/test_room.tscn").instantiate()
	add_child_autofree(room)
	room.use_device_input = false
	room.set_physics_process(false)
	p = room.player
	await wait_physics_frames(2)      # let the physics server register the walls
	_run(20)                          # settle on the floor


func after_each() -> void:
	room.get_tree().paused = false


## Advances the room n frames. Presses only last the frame they are set in.
func _run(n: int, setup: Callable = Callable()) -> void:
	for i in n:
		p.clear_input()
		if setup.is_valid():
			setup.call(i)
		room.step(DT)


func _press(field: String) -> void:
	p.clear_input()
	p.set(field, true)
	room.step(DT)


func _clear_husks() -> void:
	for h in room.husks():
		h.free()


func _stand_by_dummy() -> void:
	p.global_position = Vector2(540, ActionRoom.FLOOR_Y)
	p.facing = 1
	_run(5)


# --- movement ---------------------------------------------------------------------

func test_player_stands_on_the_floor() -> void:
	assert_true(p.is_on_floor())
	assert_almost_eq(p.global_position.y, ActionRoom.FLOOR_Y, 1.0)


func test_running_reaches_full_speed_and_turns() -> void:
	_run(20, func(_i: int) -> void: p.in_move = 1.0)
	assert_almost_eq(p.velocity.x, T.RUN_SPEED, 1.0)
	assert_eq(p.facing, 1)
	_run(20, func(_i: int) -> void: p.in_move = -1.0)
	assert_almost_eq(p.velocity.x, -T.RUN_SPEED, 1.0)
	assert_eq(p.facing, -1)


func _measure_jump(hold_frames: int) -> float:
	var start := p.global_position.y
	var top := start
	for i in 60:
		p.clear_input()
		p.in_jump_pressed = i == 0
		p.in_jump_held = i < hold_frames
		room.step(DT)
		top = minf(top, p.global_position.y)
	return start - top


func test_holding_jump_goes_higher_than_tapping() -> void:
	var held := _measure_jump(60)
	_run(30)
	var tapped := _measure_jump(2)
	assert_between(held, 150.0, 200.0, "full jump")
	assert_lt(tapped, held * 0.5, "a tap is a short hop")
	assert_gt(tapped, 10.0)


func test_coyote_time_allows_a_late_jump() -> void:
	p.global_position = Vector2(300, 200)   # mid-air, as if just off a ledge
	p.coyote_left = T.COYOTE_TIME
	_run(3)
	_press("in_jump_pressed")
	assert_lt(p.velocity.y, -T.JUMP_VELOCITY * 0.9)


func test_late_press_off_a_ledge_is_the_double_jump() -> void:
	p.global_position = Vector2(300, 200)
	p.coyote_left = T.COYOTE_TIME
	_run(12)                      # past coyote time
	_press("in_jump_pressed")
	assert_eq(p.air_jumps, 0, "used the air jump, not a ground jump")
	p.double_jump_enabled = false
	p.air_jumps = T.AIR_JUMPS
	_run(1)
	_press("in_jump_pressed")
	assert_gt(p.velocity.y, -T.DOUBLE_JUMP_VELOCITY * 0.5, "no jump at all without it")


func test_a_jump_pressed_just_before_landing_still_happens() -> void:
	p.global_position = Vector2(300, ActionRoom.FLOOR_Y - 12.0)
	p.velocity = Vector2(0, 400)
	_press("in_jump_pressed")
	var jumped := false
	for i in 8:
		_run(1, func(_i: int) -> void: p.in_jump_held = true)
		jumped = jumped or p.velocity.y < -T.JUMP_VELOCITY * 0.8
	assert_true(jumped)


func _jump_into_air() -> void:
	_press("in_jump_pressed")
	_run(10, func(_i: int) -> void: p.in_jump_held = true)
	assert_false(p.is_on_floor())


func test_double_jump_once_in_the_air() -> void:
	_jump_into_air()
	_press("in_jump_pressed")
	assert_almost_eq(p.velocity.y, -T.DOUBLE_JUMP_VELOCITY + T.GRAVITY * DT, 60.0)
	assert_eq(p.air_jumps, 0)
	_run(5, func(_i: int) -> void: p.in_jump_held = true)
	_press("in_jump_pressed")
	assert_gt(p.velocity.y, -T.DOUBLE_JUMP_VELOCITY * 0.95, "no third jump")
	_run(120)
	assert_eq(p.air_jumps, T.AIR_JUMPS, "landing refills it")


func test_double_jump_can_be_switched_off() -> void:
	room._debug.set_toggle("Double jump", false)
	assert_false(p.double_jump_enabled)
	_jump_into_air()
	var vy := p.velocity.y
	_press("in_jump_pressed")
	assert_gt(p.velocity.y, vy, "still falling, no extra jump")
	room._debug.set_toggle("Double jump", true)


func test_dash_covers_ground_fast() -> void:
	var x := p.global_position.x
	_press("in_dash_pressed")
	_run(int(T.DASH_TIME / DT))
	assert_almost_eq(p.global_position.x - x, T.DASH_SPEED * T.DASH_TIME, 30.0)


func test_one_air_dash_until_landing() -> void:
	p.global_position = Vector2(300, 150)
	_run(1)
	_press("in_dash_pressed")
	assert_eq(p.state, ActionPlayer.State.DASH)
	_run(30)
	_press("in_dash_pressed")
	assert_ne(p.state, ActionPlayer.State.DASH, "second air dash refused")
	_run(90)                       # land
	assert_eq(p.air_dashes, T.AIR_DASHES)


# --- melee ------------------------------------------------------------------------

func _swing_and_finish() -> void:
	_press("in_attack_pressed")
	_run(int(T.ATTACK_TIME / DT) + 2)


func test_three_swing_combo_deals_the_combo_damage() -> void:
	_stand_by_dummy()
	var dummy: ActionDummy = room.dummies()[0]
	var dealt: Array = []
	for i in 3:
		var before := dummy.total
		_swing_and_finish()
		dealt.append(dummy.total - before)
		p.global_position.x = 540.0      # undo the recoil so every swing reaches
		_run(2)
	assert_eq(dealt, [T.COMBO[0].damage, T.COMBO[1].damage, T.COMBO[2].damage])


func test_an_attack_pressed_mid_swing_comes_out_next() -> void:
	_stand_by_dummy()
	_press("in_attack_pressed")
	while p.attack_left > 3.0 * DT:
		_run(1)
	_press("in_attack_pressed")          # a little early
	var started := false
	for i in 15:
		_run(1)
		if p.attack_time < 2.0 * DT and p.attack_left > 0.0:
			started = true
			break
	assert_true(started, "the early press came out once the swing ended")
	assert_eq(p.combo_index, 1)


func test_combo_restarts_after_a_pause() -> void:
	_stand_by_dummy()
	_swing_and_finish()
	_run(int(T.COMBO_WINDOW / DT) + 5)
	_press("in_attack_pressed")
	assert_eq(p.combo_index, 0)


func test_a_swing_hits_each_target_once() -> void:
	_stand_by_dummy()
	var dummy: ActionDummy = room.dummies()[0]
	_swing_and_finish()
	assert_eq(dummy.total, T.COMBO[0].damage)


func test_melee_hits_charge_mana() -> void:
	_stand_by_dummy()
	_swing_and_finish()
	assert_eq(p.mana, T.MANA_PER_HIT)


func test_down_attack_on_a_target_bounces_you_up() -> void:
	var hanging: ActionDummy = room.dummies().filter(func(d: ActionDummy) -> bool: return d.hanging)[0]
	p.global_position = hanging.global_position + Vector2(0, -20)
	p.velocity = Vector2.ZERO
	_run(1)                       # leave the floor first
	p.air_dashes = 0
	p.clear_input()
	p.in_down = true
	p.in_attack_pressed = true
	room.step(DT)
	var bounced := false
	for i in 10:
		_run(1, func(_i: int) -> void: p.in_down = true)
		bounced = bounced or p.velocity.y < -T.POGO_VELOCITY * 0.8
	assert_true(bounced, "pogo")
	assert_eq(p.air_dashes, T.AIR_DASHES, "pogo refunds the air dash")
	assert_eq(p.air_jumps, T.AIR_JUMPS, "and the double jump")
	assert_gt(hanging.total, 0)


func test_up_attack_reaches_above() -> void:
	_stand_by_dummy()
	p.clear_input()
	p.in_up = true
	p.in_attack_pressed = true
	room.step(DT)
	assert_eq(p.attack_aim, ActionPlayer.Aim.UP)
	assert_lt(p.attack_rect().end.y, p.hurt_rect().position.y + 20.0)


# --- spell ------------------------------------------------------------------------

func test_spell_needs_mana_and_spends_it() -> void:
	_press("in_spell_pressed")
	assert_eq(room.spells().size(), 0, "no mana, no spell")
	p.mana = T.SPELL_COST + 5
	_press("in_spell_pressed")
	assert_eq(room.spells().size(), 1)
	assert_eq(p.mana, 5)


func test_spell_damages_a_husk_in_its_path() -> void:
	_clear_husks()
	var h := room.spawn_husk(Vector2(700, ActionRoom.FLOOR_Y))
	h.state = ActionHusk.State.RECOVER
	h.state_left = 10.0
	p.mana = T.MANA_MAX
	p.facing = 1
	_press("in_spell_pressed")
	_run(40)
	assert_eq(h.hp, T.HUSK_HP - T.SPELL_DAMAGE)


# --- the husk and getting hurt ------------------------------------------------------

func test_husk_telegraphs_before_it_lunges() -> void:
	_clear_husks()
	var h := room.spawn_husk(Vector2(p.global_position.x + 300.0, ActionRoom.FLOOR_Y))
	p.god_mode = true
	var order: Array = []
	var windup_frames := 0
	for i in 180:
		_run(1)
		if order.is_empty() or order.back() != h.state:
			order.append(h.state)
		if h.state == ActionHusk.State.WINDUP:
			windup_frames += 1
		if h.state == ActionHusk.State.RECOVER:
			break
	var w := order.find(ActionHusk.State.WINDUP)
	var l := order.find(ActionHusk.State.LUNGE)
	assert_true(w >= 0 and l == w + 1, "windup then lunge: %s" % [order])
	assert_almost_eq(windup_frames * DT, T.HUSK_WINDUP, 2.0 * DT)


func test_touching_a_husk_hurts_once_then_you_blink() -> void:
	_clear_husks()
	var h := room.spawn_husk(p.global_position)
	h.state = ActionHusk.State.RECOVER
	h.state_left = 10.0
	_run(1)
	assert_eq(p.hp, T.PLAYER_HP - T.HUSK_CONTACT_DAMAGE)
	assert_gt(p.invulnerable_left, 0.0)
	h.global_position = p.global_position
	_run(10)
	assert_eq(p.hp, T.PLAYER_HP - T.HUSK_CONTACT_DAMAGE, "invulnerable right after a hit")


func test_god_mode_takes_no_damage() -> void:
	p.god_mode = true
	p.take_damage(3, 0.0)
	assert_eq(p.hp, T.PLAYER_HP)


func test_dying_respawns_you_at_the_start() -> void:
	p.global_position.x = 900.0
	p.hp = 1
	p.take_damage(1, 0.0)
	assert_eq(p.state, ActionPlayer.State.DEAD)
	_run(int(T.RESPAWN_DELAY / DT) + 30)
	assert_eq(p.hp, T.PLAYER_HP)
	assert_almost_eq(p.global_position.x, ActionRoom.PLAYER_SPAWN.x, 2.0)


func test_a_killed_husk_fades_and_leaves() -> void:
	_clear_husks()
	var h := room.spawn_husk(Vector2(900, ActionRoom.FLOOR_Y))
	h.take_hit({"damage": T.HUSK_HP, "knockback": Vector2.ZERO})
	assert_false(h.is_alive())
	assert_false(room.hittables().has(h))
	_run(int(T.HUSK_DEATH_FADE / DT) + 5)
	await wait_process_frames(1)
	assert_false(is_instance_valid(h))


# --- feel -------------------------------------------------------------------------

func test_a_landed_hit_freezes_the_room_for_a_beat() -> void:
	_stand_by_dummy()
	p.velocity = Vector2.ZERO
	_press("in_attack_pressed")
	for i in 6:
		if room.freeze_left > 0.0:
			break
		_run(1)
	assert_gt(room.freeze_left, 0.0)
	var dummy: ActionDummy = room.dummies()[0]
	var t := p.attack_time
	_run(1)
	assert_eq(p.attack_time, t, "nothing moves during hit-stop")
	assert_gt(room.shake, 0.0)
	assert_gt(room.fx.live_count(), 0, "sparks and a damage number")
	assert_gt(dummy.flash_left, 0.0)


func test_a_press_during_hit_stop_is_kept() -> void:
	room.freeze_left = 0.1
	_press("in_jump_pressed")
	_run(8)
	assert_lt(p.velocity.y, 0.0, "the jump happened once the freeze ended")


func test_slow_motion_slows_the_whole_game() -> void:
	room.slow_motion = true
	assert_eq(Engine.time_scale, T.SLOW_MOTION_SCALE)
	room.slow_motion = false
	assert_eq(Engine.time_scale, 1.0)


# --- room tools -------------------------------------------------------------------

func test_reset_room_brings_everything_back() -> void:
	_clear_husks()
	p.hp = 2
	p.global_position.x = 1500.0
	room.reset_room()
	await wait_process_frames(1)
	assert_eq(room.husks().size(), ActionRoom.HUSK_SPAWNS.size())
	assert_eq(p.hp, T.PLAYER_HP)
	assert_almost_eq(p.global_position.x, ActionRoom.PLAYER_SPAWN.x, 1.0)


func test_debug_panel_spawns_and_toggles() -> void:
	var before := room.husks().size()
	room.spawn_husk_near_player()
	assert_eq(room.husks().size(), before + 1)
	room._debug.set_toggle("God mode", true)
	room._debug.set_toggle("Show hitboxes", true)
	room._debug.set_toggle("Slow motion", true)
	room._debug.set_toggle("Infinite mana", true)
	assert_true(p.god_mode and room.show_hitboxes and room.slow_motion and p.infinite_mana)
	room._debug.set_toggle("Slow motion", false)
	_press("in_spell_pressed")
	assert_eq(room.spells().size(), 1, "infinite mana casts from empty")


func test_kill_all_enemies() -> void:
	room.spawn_husk_near_player()
	room.kill_all_enemies()
	for h in room._actors.get_children():
		if h is ActionHusk:
			assert_false(h.is_alive())


func test_debug_panel_freezes_the_player_while_open() -> void:
	room._debug.open()
	room.use_device_input = true
	Input.action_press(&"act_right")
	room.step(DT)
	Input.action_release(&"act_right")
	room.use_device_input = false
	assert_eq(p.in_move, 0.0)
	room._debug.close()


func test_action_controls_exist_with_defaults() -> void:
	for a: StringName in [&"act_left", &"act_right", &"act_up", &"act_down", &"act_jump", &"act_attack", &"act_dash", &"act_spell", &"act_debug"]:
		assert_true(InputMap.has_action(a), str(a))
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	assert_true(InputMap.event_is_action(space, &"act_jump"))
	for pair: Array in [[KEY_LEFT, &"act_left"], [KEY_RIGHT, &"act_right"], [KEY_UP, &"act_up"], [KEY_DOWN, &"act_down"]]:
		var k := InputEventKey.new()
		k.physical_keycode = pair[0]
		assert_true(InputMap.event_is_action(k, pair[1]), "arrow keys move and aim: %s" % pair[1])


func test_each_pause_menu_lists_only_its_own_controls() -> void:
	var ids := func(mode: String) -> Array:
		return Controls.actions_for(mode).map(func(a: Dictionary) -> StringName: return a.id)
	var action: Array = ids.call(Controls.MODE_ACTION)
	var battle: Array = ids.call(Controls.MODE_BATTLE)
	assert_true(action.has(&"act_jump") and action.has(&"pause"))
	assert_false(action.has(&"blade_1"))
	assert_true(battle.has(&"blade_1") and battle.has(&"pause"))
	assert_false(battle.has(&"act_jump"))
	assert_eq(room._pause_menu._rows.size(), action.size())


func test_the_game_starts_in_the_test_room() -> void:
	# on the 2.5D branch the game starts in the 3D view of this same room
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://action3d/test_room_3d.tscn")


# --- music ------------------------------------------------------------------------

func test_music_loads_a_file_beside_the_game_and_loops_from_the_start_point() -> void:
	var m := ActionMusic.new()
	autofree(m)
	var dirs: Array[String] = [ProjectSettings.globalize_path("res://tests/fixtures")]
	var s := m.load_track(dirs)
	assert_not_null(s, "found tests/fixtures/music.mp3")
	assert_true(s.loop)
	# the 3 s test tone is shorter than 1:54, so the loop point clamps inside it
	assert_almost_eq(s.loop_offset, s.get_length() - 1.0, 0.01)


func test_no_music_file_means_silence() -> void:
	var m := ActionMusic.new()
	autofree(m)
	var dirs: Array[String] = [ProjectSettings.globalize_path("res://tests")]
	assert_null(m.load_track(dirs))


func test_music_loops_from_1_54() -> void:
	assert_eq(T.MUSIC_LOOP_START, 114.0)
