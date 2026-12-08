> **LEARNING REFERENCE, NOT CANON.** Archived 2026-12-08. Written by Claude, not by Stav. Do not build from it. Canon lives in `docs/gdd/`.

# 11 · Technical foundation

**Status:** foundation. The build thread turns this into actual architecture. Folder rules come from the project's root `README.md` and are not repeated here.

## Stack

- **Engine:** Godot 4.7, GDScript. Project lives in `game/`.
- **Art:** Blender (driven through the Blender MCP), exported as `.glb`.
- **Audio:** `.wav` masters, `.ogg` in game.
- **Target:** Windows PC first.

## Architecture sketch

| Piece | Where | Does |
|---|---|---|
| `GameState` (autoload) | `game/scripts/autoload/` | Persistent, cross-run data: the journal's knowledge, settings, run count. Saved to disk. |
| `RunState` (autoload) | `game/scripts/autoload/` | Per-run data: suspicion, condition, inventory, time, seed, flags. Wiped on run end. |
| Journal system | `game/scripts/systems/` | Adds entries, links them, tracks confidence. UI in `game/scenes/ui/`. |
| Event runner | `game/scripts/systems/` | Plays decision events from data, checks conditions, applies outcomes. |
| Rules / suspicion | `game/scripts/systems/` | Evaluates rule triggers from both modes. |
| Language | `game/scripts/systems/` | Maps invented words to meanings; renders text partly translated. |
| Scene manager | `game/scenes/main/` | Switches between decision screens and 3D locations; handles death ➜ journal ➜ restart. |

## Content as data

Decision events, rules, words and journal entries are **data**, not code, so writing doesn't need programming.

- Events in `game/data/events/` (`.json` or Godot `.tres` resources, build thread decides).
- Dialogue and in-world text in `game/data/dialogue/`.
- Drafts are written first in `docs/story/events/`, then converted.
- An event needs: id, text, choices, each choice's conditions (knowledge, items, suspicion, condition) and outcomes (journal entries, state changes, scene changes, run end).

## Save model

- One persistent save: the journal knowledge plus settings.
- No mid-run saves at first (runs are short). Open: allow save-and-quit for long exploration runs?

## Seeded randomness

Each run has a seed; all variation draws from it. Log the seed on death for bug reports.

## Tooling

- Blender MCP and Godot MCP setup tracked in `tools/` and project memory.
- Version control: not set up yet (git + GitHub planned).
