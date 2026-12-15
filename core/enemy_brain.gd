class_name EnemyBrain
extends RefCounted
## Steps through the enemy's attack pattern and picks targets.

signal telegraphed(attack_id: StringName, targets: Array, time_to_impact: float)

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


func _init(pattern: Array, party_size: int) -> void:
	_pattern = pattern
	_party_size = party_size


## Returns {} normally, or {"id", "damage", "targets"} on the tick an attack lands.
func tick(delta: float, alive: Array[bool]) -> Dictionary:
	if _current.is_empty() and _rest <= Tuning.EPS:
		_start_next(alive)
	if _current.is_empty():
		_rest -= delta
		if _rest <= Tuning.EPS:
			_rest = 0.0
		return {}
	_windup -= delta
	if _windup > Tuning.EPS:
		return {}
	var hit := {"id": StringName(_current.id), "damage": int(_current.damage), "targets": _targets.duplicate()}
	_rest = _current.rest_after
	if _next_index == 0:              # the loop just finished
		_rest += Tuning.LOOP_LULL
		_lull = true
	_current = {}
	_targets = []
	_windup = 0.0
	return hit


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


## The attack that starts after the current one (or next, while resting).
func next_attack_id() -> StringName:
	return StringName(_pattern[_next_index].id)


## Party indices, ascending.
func current_targets() -> Array:
	return _targets.duplicate()


func _start_next(alive: Array[bool]) -> void:
	_current = _pattern[_next_index]
	_lull = false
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
