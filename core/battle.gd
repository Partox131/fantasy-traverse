class_name Battle
extends RefCounted
## Ties party, enemy and enemy brain together: commands, defence, outcome.
## Time advances only through tick().

enum State { RUNNING, WON, LOST }
enum Defense { DODGE, PARRY }
enum Outcome { HIT, DODGED, PARRIED }

signal attack_telegraphed(attack_id: StringName, targets: Array, time_to_impact: float)
signal attack_resolved(attack_id: StringName, targets: Array, outcome: Outcome)
signal ability_resolved(member_index: int, ability_id: StringName)
signal defense_whiffed()
signal ended(state: State)
signal empowered(multiplier: float)
signal enemy_damaged(amount: int)
signal party_damaged(member_index: int, amount: int)
## The attack landed although a defence was ready: the wrong one for this attack.
signal defense_ignored(kind: Defense)
signal attack_feinted(attack_id: StringName)
signal attack_interrupted(attack_id: StringName)
signal phase_changed(phase_name: String)

var party: Array[PartyMember] = []
var enemy: Combatant
var brain: EnemyBrain
var state: State = State.RUNNING
var defend_lockout: float = 0.0
var empower_multiplier: float = 1.0   # applies to the next damaging ability
var empower_remaining: float = 0.0

var _secured: bool = false         # the coming attack has been dodged or parried
var _secured_by: Defense = Defense.DODGE
var _windup_damage: int = 0        # dealt to the enemy since the current attack began


## A fresh party against Tuning.ENEMIES[enemy_index].
static func from_tuning(enemy_index: int = 0) -> Battle:
	var b := Battle.new()
	for d: Dictionary in Tuning.PARTY:
		b.party.append(PartyMember.from_dict(d))
	var e: Dictionary = Tuning.ENEMIES[enemy_index]
	b.enemy = Combatant.new(e.name, e.max_hp)
	b.brain = EnemyBrain.new(e.pattern, b.party.size(), e.get("phases", []))
	b.brain.telegraphed.connect(b._on_telegraphed)
	b.brain.feinted.connect(func(id: StringName) -> void: b.attack_feinted.emit(id))
	b.brain.interrupted.connect(func(id: StringName) -> void: b.attack_interrupted.emit(id))
	b.brain.phase_changed.connect(func(n: String) -> void: b.phase_changed.emit(n))
	return b


## Damage still needed to interrupt the attack winding up; -1 if it can't be.
func interrupt_remaining() -> int:
	var a := brain.current_attack()
	if not a.has("interrupt"):
		return -1
	return maxi(int(a.interrupt) - _windup_damage, 0)


func command(member_index: int, ability_index: int) -> bool:
	if state != State.RUNNING:
		return false
	if member_index < 0 or member_index >= party.size():
		return false
	return party[member_index].start_cast(ability_index)


## True only when the press secured the coming attack. A press outside its
## window is a whiff and locks defending for WHIFF_LOCKOUT seconds.
func defend(kind: Defense) -> bool:
	if state != State.RUNNING or defend_lockout > 0.0 or _secured:
		return false
	var window := Tuning.DODGE_WINDOW if kind == Defense.DODGE else Tuning.PARRY_WINDOW
	if brain.time_to_impact() <= window + Tuning.EPS:
		_secured = true
		_secured_by = kind
		return true
	defend_lockout = Tuning.WHIFF_LOCKOUT
	defense_whiffed.emit()
	return false


func tick(delta: float) -> void:
	if state != State.RUNNING:
		return
	delta = minf(delta, Tuning.MAX_TICK)

	if defend_lockout > 0.0:
		defend_lockout -= delta
		if defend_lockout <= Tuning.EPS:
			defend_lockout = 0.0

	if empower_remaining > 0.0:
		empower_remaining -= delta
		if empower_remaining <= Tuning.EPS:
			_clear_empower()

	for i in party.size():
		var finished := party[i].tick(delta)
		if finished != null:
			_resolve_ability(i, finished)
	if not enemy.is_alive():
		_end(State.WON)
		return

	var hit := brain.tick(delta, _alive_mask())
	if not hit.is_empty():
		_resolve_hit(hit)
	if not enemy.is_alive():          # a parry counter can finish the fight
		_end(State.WON)
	elif not _alive_mask().has(true):
		_end(State.LOST)


func _resolve_ability(member_index: int, ability: Ability) -> void:
	match ability.kind:
		Ability.Kind.DAMAGE:
			_damage_enemy(roundi(ability.amount * empower_multiplier))
			_clear_empower()
		Ability.Kind.HEAL:
			var target := _most_hurt_ally()
			if target >= 0:
				party[target].heal(ability.amount)
	ability_resolved.emit(member_index, ability.id)


## Living ally with the lowest hp / max_hp; ties go to the lowest index.
func _most_hurt_ally() -> int:
	var best := -1
	var best_ratio := INF
	for i in party.size():
		var m := party[i]
		if not m.is_alive():
			continue
		var ratio := float(m.hp) / float(m.max_hp)
		if ratio < best_ratio:
			best = i
			best_ratio = ratio
	return best


func _damage_enemy(amount: int) -> void:
	enemy.take_damage(amount)
	_windup_damage += amount
	enemy_damaged.emit(amount)
	brain.update_health(float(enemy.hp) / float(enemy.max_hp))
	if enemy.is_alive() and interrupt_remaining() == 0:
		brain.interrupt()


func _resolve_hit(hit: Dictionary) -> void:
	var outcome := Outcome.HIT
	if _secured:
		outcome = Outcome.PARRIED if _secured_by == Defense.PARRY else Outcome.DODGED
		var allowed: String = hit.get("defense", "")
		if (allowed == "DODGE_ONLY" and _secured_by != Defense.DODGE) \
				or (allowed == "PARRY_ONLY" and _secured_by != Defense.PARRY):
			outcome = Outcome.HIT
			defense_ignored.emit(_secured_by)
	match outcome:
		Outcome.HIT:
			for i: int in hit.targets:
				party[i].take_damage(hit.damage)
				party_damaged.emit(i, hit.damage)
		Outcome.DODGED:
			_empower(Tuning.DODGE_EMPOWER)
		Outcome.PARRIED:
			_damage_enemy(Tuning.PARRY_COUNTER_DAMAGE)
			for i: int in hit.targets:
				party[i].heal(Tuning.PARRY_HEAL)
			_empower(Tuning.PARRY_EMPOWER)
	_secured = false
	attack_resolved.emit(hit.id, hit.targets, outcome)


## A new empower replaces a weaker one and refreshes the timer.
func _empower(multiplier: float) -> void:
	empower_multiplier = maxf(empower_multiplier, multiplier)
	empower_remaining = Tuning.EMPOWER_DURATION
	empowered.emit(empower_multiplier)


func _clear_empower() -> void:
	empower_multiplier = 1.0
	empower_remaining = 0.0


func _on_telegraphed(attack_id: StringName, targets: Array, time_to_impact: float) -> void:
	_secured = false
	_windup_damage = 0
	attack_telegraphed.emit(attack_id, targets, time_to_impact)


func _alive_mask() -> Array[bool]:
	var mask: Array[bool] = []
	for m in party:
		mask.append(m.is_alive())
	return mask


func _end(final_state: State) -> void:
	state = final_state
	ended.emit(final_state)
