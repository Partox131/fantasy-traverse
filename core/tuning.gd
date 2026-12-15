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
const EMPOWER_DURATION: float = 4.0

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

## Rest the enemy takes when a curse is interrupted: a free window to punish.
const STAGGER_TIME: float = 2.5
## Pause when a boss changes phase, so the shift reads before the new pattern.
const PHASE_SHIFT_TIME: float = 2.0
## Hit-stop: the fight freezes this long when a hit lands this hard (feel only).
const HITSTOP_TIME: float = 0.07
const HITSTOP_MIN_DAMAGE: int = 25

## Attack keys: id, family (how it looks), telegraph, damage, target (SINGLE,
## SAME, ALL), rest_after. Optional: defense ("DODGE_ONLY" or "PARRY_ONLY"; the
## other defence still counts as a hit), interrupt (damage the party must deal
## during the wind-up to cancel it and stagger the enemy), feint_at (seconds
## before impact when the attack is called off: it never lands).
const ENEMY: Dictionary = WARDEN

const WARDEN: Dictionary = {
	"name": "Warden",
	"intro": "Learn its loop: swipe, flurry, slam, then a lull.",
	"max_hp": 500,
	"pattern": [
		{"id": &"swipe", "family": &"swipe", "telegraph": 1.0, "damage": 15, "target": "SINGLE", "rest_after": 1.2},
		{"id": &"flurry_1", "family": &"flurry", "telegraph": 0.8, "damage": 8, "target": "SINGLE", "rest_after": 0.0},
		{"id": &"flurry_2", "family": &"flurry", "telegraph": 0.4, "damage": 8, "target": "SAME", "rest_after": 0.0},
		{"id": &"flurry_3", "family": &"flurry", "telegraph": 0.4, "damage": 8, "target": "SAME", "rest_after": 1.2},
		{"id": &"slam", "family": &"slam", "telegraph": 1.6, "damage": 30, "target": "ALL", "rest_after": 1.5},
	],
}

const HEXER: Dictionary = {
	"name": "Hexer",
	"intro": "Spears can only be dodged. Burst it down during a curse to break it.",
	"max_hp": 800,
	"pattern": [
		{"id": &"spear_1", "family": &"spear", "telegraph": 1.0, "damage": 28, "target": "SINGLE", "rest_after": 1.0, "defense": "DODGE_ONLY"},
		{"id": &"spear_2", "family": &"spear", "telegraph": 0.7, "damage": 28, "target": "SINGLE", "rest_after": 1.2, "defense": "DODGE_ONLY"},
		{"id": &"curse", "family": &"curse", "telegraph": 3.0, "damage": 45, "target": "ALL", "rest_after": 1.5, "interrupt": 60},
	],
}

const STALKER: Dictionary = {
	"name": "Stalker",
	"intro": "Fast, and its second lunge is a feint. Its crush can only be parried.",
	"max_hp": 750,
	"pattern": [
		{"id": &"lunge_1", "family": &"lunge", "telegraph": 0.7, "damage": 24, "target": "SINGLE", "rest_after": 0.6},
		{"id": &"lunge_feint", "family": &"lunge", "telegraph": 0.9, "damage": 24, "target": "SAME", "rest_after": 0.2, "feint_at": 0.4},
		{"id": &"lunge_2", "family": &"lunge", "telegraph": 0.5, "damage": 24, "target": "SAME", "rest_after": 0.8},
		{"id": &"crush", "family": &"crush", "telegraph": 1.4, "damage": 38, "target": "SINGLE", "rest_after": 1.6, "defense": "PARRY_ONLY"},
	],
}

## A boss changes pattern when its HP falls below each phase's threshold.
const GATEKEEPER: Dictionary = {
	"name": "Gatekeeper",
	"intro": "The boss. Everything you have learned, and faster once it is hurt.",
	"max_hp": 1500,
	"pattern": [
		{"id": &"swipe", "family": &"swipe", "telegraph": 1.0, "damage": 18, "target": "SINGLE", "rest_after": 1.0},
		{"id": &"spear_1", "family": &"spear", "telegraph": 0.9, "damage": 20, "target": "SINGLE", "rest_after": 1.0, "defense": "DODGE_ONLY"},
		{"id": &"crush", "family": &"crush", "telegraph": 1.4, "damage": 30, "target": "SINGLE", "rest_after": 1.2, "defense": "PARRY_ONLY"},
		{"id": &"slam", "family": &"slam", "telegraph": 1.6, "damage": 32, "target": "ALL", "rest_after": 1.5},
	],
	"phases": [
		{"below": 0.5, "name": "Enraged", "pattern": [
			{"id": &"flurry_1", "family": &"flurry", "telegraph": 0.7, "damage": 9, "target": "SINGLE", "rest_after": 0.0},
			{"id": &"flurry_2", "family": &"flurry", "telegraph": 0.35, "damage": 9, "target": "SAME", "rest_after": 0.0},
			{"id": &"flurry_3", "family": &"flurry", "telegraph": 0.35, "damage": 9, "target": "SAME", "rest_after": 0.9},
			{"id": &"lunge_feint", "family": &"lunge", "telegraph": 0.8, "damage": 16, "target": "SINGLE", "rest_after": 0.2, "feint_at": 0.35},
			{"id": &"crush", "family": &"crush", "telegraph": 1.2, "damage": 34, "target": "SAME", "rest_after": 0.8, "defense": "PARRY_ONLY"},
			{"id": &"curse", "family": &"curse", "telegraph": 2.6, "damage": 40, "target": "ALL", "rest_after": 1.2, "interrupt": 60},
		]},
	],
}

## The fights, in order.
const ENEMIES: Array[Dictionary] = [WARDEN, HEXER, STALKER, GATEKEEPER]
