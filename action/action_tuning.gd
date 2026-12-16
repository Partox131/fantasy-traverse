class_name ActionTuning
extends RefCounted
## Every number in the action test room. Distances are pixels, times seconds,
## speeds pixels per second. Change a value here and the whole room follows.

# --- player movement ------------------------------------------------------------
const GRAVITY := 2600.0
const FALL_GRAVITY_MULT := 1.4      # falls are snappier than rises
const MAX_FALL_SPEED := 1100.0
const RUN_SPEED := 340.0
const GROUND_ACCEL := 3600.0
const GROUND_DECEL := 4200.0
const AIR_ACCEL := 2600.0
const JUMP_VELOCITY := 950.0        # about 175 px high when held
const JUMP_RELEASE_VELOCITY := 300.0  # letting go early caps the rise here
const COYOTE_TIME := 0.10           # can still jump this long after walking off a ledge
const JUMP_BUFFER := 0.12
const AIR_JUMPS := 1                # double jump; refilled on landing and on a pogo
const DOUBLE_JUMP_VELOCITY := 820.0 # a bit lower than the ground jump (about 130 px)           # a jump pressed this early before landing still counts

# --- dash -------------------------------------------------------------------------
const DASH_SPEED := 920.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.35
const AIR_DASHES := 1               # refilled on landing and on a pogo
const DASH_INVULNERABLE := false    # Hollow Knight style: a plain dash does not dodge through hits

# --- melee ------------------------------------------------------------------------
## One entry per swing of the ground/air combo, in order.
const COMBO: Array[Dictionary] = [
	{"damage": 10, "knockback": 240.0, "hitstop": 0.05, "anim": &"attack_1"},
	{"damage": 10, "knockback": 240.0, "hitstop": 0.05, "anim": &"attack_2"},
	{"damage": 18, "knockback": 420.0, "hitstop": 0.09, "anim": &"attack_3"},
]
const ATTACK_TIME := 0.30           # whole swing
const ATTACK_ACTIVE_START := 0.04   # hitbox is live from here...
const ATTACK_ACTIVE_END := 0.14     # ...to here
const ATTACK_COOLDOWN := 0.08       # after a swing, before the next can start
const ATTACK_BUFFER := 0.20         # an attack pressed this early (mid-swing) comes out when it can
const COMBO_WINDOW := 0.35          # start the next swing within this to continue the combo
const COMBO_FINISHER_COOLDOWN := 0.30  # extra pause after the third swing
const UP_DOWN_DAMAGE := 10
const SIDE_REACH := Vector2(120, 70)     # forward hitbox size
const UP_REACH := Vector2(90, 120)
const DOWN_REACH := Vector2(90, 110)
const RECOIL_SPEED := 260.0         # hitting something pushes you back a little
const RECOIL_TIME := 0.08
const POGO_VELOCITY := 820.0        # a down-attack hit bounces you up

# --- spell ------------------------------------------------------------------------
const MANA_MAX := 99
const MANA_PER_HIT := 11            # every melee hit charges the spell
const SPELL_COST := 33
const SPELL_DAMAGE := 25
const SPELL_SPEED := 950.0
const SPELL_LIFETIME := 1.4
const SPELL_CAST_TIME := 0.22       # you hang in place briefly while casting
const SPELL_RECOIL_SPEED := 300.0
const SPELL_SIZE := Vector2(56, 36)
const SPELL_KNOCKBACK := 300.0
const SPELL_HITSTOP := 0.06

# --- player health ----------------------------------------------------------------
const PLAYER_HP := 5
const HURT_INVULNERABLE := 1.2
const HURT_STUN := 0.25
const HURT_KNOCKBACK := Vector2(360, -480)
const HURT_HITSTOP := 0.14
const RESPAWN_DELAY := 1.6

# --- husk (the basic enemy) ---------------------------------------------------------
const HUSK_HP := 45
const HUSK_SIZE := Vector2(44, 56)
const HUSK_PATROL_SPEED := 80.0
const HUSK_PATROL_RANGE := 220.0    # wanders this far either side of where it spawned
const HUSK_CHASE_SPEED := 170.0
const HUSK_SIGHT := 460.0
const HUSK_SIGHT_HEIGHT := 140.0
const HUSK_ATTACK_RANGE := 170.0
const HUSK_WINDUP := 0.55           # the telegraph: it rears back and glows
const HUSK_LUNGE_SPEED := 640.0
const HUSK_LUNGE_TIME := 0.26
const HUSK_LUNGE_HOP := 300.0
const HUSK_RECOVER := 0.70          # punish window after a lunge
const HUSK_STAGGER := 0.18
const HUSK_KNOCKBACK_SCALE := 1.0
const HUSK_CONTACT_DAMAGE := 1
const HUSK_DEATH_FADE := 0.6

# --- feel -------------------------------------------------------------------------
const SHAKE_ON_HIT := 5.0
const SHAKE_ON_FINISHER := 9.0
const SHAKE_ON_HURT := 12.0
const SHAKE_DECAY := 40.0           # pixels per second
const FLASH_TIME := 0.10
const NUMBER_TIME := 0.8
const SLOW_MOTION_SCALE := 0.3     # game speed with the debug panel's slow motion on

# --- music ------------------------------------------------------------------------
const MUSIC_LOOP_START := 114.0     # seconds: play from 1:54 to the end, then loop back to 1:54
const MUSIC_VOLUME_DB := -6.0
