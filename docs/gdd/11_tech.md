# 11 · Engine and tools

## Stav's decisions

- Built in **Godot** (project in `game/`; see the root `README.md` for folders).
- Art made in **Blender via MCP**.
- Systems are prototyped as **toys** in `game/toys/<system>/<variant>/` ([12](12_scope_milestones.md)).

Technical architecture is implementation, not content: the build thread decides it, and checks with Stav on anything that shapes how the game plays.

## Questions to ask Stav

- Godot version (toolchain thread proposes 4.7)?
- Target platforms?
- Saving: how should it work for the player?
