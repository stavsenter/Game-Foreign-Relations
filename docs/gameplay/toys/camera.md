# Toys · Camera

Covers both the reporter's **photo camera** and how the **first-person view** feels.

Toys are built only from Stav's ideas (GDD rule 1). Code: `game/toys/camera/<variant>/`. Nothing here is used by the real game. Earlier Claude-made camera code is archived as learning reference, not canon: `game/toys/_archive/camera/` (note: `game/toys/_archive/NOT_CANON_camera.md`).

## Stav's camera ideas

Answers from Stav, 2026-12-08, via the project chat (relayed by the coordinator):

1. **The camera** is an **old film SLR**.
2. **What it's for:** he wants several uses, among them **proof for endings**, **clues for the journal** and **revealing visions**. To be brainstormed with him. The supernatural stays **ambiguous** and is never resolved.
3. **Being seen with it** depends on the subject: **landmarks are fine; soldiers and misery are forbidden.**
4. **Film** can be **found or bought** (for example from **smugglers**, who are a source of gear).
5. A photo is **good or bad depending on what's in frame**.
6. Photos are **viewed in the journal**. (Decision screens use authored photos, not the player's.)
7. **The first-person view:** to be brainstormed with him. Movement feel changes with state (injury, fear, the manhunt). Graphics: PS1 jank, in the style of The Heilwald Loophole.
8. **Taking a photo** involves **manual focus and winding**: fiddly SLR steps that **cost precious seconds**.

### Still to work out with Stav

- What the camera is for: the full list of uses, and how each one works (item 2).
- How the first-person view itself should feel (item 7).

## Toys

| # | Toy | Built from | What it tries |
|---|---|---|---|
| 1 | `slr_focus_wind` | Ideas 1, 3, 5, 6, 8 | Raise an SLR, turn the focus ring, shoot, wind the film on. A timer shows how many seconds each photo cost. Presets 1-3 change only how fiddly focusing and winding are. The result lists what's in frame and whether it's in focus; a placeholder soldier notices if you shoot a forbidden subject in front of him. Tab shows the photos on a placeholder journal page. |
| 2 | `slr_uses` | Ideas 2, 4 (plus toy 1) | Same SLR, plus one plain reading of each use Stav named: a PROOF box ("proof for an ending" journal line), a CLUE box ("clue noted"), and a VISION box the eye can't see but the photo shows ("something is on the film that wasn't there"). Proof and clue only count if sharp and mostly in frame. Film is found (a box, +3) or bought (a smuggler, +6, no price yet), E to take. These readings are for Stav to react to, not decisions. |

For the skeleton build: `slr_focus_wind.gd` has two hooks, `_extra_room()` and `_after_photo(lines)`, which `slr_uses` uses; reuse the toy by extending it the same way.

Everything in the toy room is a labeled gray box (LANDMARK, SOLDIER, MISERY). Film count, timings and the presets are placeholder numbers for tuning, not design.

### How to run

Open `game/` in Godot 4.7, open `res://toys/toy_menu.tscn`, press **F6**, pick `camera › slr focus wind`. Or from PowerShell:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "$env:USERPROFILE\iCloudDrive\Personal\Projects\Game - Foreign Relations\game" res://toys/camera/slr_focus_wind/slr_focus_wind.tscn
```

## Feedback log

| Date | Toy | Stav's notes |
|---|---|---|
| | | |

## Verdict

_Not decided yet._ Once decided, summarize in `docs/gdd/07_systems.md` and the GDD decision log.
