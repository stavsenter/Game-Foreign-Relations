> **LEARNING REFERENCE, NOT CANON.** Archived 2026-12-08. Written by Claude, not by Stav. Do not build from it. Canon lives in `docs/gdd/`.

# 10 · Art and audio direction (foundation)

**Status:** direction only. The style thread builds the real style guide in `art/style/` and look tests with Blender MCP and Godot shaders.

## Visual target: PS1 "dirty" low-poly

- Low poly counts, chunky silhouettes.
- Low-res textures (64 to 256 px), **nearest filtering**, limited palettes.
- Shader tricks in Godot: vertex snapping (jitter), affine texture warping, color dithering, low internal resolution upscaled, distance fog, vertex lighting.
- "Dirty": grime, stains, wet surfaces, fog, flicker, cheap-looking light.
- References: Silent Hill 1, Signalis, Mouthwashing, Puppet Combo titles.

## World look

- Brutalist concrete, socialist-realist murals, propaganda posters in an invented script.
- Grey, mud brown, faded state red; color is rare and means something (the Leader, the visions).
- Visions: Beksiński-like organic, bony, cathedral-sized imagery, rendered in the same low-poly language so they're never clearly "a different game".
- War photojournalism framing for stills, photos and decision-screen art.

## UI

- The journal is the main UI. Should look like a real, worn reporter's notebook (paper, handwriting, taped photos).
- Decision screens: minimal frame, typewriter or ink text, choices as notebook lines? (style thread)
- Invented script must be legible as a writing system, not noise.

## Audio

- Dark ambient beds, Akira Yamaoka-style industrial texture.
- Distorted state radio and **loudspeaker broadcasts** as a constant layer; their content can teach rules and words.
- Cheerful propaganda music as a dark-humor device, often over horror.
- Language: invented speech (gibberish built on consistent rules so learned words are recognizable).
- Silence before death.

## Open questions for the style thread

- Final palette and resolution (240p? 320x240 internal?).
- The 3D view is first person: do we see the reporter's hands (holding the notebook, the camera)? Likely yes; the style thread decides.
- Voice acting: none, gibberish barks, or radio-only voices?
