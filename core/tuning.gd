class_name Tuning
## Every gameplay number. All are first guesses, to be tuned in playtests.

const DODGE_WINDOW: float = 0.30
const PARRY_WINDOW: float = 0.12
const PARRY_COUNTER_DAMAGE: int = 20
const WHIFF_LOCKOUT: float = 0.5
const MAX_TICK: float = 0.1
const EPS: float = 0.0001

## Extra rest after the last attack of the enemy's loop: breathing room to plan.
const LOOP_LULL: float = 3.0

## Defence feeds offence: a successful dodge or parry multiplies the party's
## next damaging ability, if it lands within EMPOWER_DURATION seconds.
## A parry also heals each member it protected.
const DODGE_EMPOWER: float = 2.0
const PARRY_EMPOWER: float = 3.0
const PARRY_HEAL: int = 10
const EMPOWER_DURATION: float = 5.0

const PARTY: Array[Dictionary] = [
	{
		"name": "Blade",
		"max_hp": 100,
		"abilities": [
			{"id": &"strike", "name": "Strike", "kind": "DAMAGE", "amount": 10, "cast_time": 0.3, "cooldown": 1.5},
			{"id": &"cleave", "name": "Cleave", "kind": "DAMAGE", "amount": 28, "cast_time": 1.0, "cooldown": 6.0},
			{"id": &"execute", "name": "Execute", "kind": "DAMAGE", "amount": 45, "cast_time": 1.5, "cooldown": 12.0},
		],
	},
	{
		"name": "Sage",
		"max_hp": 70,
		"abilities": [
			{"id": &"bolt", "name": "Bolt", "kind": "DAMAGE", "amount": 15, "cast_time": 0.8, "cooldown": 3.0},
			{"id": &"mend", "name": "Mend", "kind": "HEAL", "amount": 25, "cast_time": 1.0, "cooldown": 8.0},
			{"id": &"storm", "name": "Storm", "kind": "DAMAGE", "amount": 40, "cast_time": 2.0, "cooldown": 10.0},
		],
	},
]

const ENEMY: Dictionary = {
	"name": "Warden",
	"max_hp": 500,
	"pattern": [
		{"id": &"swipe", "telegraph": 1.0, "damage": 15, "target": "SINGLE", "rest_after": 1.2},
		{"id": &"flurry_1", "telegraph": 0.8, "damage": 8, "target": "SINGLE", "rest_after": 0.0},
		{"id": &"flurry_2", "telegraph": 0.4, "damage": 8, "target": "SAME", "rest_after": 0.0},
		{"id": &"flurry_3", "telegraph": 0.4, "damage": 8, "target": "SAME", "rest_after": 1.2},
		{"id": &"slam", "telegraph": 1.6, "damage": 30, "target": "ALL", "rest_after": 1.5},
	],
}
