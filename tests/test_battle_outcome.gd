extends GutTest

var bt: Battle


func before_each() -> void:
	bt = Battle.from_tuning()


func test_win_when_enemy_reaches_zero() -> void:
	watch_signals(bt); bt.enemy.take_damage(495)
	bt.command(0, 0)
	for i in 6: bt.tick(0.05)
	assert_eq(bt.state, Battle.State.WON)
	assert_signal_emit_count(bt, "ended", 1)


func test_lose_when_whole_party_is_dead() -> void:
	bt.party[1].take_damage(70); bt.party[0].take_damage(90)
	for i in 20: bt.tick(0.05)                   # swipe, 15 damage, at 1.0 s
	assert_eq(bt.state, Battle.State.LOST)


func test_dead_member_and_finished_battle_ignore_input() -> void:   # Review Focus 2
	bt.party[0].take_damage(100)
	assert_false(bt.command(0, 0))
	bt.enemy.take_damage(500); bt.tick(0.05)
	assert_false(bt.command(1, 0))
	assert_false(bt.defend(Battle.Defense.DODGE))
	var hp := bt.party[1].hp
	for i in 100: bt.tick(0.05)
	assert_eq(bt.party[1].hp, hp)


func test_killing_blow_beats_same_tick_impact() -> void:            # Review Focus 3
	bt.party[1].take_damage(70); bt.party[0].take_damage(90)   # swipe would kill Blade
	bt.enemy.take_damage(490)
	for i in 14: bt.tick(0.05)                   # 0.7 s
	bt.command(0, 0)                             # Strike lands at 1.0 s, with the swipe
	for i in 6: bt.tick(0.05)
	assert_eq(bt.state, Battle.State.WON)
	assert_true(bt.party[0].is_alive())
