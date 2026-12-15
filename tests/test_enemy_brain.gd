extends GutTest

var b: EnemyBrain
var both: Array[bool] = [true, true]


func before_each() -> void:
	b = EnemyBrain.new(Tuning.ENEMY.pattern, 2)


func test_swipe_telegraphs_then_lands_on_member_0() -> void:
	watch_signals(b)
	assert_eq(b.tick(0.1, both), {})
	assert_signal_emitted_with_parameters(b, "telegraphed", [&"swipe", [0], 1.0])
	assert_almost_eq(b.time_to_impact(), 0.9, 0.001)
	var hit := {}
	for i in 9: hit = b.tick(0.1, both)          # ticks 2 to 10
	assert_eq(hit.id, &"swipe"); assert_eq(hit.damage, 15); assert_eq(hit.targets, [0])


func test_flurry_keeps_one_target_and_slam_hits_all() -> void:
	var hits := []
	for i in 200:
		var h := b.tick(0.05, both)
		if not h.is_empty(): hits.append(h)
		if hits.size() == 5: break
	assert_eq(hits[1].targets, [1])              # flurry_1: next in rotation
	assert_eq(hits[2].targets, [1]); assert_eq(hits[3].targets, [1])
	assert_eq(hits[4].id, &"slam"); assert_eq(hits[4].targets, [0, 1])


func test_dead_members_are_never_targeted() -> void:
	var only_sage: Array[bool] = [false, true]
	var h := {}
	while h.is_empty(): h = b.tick(0.05, only_sage)
	assert_eq(h.targets, [1])


func test_resting_reports_no_attack() -> void:
	for i in 10: b.tick(0.1, both)               # swipe has landed, 1.2 s rest begins
	assert_eq(b.current_attack_id(), &"")
	assert_eq(b.time_to_impact(), INF)
