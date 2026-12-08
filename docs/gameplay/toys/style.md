# Toys · Style (look)

Toys are built only from Stav's ideas (GDD rule 1). Code: `game/toys/style/<variant>/`, shared pipeline in `game/toys/style/_shared/`. Screenshots: `art/style/screens/toys/` (overview: `style_toys_sheet.png`). Nothing here is used by the real game yet. Pre-rule look tests are archived as learning reference, not canon: `game/toys/_archive/style/`, `docs/archive/style/`.

## Stav's look ideas used

From `docs/gdd/10_art_audio.md` (Stav, 2026-12-08):
- PS1 jank, low poly, dirty and grimy; main reference **The Heilwald Loophole**.
- Calm = **mildly sun-bleached, with a bit of color permeating through the bleakness**; manhunt or lockdown = **grey and red and scary**; **the contrast should be jarring**.
- City: mostly concrete with hints of nature, North Korea meets Miami (tropical, coastal, faded art-deco and pastel).
- First person; eerily empty streets.

## Placeholders (open with Stav, swap when he picks)

- Exact colors (color brainstorm open): pastels, state red flags, siren red, fog colors are guesses in `_shared/moods.gd` and `mood_rig.gd` (`TINTS`).
- People are grey block figures (guards/citizens/Leader looks still open).
- The boulevard layout, tower and flag poles are only a test set, not level design.

## Toys

All three share the same street. **M** switches calm / manhunt. WASD + mouse, P screenshot, Esc back to the toy box.

| # | Toy | What it tries |
|---|---|---|
| 1 | `hard_cut` | Medium PS1 jank (320x240, full vertex jitter and affine warp). Calm to manhunt in a single frame: the jarring contrast as a light switch. |
| 2 | `slow_drain` | Same jank. The color drains and grey fog rolls in over 4 seconds, so you watch the city turn. |
| 3 | `siren_crunch` | Heavier jank (256x192, coarser jitter, grain). Instant switch, then red siren lamps pulse on every loudspeaker pole. |

How the manhunt look works in all three: the post-process removes all color except red, sun goes out, ambient drops, fog closes in from 130 m to 60 m and turns dark grey, red lights switch on.

## Verdicts

_Waiting for Stav._
