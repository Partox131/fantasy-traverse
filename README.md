# Fantasy Traverse

Prototype for an untitled dark fantasy action game, side-view in the spirit of Hollow Knight and The Messenger.
The game starts in an **action test room**: a sandbox where each mechanic, spell, enemy and effect is added and tuned one at a time ([docs/test-room.md](docs/test-room.md)).
The earlier real-time command battle is still reachable from the pause menu. Free placeholder sprites: credits and licences in `assets/placeholder/CREDITS.md`; swap them in `ui/art.gd`.

- Engine: Godot 4.7.2-stable (GDScript)
- Tests: GUT 9.7.1, vendored in `addons/gut/`, run headless in GitHub Actions on every push
- **Play it on Windows:** download `FantasyTraverse-windows.zip` from the [playtest release](https://github.com/Partox131/fantasy-traverse/releases/tag/playtest), unzip it and double-click `FantasyTraverse.exe`. It is rebuilt on every merge to main. Windows may warn that the app is unrecognised because it isn't signed: click **More info**, then **Run anyway**.
- How to play the test room and what to look for: [docs/test-room.md](docs/test-room.md)
- The old battle prototype: [docs/playtest.md](docs/playtest.md)

| Path | What it is |
| --- | --- |
| `action/` | The action test room: player, husk enemy, dummies, spell, effects, HUD, debug panel |
| `action/action_tuning.gd` | Every number in the test room |
| `core/` | Battle prototype rules, no Nodes; time only advances through `Battle.tick` |
| `core/tuning.gd` | Every battle prototype number |
| `ui/` | The battle scene, plus the shared controls, pause menu and art lookup |
| `tests/` | GUT tests, one file per core file plus the scene |
| `export.sh`, `export_presets.cfg` | Build the Windows .exe (GitHub does this on every push) |
| `test.cmd`, `test.sh` | Run all tests headless (Windows, Linux/macOS); set `GODOT` to point at another Godot binary |
