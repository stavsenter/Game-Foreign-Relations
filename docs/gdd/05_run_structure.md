# 05 · Run structure (the roguelite loop)

**Status:** structure locked (knowledge-only progression, <20 min solved run). Pacing numbers are targets for the gameplay thread to tune.

## The loop

```
Crash ─► Explore / decide ─► Learn something ─► Die, get sentenced, or escape
  ▲                                                   │
  └──────────── Journal keeps the knowledge ◄─────────┘
```

1. **Every run starts at the crash** on the airport road. Same opening, small variations (see below).
2. The player alternates **decision events** and **3D scenes** (see [08_game_modes.md](08_game_modes.md)).
3. The run ends in one of the **run endings** below.
4. **Only knowledge carries over**: the journal and what the player remembers. No items, stats, money or unlocks.

## Outer Wilds rules we follow

- **The world is mostly fixed.** Knowledge only pays off if it stays true. Rules, words, people, places and routes are the same each run.
- **Variation lives at the edges:** which guard is on shift, your injuries, the weather, small random events, the order of patrols. Enough to stop pure memorization from feeling like a script, never enough to invalidate a lesson.
- **Some knowledge is gated by knowledge, not items.** A door opens because you know the word, the password, the rule or the time, not because you found a key last run.
- **A solved run takes under 20 minutes.** A player who knows everything can walk straight to an exit. This is a hard design constraint: every exit path must fit the budget.

## Run endings

| Ending type | Examples | Effect |
|---|---|---|
| **Death** | Shot at a checkpoint, a vision turns lethal, exposure, the crowd. | Run over. Journal adds a "lesson" line. |
| **Sentence** | Arrested and sent to a labor camp. | A **short playable camp section**, then the run ends one way or another (see below). |
| **Disappearance** | Taken by the cult, the visions, or something unexplained. | Run over. Feeds the supernatural ambiguity. |
| **Escape** | Airport, border, embassy, other exits found by knowledge. | A true ending. **Multiple exits, each with its own ending.** What you carry out (proof, people, the truth) can shade each one. |

## The labor camp section (decided 2026-12-08)

A sentence doesn't end the run on the spot. It drops the player into a **short playable camp section**:

- Shaped by the player's actions in the run so far (what they were arrested for, what they carry, who they met).
- Varies between runs: **different prisoners and guards** can appear.
- **Always ends the run**, one way or another: death, a slower fate, or something else the story thread designs. It is a source of knowledge (people, rumors, words, routes) rather than an exit.
- Keep it short so it never feels like a punishment that wastes time.

## Endings (decided 2026-12-08)

**Multiple exits, multiple endings.** Each exit (for example airport, border, embassy, river) leads to its own ending. The story thread designs the list; every exit must fit the under-20-minute solved run.

## Pacing targets (tune later)

- Early deaths: often within 2 to 5 minutes. They must be fast to restart, and funny or shocking enough to be worth it.
- Typical exploration run: 10 to 30 minutes.
- Solved run: under 20 minutes, including the crash.
- Total time to discover everything: open question (Outer Wilds is about 15 to 20 hours; we likely want less).

## Restart

Death screen ➜ journal update animation (the new entry writes itself) ➜ back to the crash. No menus in between. Target: under 10 seconds from death to control.

## Open questions

- How many exits and endings? Is there a "best" ending (e.g. escape with proof)?
- How the camp section's ending is decided (choices, timer, luck from the seed)?
- Does the in-world time (a day? three days?) matter, Outer Wilds-style, with timed world events?
