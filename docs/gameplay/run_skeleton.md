# Run skeleton (gray box)

A rough, end-to-end playable run, built only from Stav's decisions. **Every text and number is a placeholder** until Stav writes or tunes it. It is not a toy: it lives in the real game folders and is the frame the toys' winners will plug into.

## How to run

Open `game/` in Godot 4.7 and press **F5** (the main scene is now the skeleton's menu). Or from PowerShell:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "$env:USERPROFILE\iCloudDrive\Personal\Projects\Game - Foreign Relations\game"
```

The toy box is still reachable from the menu (and with F6 on `res://toys/toy_menu.tscn`).

**Keys.** Text pages: click a choice or press 1-9, Tab/J journal, F3 hides the debug line, Esc menu. Bar: WASD, mouse, E talk/use, Tab journal, Esc menu.

## What one run does

1. **Crash** (Stav): on the way to the airport, the cult flips the car. Choice: **run and go it alone** or **wait and face the consequences**. "Wait" leads to a *not designed yet* page with test buttons to each outcome.
2. **Text travel**: journal pages with a placeholder photo. TRAVEL NODE A / B, wait an hour, get gray clothing, go to the bar, go to the airport (only once the journal knows the way).
3. **The bar (3D, first person)**: gray-box room, three patrons and a bartender. Speech appears as text over their heads with babble blips. The speech is scrambled and clears as the journal knows more (Stav: gibberish clears through knowledge). PATRON 1 teaches the airport knowledge stub. The door leads back to the text.
4. **Time per action**: every choice and every talk costs minutes; the clock shows at the top.
5. **Declared missing** (Stav): a deadline (placeholder 4 h after the crash). Two test choices at NODE B move it closer or further. When it passes: a placeholder broadcast, the **manhunt** starts, the whole screen shifts from sun-bleached to **grey and red**, travel gets riskier, and **planes leave the airport** one by one.
6. **Run ends**: death, labor camp stub, airport exit stub. Ways in: the airport (exit), being stopped in **guest clothing** (Stav's rule ➜ labor camp), being caught during the manhunt (a placeholder **last chance** page: run = coin flip escape/death, give up = labor camp).
7. **Journal survives death**: only knowledge is kept (saved to `user://skeleton_journal.json`). Run 2 can go straight to the airport because the journal remembers the way. The menu can wipe it.

## Files

| File | What |
|---|---|
| `game/data/events/run_skeleton.json` | All pages, choices, knowledge entries and bar lines (placeholder text) |
| `game/scripts/systems/run_state.gd` | Clock, deadline, manhunt, planes, flags, persistent knowledge. Placeholder numbers at the top |
| `game/scripts/systems/mood.gd`, `game/shaders/mood.gdshader` | Calm vs manhunt screen grade |
| `game/scenes/main/main_menu.*` | Menu |
| `game/scenes/decisions/decision_screen.*` | Journal page + photo + choices, endings |
| `game/scenes/locations/bar.*` | The 3D bar |
| `game/scenes/ui/journal_overlay.gd` | The journal list |

Reuses from the toys (without changing them): `toys/camera/_shared/fp_rig.gd` and `sfx.gd`, `toys/journal/_shared/page_ui.gd`, `toys/_shared/toy_util.gd`.

## Not in yet (waiting on Stav or on toy verdicts)

All real text, the reporter's voice, the authored photos, what "wait" leads to, the labor camp section, other exits, chases and hiding in 3D, the camera, journal confiscation, day/night and curfew, rules beyond guest clothing, and all tuning numbers. Newer toys that could replace parts of this once Stav picks: `toys/manhunt` (street, last chance page), `toys/movement/bar_states` (a fuller bar with a violent patron), `toys/camera/slr_uses`, and the style toys in `toys/style/_shared/` (PS1 world and post shaders, calm/manhunt moods), which could replace the skeleton's own simple mood grade.
