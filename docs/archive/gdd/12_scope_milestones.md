> **LEARNING REFERENCE, NOT CANON.** Archived 2026-12-08. Written by Claude, not by Stav. Do not build from it. Canon lives in `docs/gdd/`.

# 12 · Scope and milestones

**Status:** proposed order of work. Dates are not set.

## Project phases (Stav's plan)

1. **GDD** (this folder). ✅ first draft
2. **Style and graphics** with Blender MCP: style guide, palette, PS1 shader look test, first assets.
3. **Story and storyboard:** world, characters, events, shot lists.
4. **Structure and gameplay:** Godot project, systems, the playable game.

## Toys first (decided 2026-12-08)

Every system is built as a **toy** before it goes into the game: a tiny, standalone Godot scene that does one thing (the journal, the camera, first-person movement, suspicion, a decision screen, language guessing…), with no story or content around it.

We prototype **shotgun-style** (Vlambeer's approach): make several quick, rough toys for the same system, each trying a different take, play them, keep what feels good and interesting, throw the rest away. Only then does the system move into the real game.

Rules:
- One toy = one system, one idea, one scene. Hours, not days.
- Make **several variants** per system before choosing (for example 3 movement toys with different speed, sway and head-bob).
- Judge by feel: is it fun to touch with nothing else around it?
- Toys live in `game/toys/<system>/<variant>/` and are disposable. The winner gets rebuilt properly in `game/scenes/` and `game/scripts/`.
- Record what each toy tried and the verdict in `docs/gameplay/toys/<system>.md`.

First toy list (proposed): first-person movement, camera/photo, journal, decision screen, suspicion + rules, language guessing, PS1 shader look, vision/dose effects.

Toy status:
- **Movement:** 5 toys built (heavy walk, lean/peek, stamina sprint, bob/sway levels, crouch/hide), waiting for a verdict. See [../gameplay/toys/movement.md](../gameplay/toys/movement.md).

## First playable target: vertical slice

The smallest thing that proves the game is fun.

- The crash site (3D) + 1 village/checkpoint hub (3D) + 1 exit.
- 10 to 15 decision events.
- Journal with Rules, Words and Lessons sections working across runs.
- Suspicion and 5 to 8 hidden rules.
- At least 4 distinct deaths, 1 sentence, 1 vision, 1 escape.
- PS1 shader look in place.
- **Success test:** a new player dies several times, learns, and escapes in under 10 minutes on a later run, and laughs at least once.

## After the slice

- Add hubs one at a time, each with its own rules, words, people and one exit or key to an exit.
- Language system depth.
- Camera and proof endings.
- Visions and the dose.
- Audio pass.

## Scope guards

- The world is hand-built and small. No procedural maps.
- Every new location must fit the under-20-minute solved run.
- If a system doesn't serve a pillar, cut it.
