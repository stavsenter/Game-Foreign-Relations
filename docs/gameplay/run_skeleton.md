# Run skeleton (gray box)

A rough, end-to-end playable run, built only from Stav's decisions and the newest work of every thread. **Every text and number is a placeholder** until Stav writes or tunes it; anything that says `[PLACEHOLDER]` or `(test)` on screen is not designed. It is not a toy: it lives in the real game folders and is the frame the toys' winners plug into.

Rebuilt 2026-12-09 from: bar blockout + bar_states (art), the 8 character candidates (NPC thread), string board (journal), SLR focus-and-wind (camera), bar_states movement (movement), letters murmur (babble), manhunt toy B (manhunt), replaced on 2026-12-09 by manhunt toy E (by ear).

## How to run

Double-click `builds\ForeignRelations.exe`, or open `game/` in Godot 4.7 and press **F5**. From PowerShell:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "$env:USERPROFILE\iCloudDrive\Personal\Projects\Game - Foreign Relations\game"
```

The toy box is still reachable from the menu.

## Keys

**Text pages:** click a choice or press 1-9 · Tab/J journal · F3 debug line · Esc menu.

**3D (bar and streets):** WASD · mouse look · Shift run · Ctrl/C crouch and sneak · E use / talk / leave · G put down what you hold · Tab journal (pauses the game) · Esc menu · F1 hides the key help.
**Camera (SLR):** hold right mouse to raise it · wheel to focus · left click to shoot · Space to wind the film (press Space again while the needle is in the green zone to wind faster, miss = jam). 12 frames. The photo goes into the journal as a polaroid.
**Talking:** E on someone; the line types out (any key skips), then 1-3 picks a choice.
**Test keys (not design):** 1 normal / 2 injured / 3 afraid reporter states · F6 swaps everyone to their "wrong" twin · F3 debug.

## What one run does

1. **Crash** (Stav): the cult flips the car. Run and go it alone, or wait (not designed yet, test buttons).
2. **Text travel**: journal pages, choices cost minutes, clock on top. Gray clothing, the bar (night only, Stav), the airport (only once the journal knows the way).
3. **The bar (3D)**: the bar blockout with the bar_states look (portrait above the counter in a black frame, cold white light, the bulb cuts out every 9-20 s). The stand-ins are replaced by the character candidates (seated ones sit). Bartender sells a drink (10 min, you hold the glass). PATRON 1 teaches the airport stub, PATRON 2 has a `(test)` choice that makes him violent: he chases you, grabs you and holds you up while you choose; his decision is random for now (let go / choke out / turn you in). The exit next to the entrance leads back to the text.
4. **Speech** is the letters murmur (Stav's pick): each speaker has a pitch, only words the journal has learned are heard and shown clear, darker in the manhunt.
5. **Declared missing**: a deadline (placeholder 5 h). Then the manhunt: grey and red screen, planes leave, travel is riskier and can drop you into the **manhunt streets** (3D, see below). Test choices: declare missing now, wait 3 h.
6. **The bar during the manhunt**: the first visit is the **raid** (Stav's raid stage): patrons lined up, 4 soldiers (guard, patrol, two burning papers and film), fires, a crooked portrait with a wrong face. Sneak (crouch halves how far they see; the blackout almost blinds them). E on the portrait moves it: a hole and a box with a 4-digit padlock that never opens yet (the clues don't exist). Spotted = the last-chance page. Photographing in front of a soldier gets you noticed (soldiers are forbidden subjects). Later visits: the broken, empty bar.
7. **Manhunt streets (3D)**: manhunt toy E, by ear (2026-12-09: hunters heard not seen, clear close and blurred far; a dog on your scent trail; a whistle pulls everyone in; reach any of four WAY OUT exits), on top of toy B as it is (hunters patrol and chase, people point and call out with a danger shout, a follower, hiding spots, doors to helpful/harmful/dangerous houses, the slasher house), with the character candidates as the people. Reach any `WAY OUT` to get back to the text. Caught = last chance (escape, labor camp, death).
8. **Journal = string board** (Stav's pick): Tab anywhere, game paused, the run's facts and your photos pin themselves, cards drag, right-drag draws strings (a correct one unlocks a fact; there is one `k_test_string` test pair), sticky notes. **Losing the notebook** (test choices at NODE B): the board locks; if you don't get it back within 90 min (placeholder) it is sold to the regime and the manhunt starts.
9. **Run ends**: death, labor camp stub, airport exit stub. Knowledge and photos survive death (the menu can wipe them).

## Placeholders to replace (Stav's calls)

- Cast: who is who among the 8 candidates. For now patrons/people = worker + gray citizen, soldiers = rifle + guard, slasher house = host. When the "wrong" twins appear is undecided (F6 only).
- What sets off the violent patron and how your choice changes what he does.
- What makes the reporter injured or afraid (test keys 1-3).
- The padlock's number and its clues; what is behind it.
- The manhunt streets layout and the exits; the by-ear manhunt (toys E/F/G) is waiting for Stav's verdict.
- All text, numbers, times, the notebook sale time, which facts count as key.

## Testing

`tools/tests/run_sim.gd` plays a run by simulated input and prints PASS/FAIL (walk alley → stairs → main room, talk and learn a word, shoot and wind the SLR, crouch, journal open/close and pause, violent patron grab, raid stage, portrait and padlock, being spotted, manhunt street walk and WAY OUT, notebook sold). From the project root:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe" --path game --fixed-fps 60 -s ../tools/tests/run_sim.gd -- --shots=C:/temp/shots
```

Run it with a window (not `--headless`): the camera waits for a real frame.

## Files

| File | What |
|---|---|
| `game/data/events/run_skeleton.json` | All pages, choices, knowledge, bar lines and patrons (placeholder text) |
| `game/scripts/systems/run_state.gd` | Clock, deadline, manhunt, planes, notebook lost/sold, bar stage, photos, persistent knowledge |
| `game/scripts/systems/letters_voice.gd` | Letters murmur (babble toy synthesis) |
| `game/scripts/systems/mood.gd`, `game/shaders/mood.gdshader` | Calm vs manhunt grade (text pages and streets) |
| `game/scenes/characters/player.gd` | First-person player: movement toy states, crouch, hide, interaction, talk, the SLR |
| `game/scenes/characters/npc.gd`, `character_model.gd` | People: candidate models, sit, walk/run/grab, patrol, chase, hold |
| `game/scenes/locations/bar.*` | The bar, normal night and raid |
| `game/scenes/locations/manhunt_street.*` | Manhunt toy E (by ear) in the run |
| `game/scenes/ui/journal_board.gd` | The string board fed with the run |
| `game/scenes/decisions/decision_screen.*`, `game/scenes/main/main_menu.*` | Text pages and menu |
| `game/assets/models/characters/*.glb` | The 8 candidates and their wrong twins (from `art/blender/characters/export_characters_glb.py`) |

Reuses toy scripts without changing them (deleting those toys breaks the run): `toys/movement/bar_states` (tuning) and `toys/movement/_shared/synth.gd`, `toys/manhunt/_shared/street.gd`, `by_ear.gd`, `hunt_sounds.gd` and `last_chance.gd`, `toys/journal/string_board` and `_shared`, `toys/babble/_shared/letters_rig.gd`, `toys/style/_shared` (PS1 shaders), `toys/camera/_shared`, `toys/_shared/toy_util.gd`.

## iCloud gotcha

iCloud sometimes renames a freshly written file to `name 2.ext` (it even did it to `.git/HEAD`). If Godot says a script is missing, look for a `* 2.*` file next to it and rename it back.
