# Playtest: combat prototype

Two party members, Blade and Sage, against four enemies in a row: the Warden,
the Hexer, the Stalker and a boss, the Gatekeeper. Both sides act
at once and never wait for each other (you can still pause). The question this build answers: does
real-time command combat with dodging and parrying feel good?

## Launch (Windows)

Download `FantasyTraverse-windows.zip` from the
[playtest release](https://github.com/Partox131/fantasy-traverse/releases/tag/playtest),
unzip it and double-click `FantasyTraverse.exe`. It is rebuilt every time a change
lands on main. Windows may say the app is unrecognised because it isn't signed:
click **More info**, then **Run anyway**.

To run the tests yourself: `test.cmd` (Windows) or `./test.sh` (Linux/macOS).
They also run on every push in GitHub Actions, so you never need to.

## Controls

Keyboard or controller (Xbox layout shown; PlayStation works too). Every binding
can be changed under **Pause > Controls**, and the on-screen prompts switch to
whichever device you used last.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Blade: Strike, Cleave, Execute | Q, W, E | hold LB, then X, Y, B |
| Sage: Bolt, Mend, Storm | A, S, D | hold RB, then X, Y, B |
| Dodge | Space | LT |
| Parry | J | RT |
| Pause | Esc | Menu |
| Next fight / retry, after a fight ends | R | View |

Pause also lets you restart a fight or skip to the next one.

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

## The fights

| # | Enemy | What it tests |
| --- | --- | --- |
| 1 | Warden | The basics: learn a loop of swipe, flurry and slam. |
| 2 | Hexer | **Spears** (light blue) can only be dodged: a parry does nothing. Its **curse** (green diamond) is slow and hits everyone, but dealing enough damage during the wind-up breaks it and staggers the Hexer: the gold bar is a free window. The tag above the bar counts down the damage still needed. |
| 3 | Stalker | Fast **lunges** (yellow), and the second one is a **feint**: it is called off before it lands, so pressing defence on it wastes your timing. Its **crush** (pink) can only be parried. |
| 4 | Gatekeeper | The boss mixes all of it. Below half HP it changes stance (red bar) and switches to a faster, nastier pattern. |

Feel: damage numbers, a short freeze on heavy hits and a screen shake when the party is hit.
The dodge and parry boost now lasts 4 seconds instead of 5.

## Questions (later builds added 6 to 11)

Play at least one win and one loss, then answer:

1. Does choosing abilities while watching for attacks feel tense, or just overwhelming?
2. Does a parry feel worth its risk over a dodge?
3. Can you tell which of the three enemy attacks is coming before it lands?
4. Is there ever a moment with nothing to decide?
5. Does it feel like its own game, or like Expedition 33 without turns?
6. Does the lull after slam give you enough room to plan, or is it too long or too short?
7. Did the dodge and parry boosts change how you play, for example saving Execute for after a parry?
8. If you tried a controller: does hold-a-shoulder-then-press feel quick enough in the middle of a fight?
9. Which fight felt best and which felt worst, and why?
10. Did you work out the Hexer's curse and the Stalker's feint by yourself, or only from this page?
11. Is the boss hard in a fair way? How many tries did it take?

Every number (HP, damage, timings, windows) is in `core/tuning.gd` if something
feels off.
