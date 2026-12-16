# Playtest: action test room

The game now starts in a side-view action sandbox, in the spirit of Hollow
Knight and The Messenger. It is a test room, not a level: each new mechanic,
spell, enemy or effect gets added here first, tried on its own, and tuned
before any real level is built. The old real-time command battle is still in
the game under **Pause > Old battle prototype**.

## Launch (Windows)

Same as before: download `FantasyTraverse-windows.zip` from the
[playtest release](https://github.com/Partox131/fantasy-traverse/releases/tag/playtest),
unzip it and run `FantasyTraverse.exe` (**More info > Run anyway** if Windows warns).

## Controls

Keyboard or controller (Xbox layout shown). Rebind anything under **Pause > Controls**.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Move | Left / Right arrows | Left stick |
| Jump (hold for higher; press again in the air to double jump) | Space | A |
| Attack | J | X |
| Up attack / down attack (in the air) | hold Up / Down arrow + attack | stick up / down + X |
| Dash | K | RT |
| Spell (needs mana) | L | B |
| Debug panel | Tab | View |
| Pause | Esc | Menu |

## What's in the room

From left to right:

- **Training dummies.** A standing one for the combo and a hanging one for up
  attacks and pogo practice (jump on the little platform, then down-attack the
  dummy to bounce). Each shows its last hit, total damage and damage per second.
- **Vault.** A block to jump and dash over.
- **Arena.** Platforms and two husks.

## What you can do

- **Move:** run, jump higher by holding, a short grace period to jump after
  leaving a ledge, and a jump pressed just before landing still happens.
- **Double jump:** press jump again in the air. Refilled on landing or by a pogo.
  The debug panel can switch it off to compare.
- **Dash:** a quick burst; one in the air, refilled on landing or by a pogo.
- **Combo:** three swings in a row, the third heavier (more damage, bigger
  knockback, longer hit-stop). An attack pressed slightly early comes out as
  soon as it can.
- **Up and down attacks:** a down attack that lands bounces you up (pogo).
- **Spell:** a bolt that passes through enemies. Each melee hit charges a
  third of a spell; the orb top left shows your mana.
- **Husk:** wanders, chases when it sees you, glows orange and rears back (the
  telegraph), lunges, then stands open for a moment. Touching it costs one mask.
  You blink and can't be hit again for a moment. At zero masks you respawn at the start.
- **Feel:** hit-stop, camera shake, sparks, damage numbers and white flashes.

## Music

Put a track named `music.mp3` (or `music.ogg`) in the same folder as
`FantasyTraverse.exe` and it plays in the room: it starts at 1:54, runs to the
end and loops back to 1:54 (`MUSIC_LOOP_START` in `action/action_tuning.gd`).
The track is never added to the repository, so any music can be tried without
publishing it. No file, no music. The debug panel can switch it off.

## Debug panel (Tab / View)

Spawn a husk or a dummy in front of you, kill all enemies, reset the room, fill
mana, and toggle double jump, music, god mode, infinite mana, slow motion and hitboxes (green: you,
red: your attack, yellow: what can be hit). Every number lives in
`action/action_tuning.gd`.

## Placeholder notes

The player is the soldier, the game's own character in a first test version
(`assets/characters/soldier`, see its `CREDITS.md`). To bring the knight
placeholder back, set `CHARACTER` to `&"knight"` in `action/action_player.gd`;
the knight has no run cycle, so with it running plays idle faster with a lean.
Husks, dummies and the room are drawn with shapes for now.

## Questions for this build

1. Does moving feel good: run speed, jump height, how floaty or heavy the fall is, the dash?
2. Does hitting feel good: the combo rhythm, hit-stop, knockback, recoil, pogo?
3. Is the husk's telegraph readable, and is its lunge fair to dodge or jump over?
4. Which feature do you want next in the room? (Ideas: parry, healing with mana,
   a ranged enemy, wall jump, spell variants, a mini-boss.)
