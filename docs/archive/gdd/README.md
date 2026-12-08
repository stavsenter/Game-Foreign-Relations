> **LEARNING REFERENCE, NOT CANON.** Archived 2026-12-08. Written by Claude, not by Stav. Do not build from it. Canon lives in `docs/gdd/`.

# Foreign Relations · Game Design Document

**This folder is the source of truth for the game.** Every thread (style, story, storyboard, gameplay, build) reads from here first. If your work changes a decision, update the relevant file *and* the decision log below.

Mood and references: [../inspiration/inspiration.md](../inspiration/inspiration.md).

## Files: read what you need

| File | Read it for | Status |
|---|---|---|
| [01_vision.md](01_vision.md) | Pitch, pillars, what the game is and isn't. **Everyone reads this.** | Locked |
| [02_setting.md](02_setting.md) | The invented country, the regime, the dosing, factions, real-world limits | Story proposed |
| [03_protagonist.md](03_protagonist.md) | The reporter: who, what they carry, what they want | Story proposed |
| [04_tone.md](04_tone.md) | Brutality + dark humor rules, content limits | Locked direction |
| [05_run_structure.md](05_run_structure.md) | Roguelite loop, Outer Wilds rules, run endings, the 20-minute solved run | Structure locked |
| [06_journal.md](06_journal.md) | The reporter's journal, the main progression system | Locked core |
| [07_systems.md](07_systems.md) | Suspicion, rules, language, condition, camera, inventory, time | Candidates |
| [08_game_modes.md](08_game_modes.md) | Decision mode vs 3D scene mode and how they hand off | Two modes locked |
| [09_world_map.md](09_world_map.md) | Map, opening, locations, vision spaces | Story proposed |
| [10_art_audio.md](10_art_audio.md) | PS1 dirty look, world look, UI, audio direction | Direction |
| [11_tech.md](11_tech.md) | Godot architecture sketch, content as data, saves, seeds | Foundation |
| [12_scope_milestones.md](12_scope_milestones.md) | Phases, vertical slice definition, scope guards | Proposed |
| [13_open_questions.md](13_open_questions.md) | Everything undecided, grouped by who decides it | Living |

## Which thread reads what

| Thread | Start with | Then |
|---|---|---|
| **Style / graphics** (Blender MCP) | 01, 10 | 04, 08, 09 |
| **Story** | 01, 02, 03, 04 | 06, 09 |
| **Storyboard** | 01, 08, 09 | 04, 10 |
| **Gameplay loop** | 01, 05, 06, 07 | 08 |
| **Build** (Godot) | 01, 11, 12 | 05 to 08 |

## Where detail goes (not here)

The GDD stays short. Detailed work lives in its own folder and is summarized back here:

- World bible, language, endings, characters, locations, event drafts ➜ `docs/story/` (index: [../story/README.md](../story/README.md))
- Systems detail, numbers, balance ➜ `docs/gameplay/`
- Shot lists, frames ➜ `docs/storyboard/`
- Style guide, palettes, look tests ➜ `art/style/`
- Meeting notes, scratch ➜ `docs/notes/`

## Locked decisions

Decided by Stav, 2026-12-08. Don't change without asking.

- Invented country that clearly echoes North Korea. No real names, people or events.
- Real-world spark (a foreign student sentenced for a minor rule break on a guided tour, who later died) is thematic only.
- Supernatural is ambiguous: possibly state-administered hallucinogens that spawned a cult. Never confirmed.
- Tone: relentless and brutal (Fear & Hunger) with a lot of dark humor piercing through.
- Outer Wilds-style progression: **only knowledge carries over**. A solved run takes **under 20 minutes**.
- A dynamic reporter's journal fills itself in and is the main progression.
- Text decisions alternate with PS1-era dirty low-poly 3D scenes.
- Godot 4.7; art made in Blender via MCP.
- 3D scenes are **first person**.
- The reporter is a **fixed character**.
- A sentence leads to a **short playable labor camp section** (varying prisoners and guards, shaped by the run), after which the run ends.
- **Multiple exits, multiple endings.**
- **Toys first:** every system (journal, camera, movement…) is prototyped as several small standalone "toys", shotgun-style like Vlambeer, before it enters the game. See [12_scope_milestones.md](12_scope_milestones.md#toys-first-decided-2026-12-08).

## Decision log

Add one line per decision: date, decision, file updated.

| Date | Decision | File |
|---|---|---|
| 2026-12-08 | GDD first draft written from Stav's brief and inspiration doc. | all |
| 2026-12-08 | 3D camera is first person. | 08, 10 |
| 2026-12-08 | Reporter is a fixed character. | 03 |
| 2026-12-08 | Labor camp: short playable section, varies by run, then the run ends. | 05 |
| 2026-12-08 | Multiple exits with multiple endings. | 05 |
| 2026-12-08 | Every system is built as several "toys" first (shotgun prototyping, Vlambeer style). | 12 |
| 2026-12-08 | Story draft (proposed, awaiting Stav on 4 picks in 13): country Dasunmar and the garden motif, language Marri, factions (Ministries, the Unsleeping, the Dry), reporter Mara Kell searching for Tom Ashby, minder Odo returns with seeded fate, prologue played once then recapped, Labor Camp 22 cast and endings, five exits. | 02, 03, 04, 05, 09, 13, `docs/story/` |
