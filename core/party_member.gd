class_name PartyMember
extends Combatant
## A party member's casting and cooldown state.

var abilities: Array[Ability] = []
var cooldowns: Array[float] = []   # seconds remaining, one per ability
var casting_index: int = -1        # -1 when idle
var cast_remaining: float = 0.0


func _init(p_name: String, p_max_hp: int) -> void:
	super(p_name, p_max_hp)


static func from_dict(d: Dictionary) -> PartyMember:
	var m := PartyMember.new(d.name, d.max_hp)
	for ad: Dictionary in d.abilities:
		m.abilities.append(Ability.from_dict(ad))
		m.cooldowns.append(0.0)
	return m


func is_casting() -> bool:
	return casting_index != -1


## Alive, idle, index valid and cooldown finished.
func can_cast(index: int) -> bool:
	return is_alive() and not is_casting() \
		and index >= 0 and index < abilities.size() \
		and cooldowns[index] <= 0.0


func start_cast(index: int) -> bool:
	if not can_cast(index):
		return false
	casting_index = index
	cast_remaining = abilities[index].cast_time
	return true


## Returns the ability whose cast finished this tick, else null.
## Cooldowns keep counting down while another ability is cast; a cooldown
## starts when its cast finishes.
func tick(delta: float) -> Ability:
	for i in cooldowns.size():
		if cooldowns[i] > 0.0:
			cooldowns[i] -= delta
			if cooldowns[i] <= Tuning.EPS:
				cooldowns[i] = 0.0
	if not is_casting():
		return null
	if not is_alive():
		_stop_cast()
		return null
	cast_remaining -= delta
	if cast_remaining > Tuning.EPS:
		return null
	var finished := abilities[casting_index]
	cooldowns[casting_index] = finished.cooldown
	_stop_cast()
	return finished


func _stop_cast() -> void:
	casting_index = -1
	cast_remaining = 0.0
