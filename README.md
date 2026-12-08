# Foreign Relations

Dark horror roguelite. A foreign reporter stranded in a dictatorship after a resistance ambush.
Text-based decisions + PS1-era "dirty" polygonal 3D scenes, built in Godot 4 with Blender assets.

This folder lives in iCloud Drive on purpose. Keep it here.

## The one rule

**Sources live outside `game/`. Only game-ready files go inside `game/`.**
A `.blend` goes in `art/`, its exported `.glb` goes in `game/assets/`. A `.wav` master goes in `audio/`, its `.ogg` goes in `game/assets/audio/`. Godot only ever sees `game/`.

## Layout

```
Game - Foreign Relations/
├── README.md            ← this map
├── docs/                ← everything written
│   ├── gdd/             the GDD, split by topic; start at gdd/README.md
│   ├── story/           world, plot, factions, tone
│   │   ├── characters/  one .md per character
│   │   ├── locations/   one .md per place
│   │   └── events/      written drafts of encounters / decision events
│   ├── gameplay/        core loop, systems, roguelite meta, balance notes
│   ├── inspiration/     notes on games, films, books we borrow mood from
│   ├── storyboard/      shot lists and scene breakdowns (.md)
│   │   └── frames/      storyboard images, named 010_airport_road.png etc.
│   ├── notes/           scratch, meeting notes, decision log
│   └── archive/         Claude-written work kept as learning reference, NOT canon: archive/<area>/
├── art/                 ← art SOURCES (never loaded by Godot)
│   ├── reference/       mood boards, reference photos
│   ├── concept/         concept sketches and paintings
│   ├── style/           style guide, palettes, shader look tests
│   ├── blender/         .blend source files
│   │   ├── characters/
│   │   ├── environments/
│   │   ├── props/
│   │   └── vehicles/
│   ├── textures/        source textures (.png/.psd/.kra), painted at 64–256 px
│   └── renders/         stills rendered from Blender for docs / marketing
├── audio/               ← audio SOURCES (.wav, DAW projects)
│   ├── sfx/  music/  ambience/  voice/
├── game/                ← the Godot project (project.godot lives here)
│   ├── assets/          game-ready imports only
│   │   ├── models/      .glb exported from art/blender (same sub-folders)
│   │   ├── textures/    final low-res .png, nearest filtering
│   │   ├── audio/       .ogg (sfx/ music/ ambience/)
│   │   ├── fonts/
│   │   └── ui/          UI sprites, frames, icons
│   ├── scenes/          .tscn files, each with its own .gd script beside it
│   │   ├── main/        boot, title, run manager scene
│   │   ├── locations/   3D explorable scenes (airport road, checkpoint…)
│   │   ├── characters/  player, NPC, creature scenes
│   │   ├── decisions/   text decision screens and their layouts
│   │   └── ui/          HUD, menus, journal, dialogs
│   ├── scripts/         code NOT tied to one scene
│   │   ├── autoload/    singletons (GameState, RunState, AudioBus…)
│   │   └── systems/     shared logic (suspicion, language, inventory, RNG)
│   ├── shaders/         .gdshader (PS1 vertex snap, affine warp, dither, fog)
│   ├── data/            content as data, not code
│   │   ├── events/      decision events (.json / .tres)
│   │   └── dialogue/    dialogue and in-world text
│   ├── toys/            disposable system prototypes: toys/<system>/<variant>/
│   └── addons/          Godot plugins (e.g. the Godot MCP addon)
├── builds/              exported game builds (git-ignored)
└── tools/               helper scripts, MCP configs, export scripts
```

## Where does my file go?

| I have… | Put it in |
|---|---|
| The GDD | `docs/gdd/` (index: `docs/gdd/README.md`, one file per topic) |
| Inspiration / references | `docs/inspiration/inspiration.md` |
| A character bio | `docs/story/characters/<name>.md` |
| A written decision event | draft in `docs/story/events/`, final playable version in `game/data/events/` |
| A storyboard frame | `docs/storyboard/frames/<shot#>_<slug>.png` |
| A mood board image | `art/reference/` |
| A Blender model | `art/blender/<category>/<name>.blend` |
| The exported model | `game/assets/models/<category>/<name>.glb` |
| A texture | source in `art/textures/`, final in `game/assets/textures/` |
| A sound effect | master `.wav` in `audio/sfx/`, game `.ogg` in `game/assets/audio/sfx/` |
| A scene + its script | `game/scenes/<area>/<name>.tscn` + `<name>.gd` side by side |
| A global system | `game/scripts/systems/` (or `autoload/` if it's a singleton) |
| A shader | `game/shaders/` |
| A Windows build | `builds/<version>/` |
| A system prototype ("toy") | `game/toys/<system>/<variant>/`, notes and verdict in `docs/gameplay/toys/<system>.md` |

## Naming

- Files and folders: `snake_case`, no spaces (`checkpoint_guard.glb`, `airport_road.tscn`).
- Godot classes / node names: `PascalCase`.
- Storyboard frames and shots: 3-digit numbers so they sort (`010`, `020`, leave gaps for inserts).
- Same base name across the pipeline: `art/blender/props/rusty_car.blend` → `game/assets/models/props/rusty_car.glb`.

## Pipeline

1. **Model:** Blender → File › Export › glTF 2.0 (`.glb`) → `game/assets/models/<category>/`. Godot auto-imports.
2. **Texture:** paint in `art/textures/` → export small `.png` into `game/assets/textures/` → set Filter: Nearest in Godot.
3. **Audio:** master in `audio/` → export `.ogg` → `game/assets/audio/`.
4. **Builds:** Godot › Project › Export → `builds/`.

## iCloud notes

- **`game/.godot/` is Godot's cache.** It's regenerated on open, so it never needs backing up. iCloud for Windows has no per-folder exclude, so it will sync. That's harmless as long as Godot is only open on one machine at a time. If you ever see sync conflicts or odd import errors: close Godot, delete `game/.godot/`, reopen.
- **Builds are big.** Delete old ones from `builds/` or export to a non-iCloud drive (e.g. `D:\FR-builds`) to save cloud space.
- Before opening the project on a machine, make sure iCloud shows the folder as downloaded ("Always keep on this device" on the project folder helps).
- `.gitkeep` files just keep empty folders in git. Leave them or delete them once the folder has real files.
