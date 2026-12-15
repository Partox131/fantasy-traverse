extends GutTest


func test_damage_clamps_at_zero() -> void:
	var c := Combatant.new("X", 100)
	c.take_damage(130)
	assert_eq(c.hp, 0)
	assert_false(c.is_alive())


func test_heal_clamps_at_max_and_skips_the_dead() -> void:
	var c := Combatant.new("X", 100)
	c.take_damage(10); c.heal(25)
	assert_eq(c.hp, 100)
	c.take_damage(100); c.heal(25)
	assert_eq(c.hp, 0)


func test_tuning_matches_the_plan() -> void:
	assert_eq(Tuning.PARTY.size(), 2)
	assert_eq(Tuning.PARTY[0].abilities.size(), 3)
	assert_eq(Tuning.ENEMY.max_hp, 500)
	assert_eq(Tuning.ENEMY.pattern.size(), 5)
	var a := Ability.from_dict(Tuning.PARTY[1].abilities[1])
	assert_eq(a.id, &"mend")
	assert_eq(a.kind, Ability.Kind.HEAL)
	assert_eq(a.amount, 25)
