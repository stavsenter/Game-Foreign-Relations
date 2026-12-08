> **LEARNING REFERENCE, NOT CANON.** Archived 2026-12-08. Written by Claude, not by Stav. Do not build from it. Canon lives in `docs/gdd/`.

# 08 · Game modes: decisions and 3D scenes

**Status:** the two-mode structure and the first-person 3D camera are locked. How the modes hand off is open.

The game moves between two modes. Both feed the same journal and the same run state.

## Decision mode (text)

- A framed screen: illustration or low-res 3D still, a block of text in the reporter's voice, and 2 to 5 choices.
- Choices can be locked or unlocked by knowledge (a word, a rule, a person) and by condition (injury, items, suspicion). Knowledge-unlocked options show as such, so the player feels their learning pay off.
- Some choices are timed (a guard is waiting for an answer).
- Untranslated words appear in the invented script until learned.
- Outcomes are data-driven events (see [11_tech.md](11_tech.md#content-as-data)).
- Models: Disco Elysium, Citizen Sleeper, Sunless Sea, Fear & Hunger's event screens.

**Used for:** conversations, interrogations, checkpoints, bribes, moral dilemmas, travel between places, vision sequences, death and sentence screens.

## 3D scene mode

- **First-person camera (decided 2026-12-08).** The player sees through the reporter's eyes; the camera mechanic can use the real viewfinder.
- Small, dense, explorable spaces in PS1 "dirty" low-poly style (see [10_art_audio.md](10_art_audio.md)).
- Player explores, observes, photographs, eavesdrops, reads signs, finds routes.
- Interacting with key things (a person, a door, a guard) usually drops into a decision event.
- Fog, darkness and audio do most of the horror work.
- Models: Silent Hill 1, Signalis, Mouthwashing, Puppet Combo.

**Used for:** the crash site, streets, the market, checkpoints, shrines, the camp, the airport, vision spaces.

## Hand-off rules (draft)

- 3D ➜ decision: interacting with a key object or NPC, entering a trigger zone, getting caught.
- Decision ➜ 3D: choosing to go somewhere, escaping, waking from a vision.
- Transitions should be quick and stylized (cut to black, a camera shutter, a page turn).
- Target ratio: open. Gut feel is roughly half and half by time.

## Open questions

- Are there real-time threats in 3D (chases, patrols), or is all danger resolved in decision mode?
- Do decision screens use painted art, low-res 3D renders, or both?
