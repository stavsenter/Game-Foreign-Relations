# Toys · Babble speech

Toys are built only from Stav's ideas (GDD rule 1). Code: `game/toys/babble/<variant>/`, shared in `game/toys/babble/_shared/babble_rig.gd`. Sample sounds and screenshots: `art/style/screens/toys/` (`*_syllable.wav`, `babble_*.png`).

## Stav's idea used

No voice acting. Speech is shown as text over the 3D scene, and people talk in **babble sounds (garbled vocal blips)** (Stav, 2026-12-08, `docs/gdd/10_art_audio.md`).

## Placeholders

The three lines spoken are marked `[placeholder]` and only test timing and readability. Text style (font, size, outline, bottom-center) is a placeholder too.

## Toys

Each runs in the style toy's street (M still switches mood). **E** makes someone speak: the text types on at 30 letters a second with babble.

| # | Toy | What it tries |
|---|---|---|
| 1 | `blips` | Short pitched square-wave beeps, one per letter. |
| 2 | `murmur` | Vowel-shaped syllables (a buzzing voice through vowel filters), one every two letters, like muffled speech in an unknown language. |
| 3 | `loudspeaker` | The murmur pushed through a cheap, clipped, low-fi speaker. |

## Verdicts

_Waiting for Stav._

### Stav's verdict (2026-12-08)

In his words: "we will use murmuring, make it a bit weirder starting out, make sure different npcs can have different pitches and slowly ungarble it, can you do like in animal crossing where the murmurs are basically reading out the letters quickly? that way when you figure out what they say you can hear the letters accordingly"

`blips` and `loudspeaker` are dropped; `murmur` is the base.

| # | Toy | What it tries |
|---|---|---|
| 4 | `letters_ungarble` | Built from the verdict. Every letter a-z has its own fixed sound (its phoneme: vowels, bursts for b/d/t/k, hiss for s/f/z, hum for m/n/l/r), read out letter by letter at 16 letters a second. The same letter always sounds the same, so a known word can be heard in it. Three placeholder speakers (low, middle, high pitch); E cycles them. **Garble** starts at 1 (weird: letter sounds pushed off-key, metallic ring, wobbling voice, breathy, smeared) and drops 0.1 after each line heard; [ and ] set it by hand. Listen without running: `art/style/screens/toys/letters_line_garble_100.wav`, `_50`, `_0`. |

Open with Stav: should learned letters (not just words) ever come through? (Only asked if it matters.)

### Stav's answer: what ungarbles the speech (2026-12-08)

**Words learned in the journal.** Only the words the player has figured out become clear; everything else stays garbled. Not time, not lines heard.

`letters_ungarble` now works that way: the automatic drop after each line is gone. Letters of a learned word play clear; letters of every other word stay garbled (level set with [ ]). **K** learns the next word of the last line, standing in for the journal. Listen: `art/style/screens/toys/letters_line_none_known.wav`, `_some_known.wav` ("this", "test", "line" learned), `_all_known.wav`. (The earlier `letters_line_garble_*` clips are replaced.)

### Stav's note (2026-12-09): only aggressive in danger

In his words: "the murmur is a bit too aggressive, it should only become aggressive when the player is in dangerous, like in the heilwald loophole where the doctors "where are you going" becomes distorted and terrifying"

`letters_ungarble` now has two separate layers:
- **Unknown words:** a soft, gentle murmur (letters slightly off and muffled). Learned words are clear. No metallic or harsh sound in calm.
- **Danger** (0 to 1): the voice drops and drags, wobbles, rings metallic, gets gritty and clipped, louder and slower. In the toy, danger follows the manhunt (M); [ and ] set it by hand. What counts as "danger" in the real game is open with Stav.

Listen: `art/style/screens/toys/letters_line_calm_none_known.wav`, `letters_line_calm_some_known.wav`, `letters_line_danger_none_known.wav`. (Replaces the previous `letters_line_*_known.wav` clips.)

### Stav's note (2026-12-09): danger is ear-piercing

In his words: "the direction is good but the manhunt murmur is ear piercing, it needs to sound menacing while not completely blowing out my ears"

Changed: no more hard clipping or high metallic ring. Danger now uses a low growl (28-55 Hz modulation), soft saturation, a dark low-pass that strips the harsh highs, and a lower voice. It plays at the same loudness as calm (before it was about 3x louder). Clip replaced: `letters_line_danger_none_known.wav`.
