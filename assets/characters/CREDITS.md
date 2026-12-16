# Character art credits

The game's own characters. Each one is a 3D model rendered into sprite sheets,
and is registered in `ui/art.gd` like the placeholders.

| Folder | What it is | Where it comes from |
| --- | --- | --- |
| `soldier/` | The player character, test version 1 (2026-12-15) | Body: MPFB 2.0.18 base mesh (MakeHuman core assets, CC0). Clothes, cloak, scarf and sword: built by script for this game. Motion: Mixamo "Sword and Shield Pack" (Adobe, royalty free in games), fitted onto the model's skeleton. Only the rendered sprites are in this repository, not Mixamo's animation files. |

`soldier/soldier.glb` is the same character as a 3D model for the 2.5D room:
14 meshes on one 52-bone skeleton, with 14 animations (idle, run, jump, fall,
attack_1, attack_2, attack_3, attack_up, attack_down, hurt, block, cast, dash,
death) at 30 frames per second, all in place. It faces +Z, stands 1.8 m tall
before scaling, and carries plain colour materials so the game does the lighting.

The sheets use the knight placeholder's layout so the two are interchangeable:
112 x 96 frames, 12 frames per second, facing right, boot soles on pixel row 83,
and the same file names and frame counts. `run.png` and `dash.png` are extra.

The model, the build scripts and the Mixamo clips are not in this repository.
They live in `tools/art-work/soldier` on Amir's PC, and the sheets are rendered
from there.
