extends GutTest

var scene: BattleScene


func before_each() -> void:
	scene = preload("res://ui/battle_scene.tscn").instantiate()
	add_child_autofree(scene)


func _press(action: StringName) -> void:
	var ev := InputEventAction.new(); ev.action = action; ev.pressed = true
	scene._unhandled_input(ev)


func test_all_actions_exist() -> void:
	for a: StringName in [&"blade_1", &"blade_2", &"blade_3", &"sage_1", &"sage_2", &"sage_3", &"dodge", &"parry", &"restart"]:
		assert_true(InputMap.has_action(a), str(a))


func test_keys_command_the_right_member() -> void:
	_press(&"blade_2"); _press(&"sage_1")
	assert_eq(scene.battle.party[0].casting_index, 1)
	assert_eq(scene.battle.party[1].casting_index, 0)


func test_ability_and_defence_in_one_frame_both_count() -> void:   # Review Focus 5
	for i in 15: scene.battle.tick(0.05)         # 0.25 s before the swipe lands
	_press(&"blade_1"); _press(&"dodge")
	assert_eq(scene.battle.party[0].casting_index, 0)
	for i in 5: scene.battle.tick(0.05)
	assert_eq(scene.battle.party[0].hp, 100)


func test_restart_only_after_the_end() -> void:
	var first := scene.battle
	_press(&"restart")
	assert_same(scene.battle, first)
	scene.battle.enemy.take_damage(500); scene.battle.tick(0.05)
	_press(&"restart")
	assert_not_same(scene.battle, first)
