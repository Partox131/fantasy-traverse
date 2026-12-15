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

var party: Array[PartyMember] = []
var enemy: Combatant
var brain: EnemyBrain
var state: State = State.RUNNING
var defend_lockout: float = 0.0
var empower_multiplier: float = 1.0   # applies to the next damaging ability
var empower_remaining: float = 0.0

var _secured: bool = false         # the coming attack has been dodged or parried
var _secured_by: Defense = Defense.DODGE


static func from_tuning() -> Battle:
	var b := Battle.new()
	for d: Dictionary in Tuning.PARTY:
		b.party.append(PartyMember.from_dict(d))
	b.enemy = Combatant.new(Tuning.ENEMY.name, Tuning.ENEMY.max_hp)
	b.brain = EnemyBrain.new(Tuning.ENEMY.pattern, b.party.size())
	b.brain.telegraphed.connect(b._on_telegraphed)
	return b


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
			enemy.take_damage(roundi(ability.amount * empower_multiplier))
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


func _resolve_hit(hit: Dictionary) -> void:
	var outcome := Outcome.HIT
	if _secured:
		outcome = Outcome.PARRIED if _secured_by == Defense.PARRY else Outcome.DODGED
	match outcome:
		Outcome.HIT:
			for i: int in hit.targets:
				party[i].take_damage(hit.damage)
		Outcome.DODGED:
			_empower(Tuning.DODGE_EMPOWER)
		Outcome.PARRIED:
			enemy.take_damage(Tuning.PARRY_COUNTER_DAMAGE)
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
	attack_telegraphed.emit(attack_id, targets, time_to_impact)


func _alive_mask() -> Array[bool]:
	var mask: Array[bool] = []
	for m in party:
		mask.append(m.is_alive())
	return mask


func _end(final_state: State) -> void:
	state = final_state
	ended.emit(final_state)
