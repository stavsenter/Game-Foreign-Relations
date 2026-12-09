# Foreign Relations · Game Design Document

**This folder is the source of truth for the game.** Every thread reads from here first. It holds only what Stav has decided in his own words, plus the questions still to ask him.

## Rule 1: no content without Stav (locked, 2026-12-08)

**No game content is created without Stav.** Claude does not invent story, characters, places, names, systems, mechanics, art direction or any other content on its own. Claude asks for Stav's ideas and builds them back and forth with him, adding **no ideas of its own**.

- Ask open questions. Don't offer Claude-invented options or recommendations as content.
- Only Stav's own words become canon. Write them down faithfully; when shaping them, check the result with him.
- Anything Claude wrote before this rule is archived in [../archive/](../archive/README.md) as **learning reference, not canon**. Don't build from it.

## Files

Each file has two parts: **Stav's decisions** (canon) and **Questions to ask Stav**.

| File | Topic |
|---|---|
| [01_vision.md](01_vision.md) | The concept and the overall plan |
| [02_setting.md](02_setting.md) | The country, the regime, the supernatural |
| [03_protagonist.md](03_protagonist.md) | The reporter |
| [04_tone.md](04_tone.md) | Tone: brutality and dark humor |
| [05_run_structure.md](05_run_structure.md) | Roguelite structure, labor camp, exits and endings |
| [06_journal.md](06_journal.md) | The reporter's journal |
| [07_systems.md](07_systems.md) | Game systems |
| [08_game_modes.md](08_game_modes.md) | Text decisions and 3D scenes |
| [09_world_map.md](09_world_map.md) | Places |
| [10_art_audio.md](10_art_audio.md) | Look and sound |
| [11_tech.md](11_tech.md) | Engine and tools |
| [12_scope_milestones.md](12_scope_milestones.md) | Work order and the toy-first method |
| [13_open_questions.md](13_open_questions.md) | Every open question in one list |

Stav's inspiration answers: [../inspiration/inspiration.md](../inspiration/inspiration.md) (its "Core decisions" table is canon).

## Locked decisions (Stav's words)

1. **No content without Stav** (rule 1 above).
2. Dark horror roguelite. Text-based decision making alternates with PS1-era polygonal "dirty" 3D scenes.
3. You are a reporter in a dictatorial country, on the way to the airport from a guided and deliberately misleading tour, when a resistance group topples your car. *(Stav later clarified: it is not a resistance but a **cult** that topples the car; see [02](02_setting.md).)* You're alone in a foreign land, you don't know the language or the rules, and you can be killed or sent to harsh labor on a whim.
4. An **invented country** that clearly echoes North Korea.
5. A real case (a foreign student sentenced to hard labor for a minor rule break on a guided tour, who died) is a **thematic spark only**. No real names, likenesses or recreated events.
6. Supernatural is **ambiguous**: the state doses people with hallucinogens, the visions spawned a cult around the Leader, and the player is never fully sure what is real.
7. Tone: **relentless and brutal** like Fear & Hunger, pierced by **a lot of dark humor**.
8. **Knowledge-based roguelite** like Outer Wilds: nothing material carries over, only knowledge. A player who knows the way out finishes in **under 20 minutes**.
9. A **dynamic reporter's journal** fills itself in, persists across runs and is the main progression.
10. 3D scenes are **first person**.
11. The reporter is a **fixed character**.
12. **Labor camp:** a short playable section based on the player's actions, sometimes with different prisoners or guards; the run ends after it, one way or another.
13. **Multiple exits with multiple endings.**
14. **Toys first:** every system (journal, camera, movement…) is first made into several "toys", Vlambeer shotgun style, until one feels good and interesting.
15. Built in Godot, art made in Blender via MCP. Work order: GDD ➜ style and graphics ➜ storyboard ➜ structure and gameplay.
16. The GDD is split into multiple Markdown files for easy reading by Claude.

## Decision log

