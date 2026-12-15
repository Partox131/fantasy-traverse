# Playtest: one-fight prototype

Two party members, Blade and Sage, against one enemy, the Warden. Both sides act
at once and the game never pauses. The question this build answers: does
real-time command combat with dodging and parrying feel good?

## Launch (Windows)

1. Get the code: on the repo page choose **Code > Download ZIP** and unzip it,
   or `git clone https://github.com/Partox131/fantasy-traverse`.
2. Get Godot **4.7.2-stable** (standard build, not .NET) from the official
   release: https://github.com/godotengine/godot/releases/tag/4.7.2-stable,
   file `Godot_v4.7.2-stable_win64.exe.zip`. Unzip it into `tools\godot\` inside
   the project folder (that folder is ignored by git).
3. From the project folder run:

   ```bat
   tools\godot\Godot_v4.7.2-stable_win64.exe --path .
   ```

   Or open Godot, import `project.godot`, and press F5.

To run the tests yourself: `test.cmd` (Windows) or `./test.sh` (Linux/macOS).
They also run on every push in GitHub Actions, so you never need to.

## Controls

| Key | Effect |
| --- | --- |
| Q, W, E | Blade: Strike, Cleave, Execute |
| A, S, D | Sage: Bolt, Mend, Storm |
| Space | Dodge |
| J | Parry |
| R | Restart, after the fight ends |

## Reading the screen

- The bar above the Warden fills as its next attack approaches. The blue zone at
  the right end is the dodge window (last 0.30 s), the yellow zone the parry
  window (last 0.12 s). Members outlined in yellow are the targets.
- Ability boxes turn green when ready. The dark fill is the cooldown; the orange
  bar is the cast in progress.
- A wrong-timed dodge or parry shows `MISSED TIMING` and locks defending for 0.5 s.
- The Warden's loop: swipe, a three-hit flurry on one member, then slam on everyone.
  Each has its own colour and shape on the Warden: an orange slash for swipe, three
  purple squares for flurry (they fill in hit by hit), a red bar for slam. The line
  under the bar shows which attack comes next.
- Between attacks the bar drains grey while the Warden recovers. After slam comes a
  3-second **lull** (green bar): the safe moment to start long casts like Execute or Storm.
- **Defence feeds offence.** A successful dodge doubles the party's next damaging
  ability; a parry triples it and heals each member it protected by 10. The boost
  lasts 5 seconds and shows in gold above Blade. Heals don't use it up.

## Questions (second build adds 6 and 7)

Play at least one win and one loss, then answer:

1. Does choosing abilities while watching for attacks feel tense, or just overwhelming?
2. Does a parry feel worth its risk over a dodge?
3. Can you tell which of the three enemy attacks is coming before it lands?
4. Is there ever a moment with nothing to decide?
5. Does it feel like its own game, or like Expedition 33 without turns?
6. Does the lull after slam give you enough room to plan, or is it too long or too short?
7. Did the dodge and parry boosts change how you play, for example saving Execute for after a parry?

Every number (HP, damage, timings, windows) is in `core/tuning.gd` if something
feels off.
