# Fantasy Traverse

Prototype for an untitled dark fantasy RPG with real-time command combat.
This build is one fight: two party members against one enemy, with free placeholder sprites (credits and licences in `assets/placeholder/CREDITS.md`; swap them in `ui/art.gd`).

- Engine: Godot 4.7.2-stable (GDScript)
- Tests: GUT 9.7.1, vendored in `addons/gut/`, run headless in GitHub Actions on every push
- **Play it on Windows:** download `FantasyTraverse-windows.zip` from the [playtest release](https://github.com/Partox131/fantasy-traverse/releases/tag/playtest), unzip it and double-click `FantasyTraverse.exe`. It is rebuilt on every merge to main. Windows may warn that the app is unrecognised because it isn't signed: click **More info**, then **Run anyway**.
- How to play and what to look for: [docs/playtest.md](docs/playtest.md)

| Path | What it is |
| --- | --- |
| `core/` | Pure combat rules, no Nodes; time only advances through `Battle.tick` |
| `core/tuning.gd` | Every gameplay number |
| `ui/` | The playable scene |
| `tests/` | GUT tests, one file per core file plus the scene |
| `export.sh`, `export_presets.cfg` | Build the Windows .exe (GitHub does this on every push) |
| `test.cmd`, `test.sh` | Run all tests headless (Windows, Linux/macOS); set `GODOT` to point at another Godot binary |
