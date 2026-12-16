# Playtest: 2.5D test room (experiment branch)

This branch tries the action test room in 2.5D: 3D characters, lighting and
scenery, with movement still on one side-view line. It lives on its own branch
so `main` stays the 2D game. Nothing here is merged unless we decide to go 3D.

## Launch (Windows)

Download `FantasyTraverse-windows.zip` from the
[2.5D playtest release](https://github.com/Partox131/fantasy-traverse/releases/tag/playtest-3d),
unzip it and run `FantasyTraverse.exe` (**More info > Run anyway** if Windows warns).
Controls are the same as the 2D room (see `test-room.md`).

**Press V** to flip between the 3D view and the plain 2D view of the same room,
at any moment, to compare them.

## How it is built

- The game itself still runs in the 2D room (`action/`). Every rule, timer and
  number in `action/action_tuning.gd` is shared, so the two views play exactly
  the same. Only the drawing is new.
- `action3d/` draws it in 3D: `room_3d.gd` (camera, views, 2D/3D switch),
  `room_3d_world.gd` (scenery built from the 2D room's own rectangles, torches,
  lights, fog), `player_view_3d.gd`, `husk_view_3d.gd`, `dummy_view_3d.gd`,
  `spell_view_3d.gd`, `room_3d_fx.gd` (sparks and damage numbers).
- Scale: 64 pixels of the 2D room = 1 metre.
- The player is the soldier, the game's own character in a first test version
  (`assets/characters/soldier/soldier.glb`, see `assets/characters/CREDITS.md`).
- Placeholder model: KayKit Skeleton Minion (husk), CC0, in `assets/kaykit/`.
  The KayKit Knight is still there in case we want to compare.

If we commit to 3D, the next step would be moving the movement and combat
onto real 3D physics, so levels can have depth (paths in and out of the
background, enemies on other lanes, a camera that turns).

## Questions for this playtest

1. 3D or 2D: which do you want the game to be, after flipping between them with V?
2. Do the attacks read as well in 3D as in 2D (where the swing reaches, the husk's wind-up)?
3. Is the camera distance right, or should it sit closer or further?
4. Does the low-poly KayKit look work as a placeholder, or does it pull you out?
5. Anything that feels worse in 3D (input, timing, seeing platforms)?
