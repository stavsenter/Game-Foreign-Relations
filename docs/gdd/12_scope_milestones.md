# 12 · Work order and the toy-first method

## Stav's decisions

**Work order:** GDD ➜ style and graphics (Blender MCP) ➜ storyboard ➜ structure and gameplay.

**Toys first.** Every game system (the journal, the camera, movement…) is made into a **"toy"** first, to fine-tune it. Follow **Vlambeer's shotgun approach**: make **multiple toys** that replicate a system until we land on something that **feels good and interesting**.

Working conventions (folders only):
- Toys live in `game/toys/<system>/<variant>/`, isolated from the main game.
- What each toy tried and Stav's verdict go in `docs/gameplay/toys/<system>.md`.
- What a toy tries comes from Stav (rule 1 in the [README](README.md)).

## Questions to ask Stav

- What do you want in the first playable version?
- Which systems get toys first?
- For each system: what should the toys try?
