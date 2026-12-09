# Toys · First-person movement

**Status:** ARCHIVED 2026-12-08. The five toys below were Claude's own ideas, made before Stav's rule that content and ideas come from him. They are a **learning reference, not canon**. New movement toys will be built only from Stav's ideas (section "Stav's movement ideas" at the bottom).

Code: `game/toys/_archive/movement/<variant>/`. Shared bits (gray-box room, Watcher, HUD, synth footsteps, base body) in `game/toys/_archive/movement/_shared/`. Nothing here is used by the real game.

## How to run the archived toys

- **From the editor:** open `game/` in Godot 4.7, open `res://toys/_archive/movement/movement_switcher.tscn`, press **F6** (Run Current Scene). Or open any variant's `.tscn` and press F6.
- Archived toys are not listed in the toy box (it skips `_archive`).
- **From PowerShell:**
  ```powershell
  & "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "$env:USERPROFILE\iCloudDrive\Personal\Projects\Game - Foreign Relations\game" res://toys/_archive/movement/movement_switcher.tscn
  ```

In every toy: mouse look, WASD, **R** reset, **F1** hide help, **Tab** next toy, **M** movement menu, **Esc** toy box. Keys are physical, so they work on a Hebrew layout too.

## The room (same for all five)

Dark, foggy gray-box with 25 cm checker squares so speed is readable.

- **South room** (spawn): table you can crouch under, knee-high wall, 18° ramp up to a platform, crates, a locker on the west wall.
- **Partition** with a doorway and a knee-high crawl vent.
- **North room:** the **Watcher**, a faceless figure that sweeps a sight cone toward the doorway. Its face glows red as it notices you. It never moves or attacks. Pillars, a dark north-west corner.
- **East corridor:** 20 m straight lane with a flickering light, for sprinting.

## The five archived toys (reference only)

