class_name Ability
extends RefCounted
## One ability's data.

enum Kind { DAMAGE, HEAL }

var id: StringName
var display_name: String
var kind: Kind
var amount: int
var cast_time: float
var cooldown: float


static func from_dict(d: Dictionary) -> Ability:
	var a := Ability.new()
	a.id = StringName(d.id)
	a.display_name = d.name
	a.kind = Kind.HEAL if d.kind == "HEAL" else Kind.DAMAGE
	a.amount = d.amount
	a.cast_time = d.cast_time
	a.cooldown = d.cooldown
	return a
