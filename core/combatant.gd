class_name Combatant
extends RefCounted
## HP, damage and healing.

var display_name: String
var max_hp: int
var hp: int


func _init(p_name: String, p_max_hp: int) -> void:
	display_name = p_name
	max_hp = p_max_hp
	hp = p_max_hp


func take_damage(amount: int) -> void:
	hp = maxi(hp - amount, 0)


## The dead cannot be healed.
func heal(amount: int) -> void:
	if is_alive():
		hp = mini(hp + amount, max_hp)


func is_alive() -> bool:
	return hp > 0
