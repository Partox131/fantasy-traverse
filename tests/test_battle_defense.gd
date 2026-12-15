extends GutTest

var bt: Battle


func before_each() -> void:
	bt = Battle.from_tuning()


func _run(seconds: float) -> void:
	for i in int(round(seconds / 0.05)): bt.tick(0.05)


func test_ability_damages_enemy() -> void:
	assert_true(bt.command(0, 0)); _run(0.3)
	assert_eq(bt.enemy.hp, 490)


func test_mend_heals_most_hurt_ally() -> void:
	bt.party[0].take_damage(50)
	bt.command(1, 1); _run(1.0)                  # swipe lands on Blade at 1.0 s too
	assert_eq(bt.party[0].hp, 100 - 50 - 15 + 25)


func test_undefended_swipe_hits() -> void:
	watch_signals(bt); _run(1.0)
	assert_eq(bt.party[0].hp, 85)
	assert_signal_emitted_with_parameters(bt, "attack_resolved", [&"swipe", [0], Battle.Outcome.HIT])


func test_dodge_in_window_negates() -> void:
	_run(0.75)                                   # 0.25 s to impact
	assert_true(bt.defend(Battle.Defense.DODGE)); _run(0.25)
	assert_eq(bt.party[0].hp, 100)


func test_parry_in_window_counters() -> void:
	_run(0.9)                                    # 0.10 s to impact
	assert_true(bt.defend(Battle.Defense.PARRY)); _run(0.1)
	assert_eq(bt.party[0].hp, 100)
	assert_eq(bt.enemy.hp, 480)


func test_parry_too_early_whiffs_and_locks() -> void:    # Review Focus 1
	watch_signals(bt); _run(0.75)                # 0.25 s: inside dodge, outside parry
	assert_false(bt.defend(Battle.Defense.PARRY))
	assert_signal_emitted(bt, "defense_whiffed")
	assert_false(bt.defend(Battle.Defense.DODGE))   # locked for 0.5 s
	_run(0.25)
	assert_eq(bt.party[0].hp, 85)


func test_success_leaves_no_lockout_for_flurry() -> void:
	_run(0.75); bt.defend(Battle.Defense.DODGE); _run(0.25)
	assert_eq(bt.defend_lockout, 0.0)


func test_lag_spike_is_clamped() -> void:                # Review Focus 4
	bt.tick(1.0)
	assert_eq(bt.party[0].hp, 100)
	assert_almost_eq(bt.brain.time_to_impact(), 0.9, 0.001)


func test_one_press_covers_slam_on_both() -> void:
	# reach slam: defend nothing until its telegraph, then dodge inside the window
	while bt.brain.current_attack_id() != &"slam": bt.tick(0.05)
	var hp0 := bt.party[0].hp; var hp1 := bt.party[1].hp
	while bt.brain.time_to_impact() > 0.25: bt.tick(0.05)
	assert_true(bt.defend(Battle.Defense.DODGE)); _run(0.3)
	assert_eq(bt.party[0].hp, hp0); assert_eq(bt.party[1].hp, hp1)
