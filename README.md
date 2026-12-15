# Fantasy Traverse

Prototype for an untitled dark fantasy RPG with real-time command combat.
This build is one fight: two party members against one enemy, placeholder shapes only.

- Engine: Godot 4.7.2-stable (GDScript)
- Tests: GUT 9.7.1, vendored in `addons/gut/`, run headless in GitHub Actions on every push
- How to play and what to look for: [docs/playtest.md](docs/playtest.md)

| Path | What it is |
| --- | --- |
| `core/` | Pure combat rules, no Nodes; time only advances through `Battle.tick` |
| `core/tuning.gd` | Every gameplay number |
| `ui/` | The playable scene |
| `tests/` | GUT tests, one file per core file plus the scene |
| `test.cmd`, `test.sh` | Run all tests headless (Windows, Linux/macOS); set `GODOT` to point at another Godot binary |
