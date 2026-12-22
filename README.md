# Monster Garden (Godot version)

A cute 3D monster garden for Windows and the browser. "Monster Garden" and all names in the game are placeholders for now.

Current state: **Phase 1, garden test.** One island, a flying camera and a placeholder monster you can feed. Every monster gets its own look and name from a seed.

## Open it

1. Get Godot 4.8 (standard version, not .NET).
2. In the Godot start window click **Import** and choose `project.godot`.
3. Press **F5** to play.

## Controls

| Input | What it does |
|---|---|
| Drag with the mouse | Rotate the camera |
| Mouse wheel | Zoom |
| W A S D or arrow keys | Fly |
| Q / E | Down / up |
| Shift | Fly faster |
| Space | Follow the monster, on and off |
| Double-click | Reset the camera |
| Click the monster | It does a trick |
| F or the apple button | Feed an apple |
| N | New random monster (test) |
| H | Hide or show the help |

## Where things are

| Folder | Content |
|---|---|
| `data/` | Rules, fruits and texts (English and German). Change balance numbers here. |
| `scenes/` | `main.tscn` is the garden, `monster.tscn` one monster, `hud.tscn` the menus |
| `scripts/` | Game code. `garden.gd` connects everything. |
| `shaders/` | Cartoon shading, outlines, ground, water and sky |
| `tests/` | Quick automatic check |
| `tools/` | Sound maker and the one-file browser build |

The island and the monster are built by code (`island.gd`, `monster_builder.gd`). `monster_look.gd` decides the looks from the seed. Real `.glb` models replace the monster in Phase 5.

## Test and build

```
godot --headless --import
godot --headless --fixed-fps 20 -s tests/smoke_test.gd
mkdir -p build/web
godot --headless --export-release Web
python3 tools/make_single_html.py
```

The last step creates `build/MonsterGarden.html`, which opens with a double-click.

## Rules

- The older browser game is the rulebook for rules, numbers and texts. No code or save data is shared, and work here never changes it.
- Graphics mode stays on Compatibility, and web exports stay single-threaded.
