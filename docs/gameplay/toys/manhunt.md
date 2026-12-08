# Toys · Manhunt (and the "declared missing" deadline)

Toys are built only from Stav's ideas (GDD rule 1). Code: `game/toys/manhunt/<variant>/`. Nothing here is used by the real game. Every line of text, number and layout in these toys is a **labeled placeholder**; the content is Stav's to decide. Earlier Claude-made gameplay toys (made before rule 1) are archived as learning reference, not canon: `game/toys/_archive/` (note: `NOT_CANON_gameplay.md`).

## Stav's ideas these toys use

From Stav's answers, 2026-12-08 (full list: [../core_loop.md](../core_loop.md)):

1. **Time passes per action.** Day and night change the world (curfew, different dangers).
2. A deadline looms: being **declared missing**. It gets **shorter or longer depending on the player's choices**.
3. Once declared missing, a **manhunt** starts and the **airport starts clearing of airplanes**.
4. **Danger is read from the world** (people's reactions, followers, broadcasts). **No meter.**
5. **3D has chases and hiding.** Being **caught by a chaser cuts to a text choice: a last chance.**
6. The decision screen is a **journal page with an authored photo attached**.
7. Text is for travel and decisions; 3D is for movement and interacting.
8. Rules and the manhunt get toys first. Stav said on 2026-12-08: run with the answers we have, skeleton soon.

### Still to work out with Stav

What the player sees and hears as the manhunt starts and closes in; who hunts him and how they search; what a chase and hiding look like; which choices move the deadline. (Asked in the gameplay thread.)

## Toys

| # | Toy | Built from | What it tries |
|---|---|---|---|
| A | `a_deadline_text` | 1, 2, 3, 4, 6, 7 | The run as travel and decisions on a journal page. Each action costs time. Placeholder choices push "declared missing" later or sooner. You only learn it's coming from placeholder signs in the world. Once declared missing, planes start leaving and a chaser can catch you ➜ the last-chance page. Toy switches: how many signs (none / sparse / dense), reveal the hidden deadline. |
| B | `b_hide_spots` | 3, 4, 5 | 3D gray-box streets after you're declared missing. Hunters patrol, chase on sight and search where they last saw you. People who see you point and call out (hunters come to look). A follower tails you and reports you. Broadcasts count planes leaving. **Hiding = marked hiding spots** (E); you're found only if a hunter saw you go in. Caught ➜ last-chance page. |
| C | `c_break_sight` | 3, 4, 5 | Same as B, but **no hiding spots**: hiding means getting out of view and staying unseen until the hunters give up. |

Shared in both 3D toys: **N** toggles day/night (night: darker, shorter sight, hunters carry torches), **1-3** pick slow / medium / fast hunters (tuning only), **R** restarts. The last-chance page has three placeholder choices covering the outcomes Stav named: get away, arrested and sent to the labor camp, killed.

### How to run

Open `game/` in Godot 4.7, open `res://toys/toy_menu.tscn`, press **F6**, pick `manhunt › …`. Or from PowerShell:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "$env:USERPROFILE\iCloudDrive\Personal\Projects\Game - Foreign Relations\game" res://toys/toy_menu.tscn
```

Keys are read as physical keys, so WASD works on any keyboard layout.

## Feedback log

| Date | Toy | Stav's notes |
|---|---|---|
| | | |

## Verdict

_Not decided yet._ Once decided, summarize in `docs/gdd/07_systems.md` and the GDD decision log.
