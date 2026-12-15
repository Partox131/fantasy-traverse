extends GutTest

var m: PartyMember


func before_each() -> void:
	m = PartyMember.from_dict(Tuning.PARTY[0])   # Blade


func test_cast_finishes_after_cast_time() -> void:
	assert_true(m.start_cast(0))                 # Strike, 0.3 s
	assert_null(m.tick(0.29))
	assert_eq(m.tick(0.02).id, &"strike")
	assert_eq(m.casting_index, -1)
	assert_almost_eq(m.cooldowns[0], 1.5, 0.001)


func test_cannot_cast_while_casting_or_cooling() -> void:
	m.start_cast(1)
	assert_false(m.start_cast(0))                # busy
	m.tick(1.0)
	assert_false(m.can_cast(1))                  # cooling
	assert_true(m.can_cast(0))


func test_cooldown_expires() -> void:
	m.start_cast(0); m.tick(0.3); m.tick(1.5)
	assert_true(m.can_cast(0))


func test_dead_member_cannot_cast_and_drops_its_cast() -> void:
	m.start_cast(2); m.take_damage(100)
	assert_null(m.tick(2.0))
	assert_false(m.can_cast(0))


func test_bad_index_is_rejected() -> void:
	assert_false(m.start_cast(3))
	assert_false(m.start_cast(-1))
