class_name EnemyBrain
extends RefCounted
## Steps through the enemy's attack pattern and picks targets.

signal telegraphed(attack_id: StringName, targets: Array, time_to_impact: float)
signal feinted(attack_id: StringName)
signal interrupted(attack_id: StringName)
signal phase_changed(phase_name: String)

var _pattern: Array
var _party_size: int
var _next_index: int = 0           # pattern index of the next attack to start
var _current: Dictionary = {}      # the attack winding up, {} while resting
var _targets: Array = []
var _windup: float = 0.0
var _rest: float = 0.0
var _rotation: int = 0             # where the next SINGLE target search starts
var _last_target: int = -1
var _lull: bool = false            # resting after the last attack of the loop
var _phases: Array = []            # [{below, name, pattern}], highest threshold first
var _phase: int = 0                # how many phases have begun
var _pending_pattern: Array = []   # next phase's pattern, starts after the current attack
var _pending_name: String = ""
var _rest_kind: StringName = &"rest"   # rest, lull, stagger or phase
var _rest_total: float = 0.0


func _init(pattern: Array, party_size: int, phases: Array = []) -> void:
	_pattern = pattern
	_party_size = party_size
	_phases = phases


## Called with the enemy's HP fraction whenever it changes. Crossing a phase
## threshold queues the new pattern: it starts after a pause, once the current
## attack has resolved.
func update_health(fraction: float) -> void:
	while _phase < _phases.size() and fraction < float(_phases[_phase].below):
		_pending_pattern = _phases[_phase].pattern
		_pending_name = _phases[_phase].get("name", "")
		_phase += 1
	if not _pending_pattern.is_empty() and _current.is_empty():
		_begin_phase()


## Cancels the attack winding up and staggers the enemy. False if none was.
func interrupt() -> bool:
	if _current.is_empty():
		return false
	var id := StringName(_current.id)
	_end_attack()
	_set_rest(Tuning.STAGGER_TIME, &"stagger")
	interrupted.emit(id)
	return true


## The attack winding up, or {} while resting. Read-only.
func current_attack() -> Dictionary:
	return _current


## Returns {} normally, or {"id", "damage", "targets"} on the tick an attack lands.
func tick(delta: float, alive: Array[bool]) -> Dictionary:
	if _current.is_empty():
		_maybe_begin_phase()
	if _current.is_empty() and _rest <= Tuning.EPS:
		_start_next(alive)
	if _current.is_empty():
		_rest -= delta
		if _rest <= Tuning.EPS:
			_rest = 0.0
		return {}
	_windup -= delta
	if _current.has("feint_at") and _windup <= float(_current.feint_at) + Tuning.EPS:
		var id := StringName(_current.id)
		_finish_attack()
		feinted.emit(id)
		return {}
	if _windup > Tuning.EPS:
		return {}
	var hit := {"id": StringName(_current.id), "damage": int(_current.damage), "targets": _targets.duplicate(),
		"defense": String(_current.get("defense", ""))}
	_finish_attack()
	return hit


## Ends the current attack and starts the rest that follows it.
func _finish_attack() -> void:
	var loop_done := _next_index == 0
	var rest_after := float(_current.rest_after)
	_end_attack()
	if loop_done:
		_set_rest(rest_after + Tuning.LOOP_LULL, &"lull")
	else:
		_set_rest(rest_after, &"rest")
	# a queued phase begins on the next tick, after this attack has resolved


func _end_attack() -> void:
	_current = {}
	_targets = []
	_windup = 0.0


func _set_rest(seconds: float, kind: StringName) -> void:
	_rest = seconds
	_rest_total = seconds
	_rest_kind = kind
	_lull = kind == &"lull"


func _maybe_begin_phase() -> void:
	if not _pending_pattern.is_empty():
		_begin_phase()


func _begin_phase() -> void:
	_pattern = _pending_pattern
	_pending_pattern = []
	_next_index = 0
	_set_rest(maxf(_rest, Tuning.PHASE_SHIFT_TIME), &"phase")
	phase_changed.emit(_pending_name)


func time_to_impact() -> float:
	return INF if _current.is_empty() else _windup


func current_attack_id() -> StringName:
	return &"" if _current.is_empty() else StringName(_current.id)


## Seconds of rest left; 0 while an attack winds up.
func rest_remaining() -> float:
	return _rest if _current.is_empty() else 0.0


## True while resting after the whole loop, the longest pause in the fight.
func in_lull() -> bool:
	return _lull and _current.is_empty()


## What kind of pause this is: rest, lull, stagger or phase.
func rest_kind() -> StringName:
	return _rest_kind


## Length of the current pause, for drawing how much of it is left.
func rest_total() -> float:
	return _rest_total


## How many phase changes have happened.
func phase() -> int:
	return _phase


## The attack that starts after the current one (or next, while resting).
func next_attack_id() -> StringName:
	return StringName(_pattern[_next_index].id)


## The attack that starts after the current one (or next, while resting).
func next_attack() -> Dictionary:
	return _pattern[_next_index]


## Party indices, ascending.
func current_targets() -> Array:
	return _targets.duplicate()


func _start_next(alive: Array[bool]) -> void:
	_current = _pattern[_next_index]
	_lull = false
	_rest_kind = &"rest"
	_next_index = (_next_index + 1) % _pattern.size()
	_windup = _current.telegraph
	_targets = _pick_targets(_current.target, alive)
	telegraphed.emit(StringName(_current.id), _targets.duplicate(), float(_current.telegraph))


func _pick_targets(rule: String, alive: Array[bool]) -> Array:
	match rule:
		"ALL":
			var all: Array = []
			for i in _party_size:
				if alive[i]:
					all.append(i)
			return all
		"SAME":
			if _last_target >= 0 and alive[_last_target]:
				return [_last_target]
			return _pick_single(alive)
		_:
			return _pick_single(alive)


func _pick_single(alive: Array[bool]) -> Array:
	for step in _party_size:
		var i := (_rotation + step) % _party_size
		if alive[i]:
			_rotation = (i + 1) % _party_size
			_last_target = i
			return [i]
	return []
