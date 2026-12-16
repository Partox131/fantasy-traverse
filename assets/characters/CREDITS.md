# Character art credits

The game's own characters. Each one is a 3D model rendered into sprite sheets,
and is registered in `ui/art.gd` like the placeholders.

| Folder | What it is | Where it comes from |
| --- | --- | --- |
| `soldier/` | The player character, test version 1 (2026-12-15) | Body: MPFB 2.0.18 base mesh (MakeHuman core assets, CC0). Clothes, cloak, scarf and sword: built by script for this game. Motion: Mixamo "Sword and Shield Pack" (Adobe, royalty free in games), fitted onto the model's skeleton. Only the rendered sprites are in this repository, not Mixamo's animation files. |

The sheets use the knight placeholder's layout so the two are interchangeable:
112 x 96 frames, 12 frames per second, facing right, boot soles on pixel row 83,
and the same file names and frame counts. `run.png` and `dash.png` are extra.

The model, the build scripts and the Mixamo clips are not in this repository.
They live in `tools/art-work/soldier` on Amir's PC, and the sheets are rendered
from there.