| # | Toy | What it tries | Keys inside |
|---|---|---|---|
| 1 | `heavy_walk` | Body hurt by the crash. Momentum (slow to start and stop), a limp: the injured step is longer, weaker and dips the head toward that side, the view turns late, random stumbles. | 1 Unhurt · 2 Hurt · 3 Badly hurt · 4 swap leg |
| 2 | `lean_peek` | Caution as a verb. Q/E lean (head moves 45 cm and tilts, the body stays put, can't lean through walls), Alt careful steps, right mouse to stare (zoom). Footsteps make noise. Watcher: seeing your body fills "seen" fast, your head alone slowly. | Q/E · Alt (Z toggles) · RMB · T hold/toggle lean |
| 3 | `stamina_sprint` | Running as a desperate resource. Shift sprint for a few seconds, then winded: forced slow walk, heaving camera, narrower view, audible breathing, can't sprint until recovered. | 1 Short burst (5 s) · 2 Long run (10 s) · 3 Desperate (3 s) · H hide bar |
| 4 | `bob_sway` | The same body with five camera personalities: Off, Subtle, Classic, Heavy (look lag, strafe tilt), Dosed (wandering horizon, breathing FOV, tint). Optional held camera shows hand sway. | 1-5 · V held camera · Shift faster |
| 5 | `crouch_hide` | Hiding as the main defence. Crouch (slow, quiet, lower view), can't stand up under things, hide zones (under the table, dark corner), a locker you climb into and watch the room through slits. Exposure × Watcher sight = getting noticed. | Ctrl/C · T hold/toggle · E/F locker |

## Questions these toys raised (only if useful to Stav)

1. Which one *feels* like a stranded, frightened reporter? Which feels like a different game?
2. Walk speed: too slow, right, or too fast? (Normal walk is 2.6 m/s everywhere except the injured levels.)
3. Head bob: which level (1-5 in `bob_sway`) is right for normal play? Is "Dosed" a good base for vision sequences?
4. Sprint: should it exist at all? If yes, how long, and should stamina be shown or only felt?
5. Lean and crouch: both, one, or neither? Hold or toggle?
6. Injury: should the body state from decision mode (GDD 07 *Condition*) change how you walk in 3D?
7. Does the Watcher make you want real-time stealth in 3D (open question in GDD 07/08)?

## Feedback log

| Date | Toy | Stav's notes |
|---|---|---|
| | | |

## Verdict

_Not decided yet._ Once decided: what goes into the game (likely a combination), the numbers, and which toys get thrown away. Then summarize it in `docs/gdd/07_systems.md` and the GDD decision log.

## Stav's movement ideas

Answers from Stav, 2026-12-08 (via the project chat). New toys go in `game/toys/movement/<variant>/`, one per idea he gives.

1. **Feel:** how moving feels changes with state: injury, fear, the manhunt.
2. **Actions besides walking:** he wants several. List to be worked out with him (see below).
3. **Reference:** none for movement; find it through toys. (Graphics reference elsewhere: The Heilwald Loophole, PS1 jank, low poly, dirty and grimy.)
4. **Test room:** a bar. His example 3D scene: going around a bar talking to patrons, ordering a drink and investigating for clues. Bars are run-down places where people drink their sorrows away; some patrons might get violent.
5. **Ruled out:** nothing.

Already decided elsewhere (Stav): 3D has chases and hiding; being caught cuts to a text choice; the reporter's hands are visible when holding or using things.

### Actions list

_Being worked out with Stav._

### Toys built from Stav's answers

**`game/toys/movement/bar_states/`** (2026-12-08, built on Stav's "run with the answers you have"). A gray-box bar containing only things Stav named:

- Movement feel changes with state: **1 normal · 2 injured · 3 afraid · 4 hunted**. All numbers are placeholders. **F2** opens a tuning panel (speed, run speed, acceleration, bob, sway, roll, limp, look lag, breathing, field of view per state); *Save* writes `bar_states/tuning.json`, which the toy loads next time.
- Talk to patrons and the bartender (E) → placeholder text choice.
- Order a drink at the counter (E) → hands appear holding a glass; left mouse sips, G puts it down.
- Investigate clues (E picks up, hands visible; hold right mouse to turn it; E puts it back). Three clue placeholders.
- Run (Shift) for chases. Hide: crouch (Ctrl/C) in the booths or behind the crates in the back room.
- A patron who turns violent: **P** is a placeholder trigger (Stav hasn't said what sets it off). It chases you, loses you if it can't see you, and if it catches you the game cuts to a placeholder text choice.

Run it from the toy box (`res://toys/toy_menu.tscn`, under MOVEMENT) or open `bar_states.tscn` and press F6.

#### Stav's feedback, round 1 (2026-12-08) and what changed

Stav: "Remove hunted I dont like it, make it so fear shakes more, it should make it very difficult to take pictures. Talking to people shouldnt cover the whole screen, they should babble with the text appearing at the bottom and then a multiple choice question appearing near the bottom, think like in fallout 3. When caught by a patron he should hold you in front of him like hes deciding what to do with you (let you go, choke you out, turn you in), thats where a multiple choice action should come up."

- **Hunted removed.** States are now 1 normal · 2 injured · 3 afraid.
- **Fear shakes:** new `shake` value per state (afraid is highest), a tremor plus random jolts. It's 4× worse through the camera viewfinder (hold **Q**, left mouse takes the picture, a thumbnail shows what you got). The camera here is a stand-in so the shake can be felt; the real camera is the SLR toy in `game/toys/camera/slr_focus_wind`.
- **Talking:** the bar stays on screen. The view turns to the person and zooms in a little, they babble (the letters murmur Stav picked, per-person pitch), the line types out at the bottom, then numbered choices appear under it (click or 1-3).
- **Caught:** the patron holds you up in front of him with his arms out, and the choice comes up there: `[action 1-3]` placeholders. His decision (let you go / choke you out / turn you in) is **random for now**, because how your action affects it isn't decided. Let go drops you back; choke out and turn in fade to black and restart.
