extends GutTest
## The 2.5D test room: the 2D room keeps running the game and the 3D views
## follow it. The room is stepped by hand, one 60 fps frame at a time.

const T := preload("res://action/action_tuning.gd")
const DT := 1.0 / 60.0

var room: Room3D
var sim: ActionRoom
var p: ActionPlayer


func before_all() -> void:
	Controls.config_path = "user://test_controls.cfg"


func after_all() -> void:
	Controls.config_path = "user://controls.cfg"


func before_each() -> void:
	room = preload("res://action3d/test_room_3d.tscn").instantiate()
	add_child_autofree(room)
	room.set_process(false)
	sim = room.sim
	sim.use_device_input = false
	sim.set_physics_process(false)
	p = sim.player
	await wait_physics_frames(2)
	_run(20)


func after_each() -> void:
	room.get_tree().paused = false


func _run(n: int, setup: Callable = Callable()) -> void:
	for i in n:
		p.clear_input()
		if setup.is_valid():
			setup.call(i)
		sim.step(DT)
		room.sync(DT)


func _clear_husks() -> void:
	for h in sim.husks():
		h.free()
	room.sync(DT)


func test_floor_is_at_height_zero() -> void:
	assert_almost_eq(Room3D.to3d(Vector2(0, ActionRoom.FLOOR_Y)).y, 0.0, 0.0001)
	assert_almost_eq(Room3D.to3d(Vector2(640, ActionRoom.FLOOR_Y - 64)).x, 10.0, 0.0001)
	assert_almost_eq(Room3D.to3d(Vector2(640, ActionRoom.FLOOR_Y - 64)).y, 1.0, 0.0001)


func test_2d_drawing_is_hidden_but_the_hud_stays() -> void:
	assert_false(sim.visible, "the 2D room is not drawn")
	assert_true(room.view_3d)
	assert_true(sim._hud.is_visible_in_tree(), "HUD is reused from the 2D room")


func test_player_model_follows_the_player_on_the_play_line() -> void:
	_run(30, func(_i: int) -> void: p.in_move = 1.0)
	var v := room.player_view()
	var want := Room3D.to3d(p.global_position)
	assert_almost_eq(v.global_position.x, want.x, 0.001)
	assert_almost_eq(v.global_position.y, want.y, 0.001)
	assert_eq(v.global_position.z, 0.0, "movement stays on the side-view line")
	assert_eq(v.current, &"run")


func test_soldier_model_has_every_animation_the_view_plays() -> void:
	var v := room.player_view()
	assert_not_null(v.anim, "the model came with its animations")
	for a: StringName in [&"idle", &"run", &"jump", &"fall", &"attack_1", &"attack_2", &"attack_3", &"attack_up", &"attack_down", &"hurt", &"cast", &"dash", &"death"]:
		assert_true(v.anim.has_animation(a), str(a))
	assert_gt(v.meshes.size(), 0)


func test_every_swing_lands_its_blow_inside_the_hitbox_window() -> void:
	for a: StringName in PlayerView3D.BLOW_AT:
		var t := PlayerView3D.blow_shown_at(a)
		assert_between(t, T.ATTACK_ACTIVE_START, T.ATTACK_ACTIVE_END, str(a))


func test_falling_plays_the_fall_pose() -> void:
	p.global_position = Vector2(400, 300)
	_run(12)
	assert_gt(p.velocity.y, 0.0)
	assert_eq(room.player_view().current, &"fall")


func test_dash_clip_fits_the_dash() -> void:
	p.clear_input()
	p.in_dash_pressed = true
	sim.step(DT)
	room.sync(DT)
	var v := room.player_view()
	assert_eq(v.current, &"dash")
	assert_almost_eq(v.anim.speed_scale * T.DASH_TIME, v.length_of(&"dash"), 0.001, "the whole dash clip plays during the dash")


func test_soldier_model_stands_about_as_tall_as_planned() -> void:
	var v := room.player_view()
	var top := -INF
	var bottom := INF
	for mi in v.meshes:
		var box: AABB = mi.global_transform * mi.get_aabb()
		top = maxf(top, box.end.y)
		bottom = minf(bottom, box.position.y)
	var height := top - bottom
	assert_between(height, 1.2, 1.7, "about 1.4 m, like the placeholder it replaces")


func test_model_turns_to_face_the_way_the_player_faces() -> void:
	_run(20, func(_i: int) -> void: p.in_move = 1.0)
	assert_gt(room.player_view().model.rotation.y, 0.5)
	_run(20, func(_i: int) -> void: p.in_move = -1.0)
	assert_lt(room.player_view().model.rotation.y, -0.5)


