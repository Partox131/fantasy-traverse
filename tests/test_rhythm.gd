extends GutTest
## Second build: breathing room after each enemy loop, a preview of the next
## attack, and defence that feeds offence.

var both: Array[bool] = [true, true]
var bt: Battle


func before_each() -> void:
	bt = Battle.from_tuning()


func _run(seconds: float) -> void:
	for i in int(round(seconds / 0.05)): bt.tick(0.05)


# --- lull and preview ----------------------------------------------------------

func test_lull_follows_the_full_loop() -> void:
	var b := EnemyBrain.new(Tuning.ENEMY.pattern, 2)
	var landed := 0
	while landed < 5:
		if not b.tick(0.05, both).is_empty(): landed += 1
	assert_true(b.in_lull())
	assert_almost_eq(b.rest_remaining(), 1.5 + Tuning.LOOP_LULL, 0.001)
	watch_signals(b)
	for i in int(round((1.5 + Tuning.LOOP_LULL) / 0.05)) - 1: b.tick(0.05, both)
	assert_signal_not_emitted(b, "telegraphed")
	b.tick(0.05, both); b.tick(0.05, both)
	assert_signal_emitted_with_parameters(b, "telegraphed", [&"swipe", [0], 1.0])
	assert_false(b.in_lull())


func test_rests_inside_the_loop_are_not_lulls() -> void:
	var b := EnemyBrain.new(Tuning.ENEMY.pattern, 2)
	while b.tick(0.05, both).is_empty(): pass   # swipe lands
	assert_false(b.in_lull())
	assert_almost_eq(b.rest_remaining(), 1.2, 0.001)


func test_next_attack_preview() -> void:
	var b := EnemyBrain.new(Tuning.ENEMY.pattern, 2)
	assert_eq(b.next_attack_id(), &"swipe")
	b.tick(0.05, both)                           # swipe winding up
	assert_eq(b.next_attack_id(), &"flurry_1")
	while b.current_attack_id() != &"slam": b.tick(0.05, both)
	assert_eq(b.next_attack_id(), &"swipe")


# --- defence feeds offence -------------------------------------------------------

func test_dodge_empowers_the_next_damage() -> void:
	watch_signals(bt)
	_run(0.75); bt.defend(Battle.Defense.DODGE); _run(0.25)
	assert_signal_emitted_with_parameters(bt, "empowered", [Tuning.DODGE_EMPOWER])
	assert_eq(bt.empower_multiplier, Tuning.DODGE_EMPOWER)
	bt.command(0, 0); _run(0.3)                  # Strike, 10 x 2
	assert_eq(bt.enemy.hp, 480)


func test_parry_empowers_more_and_heals_its_targets() -> void:
	bt.party[0].take_damage(30)
	_run(0.9); bt.defend(Battle.Defense.PARRY); _run(0.1)
	assert_eq(bt.enemy.hp, 500 - Tuning.PARRY_COUNTER_DAMAGE)
	assert_eq(bt.party[0].hp, 70 + Tuning.PARRY_HEAL)
	bt.command(0, 0); _run(0.3)                  # Strike, 10 x 3
	assert_eq(bt.enemy.hp, 480 - 30)


func test_empower_is_used_once() -> void:
	_run(0.75); bt.defend(Battle.Defense.DODGE); _run(0.25)
	bt.command(0, 0); bt.command(1, 0); _run(0.8)   # Strike lands first, then Bolt
	assert_eq(bt.enemy.hp, 500 - 20 - 15)
	assert_eq(bt.empower_multiplier, 1.0)


func test_empower_expires() -> void:
	_run(0.75); bt.defend(Battle.Defense.DODGE); _run(0.25)
	_run(Tuning.EMPOWER_DURATION)
	assert_eq(bt.empower_multiplier, 1.0)
	bt.command(0, 0); _run(0.3)
	assert_eq(bt.enemy.hp, 490)


func test_heals_are_not_boosted_and_keep_the_empower() -> void:
	bt.party[1].take_damage(40)
	_run(0.75); bt.defend(Battle.Defense.DODGE); _run(0.25)
	bt.command(1, 1); _run(1.0)                  # Mend, 25
	assert_eq(bt.party[1].hp, 30 + 25)
	assert_eq(bt.empower_multiplier, Tuning.DODGE_EMPOWER)
