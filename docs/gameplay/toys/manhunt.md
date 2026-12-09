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
| B | `b_hide_spots` | 3, 4, 5 |  3D gray-box streets after you're declared missing. Hunters patrol, chase on sight and search where they last saw you. People who see you point and call out. A follower tails you and reports you. Broadcasts count planes leaving. Round 2: **varied hiding**. Recesses (HIDE) hide you; doors (DOOR ?) open into **someone's house** that **helps** (they hide you, the street goes quiet) or **harms** (they give you away), or into a **dangerous person's house** ➜ the cat-and-mouse game from D. Door outcomes are placeholders shown on a journal page, and which door hides what is random per run (placeholder). Crouch behind cars and bins too. |
| C | `c_break_sight` | 3, 4, 5 | Same streets, but **no hiding spots**: hiding means getting out of view and staying unseen until the hunters give up. Round 2: **crouch (C) behind cars and trash bins**; hunters aim at your head, so low cover hides you when crouched. |
| D | `d_trapped_house` | Round 2 feedback | The **dangerous house** on its own: the door locks behind you, a slasher lives here, and you have to find the way out (placeholder: it moves between runs). Closets to hide in (E), furniture to crouch behind, and (placeholder, not Stav's idea yet) the slasher **hears you run**. Caught ➜ last-chance page. |
| E | `e_by_ear` | Round 4 answers (below) | Toy B's streets with **all its hiding kept**, but the hunt is **heard, not seen**: hunters lose their labels; boots, radio bursts, barking and panting come from them. **Close sounds are clear** (exact spot, full stereo); **far sounds blur** (muffled, and they drift around the real spot with flattened stereo, so you only know "over there"). **One dog follows your exact scent trail** (released 10 s after you start, where you started): faster than walking, slower than running, the trail can't be broken. When a dog reaches you it bays and every hunter comes; if you're hiding there, the first hunter to reach the spot pulls you out (last-chance page). **A hunter who spots you whistles** and every hunter and dog converges. **Four open WAY OUT exits** on the edges: reach any one. |
| F | `f_dog_pack` | Round 4 answers | E tuned with the **dogs leading**: three dogs let go one after another, two soldiers. |
| G | `g_dark_ears_only` | Round 4 answers | E tuned so **sound is nearly all you have**: no torches, thick fog. |

Shared in all 3D toys: **noise** (running is heard about 14 m away, walking 6 m, crouching 2 m; placeholder numbers; a hunter who hears you turns and searches there), **no hiding in view** (a door or hiding spot refuses while a hunter can see you, and mid-chase crouching behind cover doesn't count until you break his sight), **N** toggles day/night (night: darker, shorter sight, hunters carry torches), **1-3** pick slow / medium / fast hunters (tuning only), **R** restarts. The last-chance page has three placeholder choices covering the outcomes Stav named: get away, arrested and sent to the labor camp, killed.

### Round 4 answers (Stav, 2026-12-09, "Improve the manhunt" thread)

1. The manhunt in the skeleton isn't scary or tense enough.
2. The fear should come from **not knowing where the hunters are**.
3. You know they're near by **sound: boots, radios, dogs**.
4. **Close sounds are clear, far sounds are a blur** (a warning only).
5. **Dogs track your scent trail**: they follow where you walked; hide too long and they find you.
6. The trail **can't be broken**: you can only outpace the dogs.
7. The goal in a manhunt street is **any way out of the area**: several exits, pick one by ear.
8. The exits **stay open**; the hunt between you and them is the danger.
9. A hunter who spots you **whistles and every hunter and dog converges**.
10. Hiding: **keep everything as in toy B**; the dogs are added on top.

E, F and G are built from these (`game/toys/manhunt/_shared/by_ear.gd`, sounds in `hunt_sounds.gd`, all procedural placeholders). The run's manhunt streets (`scenes/locations/manhunt_street.gd`) now use E.

### How to run

Open `game/` in Godot 4.7, open `res://toys/toy_menu.tscn`, press **F6**, pick `manhunt › …`. Or from PowerShell:

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "$env:USERPROFILE\iCloudDrive\Personal\Projects\Game - Foreign Relations\game" res://toys/toy_menu.tscn
```

Keys are read as physical keys, so WASD works on any keyboard layout.

## Feedback log

| Date | Toy | Stav's notes |
|---|---|---|
| 2026-12-08 | A deadline text | "The deadline text should not exist, the clues should be in the text itself." Stav will go over all the text and write it so you can infer what happened behind the scenes. Toy archived to `game/toys/_archive/manhunt/`. |
| 2026-12-08 | B hide spots | Good, but should be varied: doorways might open into someone's house, beneficial or harmful. A dangerous person's house ➜ its own cat-and-mouse game, like being trapped in a house with a slasher. Built in round 2 (B + new D). |
| 2026-12-08 | C break sight | Fine; add crouching behind stuff like cars and trash bins. Built in round 2. |
| 2026-12-09 | B in the skeleton | "Still needs some work": not scary or tense enough. Q&A round 4 ➜ toys E, F, G. |
| 2026-12-08 | All | Add noise: running draws attention, crouching does less. You can't hide right in front of a hunter, you have to break line of sight first. Built in round 3 (all three toys). |

## Verdict

_Not decided yet._ Once decided, summarize in `docs/gdd/07_systems.md` and the GDD decision log.