func test_jump_plays_the_air_animation() -> void:
	p.clear_input()
	p.in_jump_pressed = true
	p.in_jump_held = true
	sim.step(DT)
	room.sync(DT)
	_run(5, func(_i: int) -> void: p.in_jump_held = true)
	assert_false(p.is_on_floor())
	assert_eq(room.player_view().current, &"jump")
	assert_gt(room.player_view().global_position.y, 0.3)


func test_attack_plays_a_swing_and_shows_the_slash() -> void:
	_clear_husks()
	p.clear_input()
	p.in_attack_pressed = true
	sim.step(DT)
	room.sync(DT)
	_run(3)
	var v := room.player_view()
	assert_eq(v.current, PlayerView3D.SWING_ANIMS[0])
	assert_true(v.slash_visible(), "slash arc shows while the swing is live")
	_run(30)
	assert_false(v.slash_visible())


func test_every_dummy_and_husk_has_a_view() -> void:
	assert_eq(room.view_count(), sim.dummies().size() + sim.husks().size())
	for h in sim.husks():
		assert_true(room.view_of(h) is HuskView3D)
	for d in sim.dummies():
		assert_true(room.view_of(d) is DummyView3D)


func test_a_killed_husk_loses_its_view_after_it_fades() -> void:
	var h: ActionHusk = sim.husks()[0]
	var v := room.view_of(h)
	h.take_hit({"damage": 9999, "knockback": Vector2.ZERO})
	_run(2)
	assert_eq((v as HuskView3D).current, &"Death_C_Skeletons")
	_run(int(T.HUSK_DEATH_FADE * 60.0) + 10)
	await wait_physics_frames(1)
	room.sync(DT)
	assert_null(room.view_of(h))


func test_husk_windup_glows() -> void:
	var h: ActionHusk = sim.husks()[0]
	p.global_position = h.global_position + Vector2(-120, 0)
	p.god_mode = true
	var saw := false
	for i in 120:
		_run(1)
		if h.state == ActionHusk.State.WINDUP and h.state_left < T.HUSK_WINDUP * 0.5:
			var v := room.view_of(h) as HuskView3D
			assert_gt(v.overlay().a, 0.3)
			assert_eq(v.current, HuskView3D.LUNGE_ANIM)
			saw = true
			break
	assert_true(saw, "the husk wound up")


func test_spell_gets_a_glowing_view_that_goes_away() -> void:
	_clear_husks()
	p.infinite_mana = true
	var before := room.view_count()
	p.clear_input()
	p.in_spell_pressed = true
	sim.step(DT)
	room.sync(DT)
	assert_eq(room.view_count(), before + 1)
	var s: ActionSpell = sim.spells()[0]
	assert_true(room.view_of(s) is SpellView3D)
	_run(int(T.SPELL_LIFETIME * 60.0) + 5)
	await wait_physics_frames(1)
	room.sync(DT)
	assert_eq(room.view_count(), before)


func test_hits_make_3d_sparks_and_numbers() -> void:
	_clear_husks()
	p.global_position = Vector2(540, ActionRoom.FLOOR_Y)
	p.facing = 1
	_run(3)
	var before := room.fx.live_count()
	p.clear_input()
	p.in_attack_pressed = true
	sim.step(DT)
	room.sync(DT)
	_run(10)
	assert_gt(room.fx.live_count(), before + 1, "a spark burst and a damage number")
	assert_gt(sim.dummies()[0].total, 0)


func test_v_switches_to_the_2d_view_and_back() -> void:
	room.set_view_3d(false)
	assert_true(sim.visible)
	assert_false(room.world.visible)
	assert_false(room.player_view().visible)
	room.set_view_3d(true)
	assert_false(sim.visible)
	assert_true(room.world.visible)


func test_camera_keeps_inside_the_room() -> void:
	p.global_position = Vector2(40, ActionRoom.FLOOR_Y)
	_run(120)
	var cam := room.camera.global_position
	var half_h := Room3D.CAMERA_DISTANCE * tan(deg_to_rad(Room3D.CAMERA_FOV) / 2.0)
	assert_gt(cam.x, 0.0)
	assert_gt(cam.x - half_h, 0.0, "left wall is the left edge of the view")
	assert_gt(cam.z, 5.0, "camera is in front of the play line")


func test_hit_stop_freezes_animation() -> void:
	sim.freeze_left = 0.2
	room.sync(DT)
	assert_eq(room.player_view().anim.speed_scale, 0.0)
	sim.freeze_left = 0.0
	room.sync(DT)
	assert_gt(room.player_view().anim.speed_scale, 0.0)


func test_scenery_matches_the_2d_room() -> void:
	assert_gt(room.world.torch_count(), 3)
	var platforms := room.world.find_children("Platform*", "MeshInstance3D", false, false)
	assert_eq(platforms.size(), ActionRoom.PLATFORMS.size())