| Date | Decision | File |
|---|---|---|
| 2026-12-08 | Concept, inspiration answers (country, spark, supernatural, tone, structure, journal). | 01–06 |
| 2026-12-08 | First-person 3D camera. | 08 |
| 2026-12-08 | Reporter is a fixed character. | 03 |
| 2026-12-08 | Labor camp: short playable section, varies, then the run ends. | 05 |
| 2026-12-08 | Multiple exits with multiple endings. | 05 |
| 2026-12-08 | Toys first, Vlambeer shotgun style. | 12 |
| 2026-12-08 | Rule 1: no content without Stav. GDD cut back to Stav's own decisions; earlier Claude-written GDD archived to `docs/archive/gdd/`. | all |
| 2026-12-08 | Look: Heilwald Loophole is the main graphics reference; calm = sun-bleached with some color, manhunt/lockdown = grey and red, jarring contrast; North Korea meets Miami city; no voice acting, speech as text over 3D. | 10 |
| 2026-12-08 | Hands visible when holding/using things; sound = loudspeaker propaganda + oppressive quiet + distorted music; babble-blip speech. | 10 |
| 2026-12-08 | Babble: murmur reading out letters (Animal Crossing style), starts weird, slowly ungarbles, per-NPC pitch. | 10 |
| 2026-12-08 | Speech ungarbles only through words learned in the journal. | 10 |
| 2026-12-09 | Murmur gentle by default; aggressive and distorted only in danger (Heilwald Loophole reference). | 10 |
| 2026-12-08 | Gameplay answers: explore in 3D / decide in text; time per action; "declared missing" deadline ➜ manhunt, airport clears; danger read from the world, no meter; 3D chases and hiding; decision screen = journal page + authored photo; only knowledge carries over; 8–12 h game, first escape near the end; rules + manhunt toys first. | 05, 07, 08 |
| 2026-12-08 | Manhunt toy verdicts: no deadline text or signs, clues live in the text (Stav writes all text so players infer what happened behind the scenes); hiding spots are good but varied (doorways may open into someone's house, helpful or harmful; a dangerous person's house becomes a cat-and-mouse game, trapped with a slasher); break-sight is fine, add crouching behind cars and trash bins. | 05, 07 |
| 2026-12-08 | The bar can only be entered at night, never during the day. | 05 |
| 2026-12-08 | Manhunt noise: running draws attention, crouching less; you can't hide in front of a hunter, break line of sight first. | 07 |
| 2026-12-08 | Camera: old film SLR; manual focus + winding cost seconds; good/bad by what's in frame; landmarks OK, soldiers and misery forbidden; film found or bought (smugglers); photos viewed in the journal; uses include proof, clues, visions (list open). | 07 |
| 2026-12-08 | Journal: physical notebook, risky to open in 3D if watched; auto entries + player notes + pinned photos; dry humor; confiscation ➜ get it back or it is sold and the manhunt starts (99% loss), winning without it = escape but the truth never comes out; open leads; saw vs proof marked (photos, documents = proof). | 06 |
| 2026-12-08 | Story answers: country look (North Korea meets Miami), staged daily life, gibberish-to-clear language, god-king Leader met in one ending, control methods, a cult (not a resistance) flipped the car, the cult, smugglers, toned-down drug, visions ambiguous even for the designer, humor mix, places list, crash choice (run or wait), guest-clothing rule, content limits (no sexual violence, no animal cruelty). | 02, 04, 05, 09, `docs/story/README.md` |
| 2026-12-08 | Camera verdict: keep the SLR focus-and-wind toy, slower and a bit harder, plus a Space quick time event to wind faster. | 07 |
| 2026-12-08 | Journal verdict: string board, improved like Shadows of Doubt; opening it in public dropped; the notebook can get lost in a text scene. | 06 |
| 2026-12-08 | Journal board: auto-pinned key facts + player extras; player strings checked by the game; pauses while open; lost in a text scene = confiscation. From Shadows of Doubt: no pin menus, just red string, sticky notes, no clutter. Polaroid photos with a line to write; documents open as short letters; open leads = red boxes with questions. | 06 |
