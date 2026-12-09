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
| 2026-12-08 | `slr_focus_wind` | "I like the slr focus wind system but make it slower and a bit more difficult, maybe add a quick time event that you can press spacebar again to wind faster" |

| 2026-12-08 | `slr_focus_wind` | "when pressing space the bar should fill on its own ... think of reloading mechanic from gears of war" |

| 2026-12-08 | `slr_focus_wind` | "better but make it more erratic, I want it to be difficult under duress, also when afraid it should be even harder" |

| 2026-12-09 | `slr_focus_wind` | "sometimes the green bar is like in the end ... make sure its always near the start towards the middle" |

### Changes from that feedback (2026-12-08)

- **Slower:** winding now takes 1.4 / 2.0 / 2.8 s for presets 1-3 (was 0.35 / 0.9 / 1.6). Raising the camera is slower (speed 3.2, was 5.0). Default preset is 2.
- **Harder:** focus ring steps are smaller (0.08 / 0.05 / 0.035, was 0.25 / 0.10 / 0.05), and the in-focus band is narrower (0.87x to 1.15x the focus distance, was 0.8x to 1.25x).
- **Quick time event:** a green zone appears at a random spot on the winding bar. Let go of Space and tap it again while the bar is in the zone, and the rest winds 3x faster. Tapping outside the zone uses up the chance for that frame. Measured on preset 2: about 2.0 s plain, about 1.3 s with the quick time event hit.

All numbers are still placeholders. `slr_uses` gets the same changes because it extends this toy.

### Winding like an active reload (2026-12-08)

Stav: "when pressing space the bar should fill on its own, right now I need to hold space and then let go and then press space again, think of reloading mechanic from gears of war".

- **One tap of Space** starts winding; the bar fills on its own (1.4 / 2.0 / 2.8 s by preset).
- **Tap again inside the green zone:** the rest winds 3x faster.
- **Tap outside it:** the film jams, as in Gears of War's active reload; the rest winds at half speed.
- Measured on preset 2: about 2.0 s if you don't tap again, about 1.3 to 1.7 s with a hit (depends where the zone is), about 3.7 s with an early miss.

### Erratic, harder when afraid (2026-12-08)

Stav: "better but make it more erratic, I want it to be difficult under duress, also when afraid it should be even harder".

- **Erratic:** the bar no longer fills at a steady speed; it surges and slows unevenly (never below a quarter of normal speed), so the moment it reaches the green zone is hard to predict.
- **Afraid** (key **3**; keys 1-3 are the same normal / injured / afraid states as the movement toy `movement/bar_states`, and the presets moved to **P**). Afraid also gets the movement toy's view shake (about 10° through the viewfinder). What makes the reporter afraid in the real game is Stav's call. When afraid: the swings are bigger and faster, the lever **catches** for 0.15-0.4 s at random (about 1.3 times a second), the green zone is **half as wide** and **slides back and forth**.
- Measured with instant reactions on preset 2: calm 1.1-1.7 s, afraid 1.2-4.7 s. A human will miss far more than the test did.

## Verdict

**Keep the SLR focus-and-wind system** (Stav, 2026-12-08), slower and a bit harder, with the winding quick time event. Final numbers not decided yet. Once decided, summarize in `docs/gdd/07_systems.md` and the GDD decision log.

### Green zone placement (2026-12-09)

Stav: "sometimes the green bar is like in the end, that doesnt make sense, make sure its always near the start towards the middle". The zone now always sits between 15% and 55% of the bar, also while it slides when afraid.
