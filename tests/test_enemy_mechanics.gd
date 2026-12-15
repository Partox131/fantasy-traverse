extends GutTest
## Mechanics the later fights add: dodge-only and parry-only attacks, feints,
## interruptible curses, boss phases and the fight list.

var both: Array[bool] = [true, true]


func _attack(extra: Dictionary) -> Dictionary:
	var a := {"id": &"test", "family": &"swipe", "telegraph": 1.0, "damage": 20, "target": "SINGLE", "rest_after": 1.0}
	a.merge(extra, true)
	return a


func _battle(pattern: Array, max_hp: int = 500, phases: Array = []) -> Battle:
	var b := Battle.new()
	for d: Dictionary in Tuning.PARTY:
		b.party.append(PartyMember.from_dict(d))
	b.enemy = Combatant.new("Test", max_hp)
	b.brain = EnemyBrain.new(pattern, b.party.size(), phases)
	b.brain.telegraphed.connect(b._on_telegraphed)
	b.brain.feinted.connect(func(id: StringName) -> void: b.attack_feinted.emit(id))
	b.brain.interrupted.connect(func(id: StringName) -> void: b.attack_interrupted.emit(id))
	b.brain.phase_changed.connect(func(n: String) -> void: b.phase_changed.emit(n))
	return b


func _run(b: Battle, seconds: float) -> void:
	for i in int(round(seconds / 0.05)): b.tick(0.05)


func test_dodge_only_attack_ignores_a_parry() -> void:
	var b := _battle([_attack({"defense": "DODGE_ONLY"})])
	watch_signals(b)
	_run(b, 0.95)
	assert_true(b.defend(Battle.Defense.PARRY))
	_run(b, 0.1)
	assert_eq(b.party[0].hp, 80)
	assert_signal_emitted(b, "defense_ignored")


func test_dodge_only_attack_can_be_dodged() -> void:
	var b := _battle([_attack({"defense": "DODGE_ONLY"})])
	_run(b, 0.8)
	b.defend(Battle.Defense.DODGE)
	_run(b, 0.3)
	assert_eq(b.party[0].hp, 100)
	assert_eq(b.empower_multiplier, Tuning.DODGE_EMPOWER)


func test_parry_only_attack_ignores_a_dodge() -> void:
	var b := _battle([_attack({"defense": "PARRY_ONLY"})])
	_run(b, 0.8)
	b.defend(Battle.Defense.DODGE)
	_run(b, 0.3)
	assert_eq(b.party[0].hp, 80)


func test_feint_never_lands_and_a_late_press_whiffs() -> void:
	var b := _battle([_attack({"feint_at": 0.4}), _attack({"id": &"real"})])
	watch_signals(b)
	_run(b, 0.65)                               # the feint is called off at 0.6 s
	assert_signal_emitted_with_parameters(b, "attack_feinted", [&"test"])
	assert_eq(b.brain.time_to_impact(), INF)
	assert_false(b.defend(Battle.Defense.DODGE))
	assert_gt(b.defend_lockout, 0.0)
	_run(b, 0.5)
	assert_eq(b.party[0].hp, 100)


func test_enough_damage_during_the_windup_interrupts() -> void:
	var b := _battle([_attack({"telegraph": 3.0, "target": "ALL", "interrupt": 45}), _attack({})])
	watch_signals(b)
	b.tick(0.05)
	assert_eq(b.interrupt_remaining(), 45)
	b.command(0, 2)                             # Execute: 45 damage after 1.5 s
	_run(b, 1.6)
	assert_signal_emitted_with_parameters(b, "attack_interrupted", [&"test"])
	assert_eq(b.brain.rest_kind(), &"stagger")
	_run(b, 1.5)
	assert_eq(b.party[0].hp, 100)
	assert_eq(b.party[1].hp, 70)


func test_too_little_damage_does_not_interrupt() -> void:
	var b := _battle([_attack({"telegraph": 3.0, "target": "ALL", "interrupt": 45})])
	b.tick(0.05)
	b.command(0, 0)                             # Strike: 10
	_run(b, 3.0)
	assert_eq(b.party[0].hp, 80)


func test_damage_before_the_windup_does_not_count() -> void:
	var rest_first := [_attack({"telegraph": 0.5, "rest_after": 2.0}), _attack({"id": &"curse", "telegraph": 3.0, "interrupt": 30})]
	var b := _battle(rest_first)
	_run(b, 0.6)                                # first attack lands, resting
	b._damage_enemy(40)
	_run(b, 2.0)                                # curse begins
	assert_eq(b.brain.current_attack_id(), &"curse")
	assert_eq(b.interrupt_remaining(), 30)


func test_boss_switches_pattern_below_threshold_after_a_pause() -> void:
	var phase2 := [_attack({"id": &"enraged"})]
	var opener := [_attack({"rest_after": 0.2}), _attack({})]
	var b := _battle(opener, 100, [{"below": 0.5, "name": "Enraged", "pattern": phase2}])
	watch_signals(b)
	_run(b, 1.05)                               # first attack lands; 0.2 s rest
	b._damage_enemy(60)
	assert_signal_emitted_with_parameters(b, "phase_changed", ["Enraged"])
	assert_eq(b.brain.rest_kind(), &"phase")
	assert_almost_eq(b.brain.rest_remaining(), Tuning.PHASE_SHIFT_TIME, 0.001)
	_run(b, Tuning.PHASE_SHIFT_TIME + 0.05)
	assert_eq(b.brain.current_attack_id(), &"enraged")


func test_phase_change_waits_for_the_attack_in_progress() -> void:
	var b := _battle([_attack({"id": &"first"})], 100, [{"below": 0.5, "pattern": [_attack({"id": &"second"})]}])
	b.tick(0.05)
	b._damage_enemy(60)
	assert_eq(b.brain.current_attack_id(), &"first")
	_run(b, 1.0)
	assert_eq(b.brain.rest_kind(), &"phase")


func test_every_fight_builds_and_its_attacks_are_valid() -> void:
	for i in Tuning.ENEMIES.size():
		var b := Battle.from_tuning(i)
		assert_eq(b.enemy.display_name, Tuning.ENEMIES[i].name)
		var patterns: Array = [Tuning.ENEMIES[i].pattern]
		for p: Dictionary in Tuning.ENEMIES[i].get("phases", []):
			patterns.append(p.pattern)
		for pattern: Array in patterns:
			for a: Dictionary in pattern:
				for key: String in ["id", "family", "telegraph", "damage", "target", "rest_after"]:
					assert_true(a.has(key), "%s missing %s" % [a.get("id"), key])
				if a.has("feint_at"):
					assert_gt(float(a.feint_at), Tuning.DODGE_WINDOW, "a feint must be called off before the dodge window")


func test_boss_fight_can_be_won() -> void:
	var b := Battle.from_tuning(Tuning.ENEMIES.size() - 1)
	b._damage_enemy(b.enemy.max_hp)
	b.tick(0.05)
	assert_eq(b.state, Battle.State.WON)
