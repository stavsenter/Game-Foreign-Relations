# Camera toys: learning reference, not canon

Started 2026-12-08 and stopped half-built when Stav's rule (no content and no ideas without him) arrived. Nothing here is a design decision.

What exists in `camera/_shared/` (code only, never run, no toy scenes):
- `fp_rig.gd`: first-person body with tunable FOV, mouse lag, head bob, sway, lean.
- `photo_camera.gd` + `photo_eval.gd`: renders a real photo from a second camera and scores what is in frame (cut off, hidden, too far, too dark, out of focus, shaky).
- `viewfinder_overlay.gd`, `photo.gdshader`: viewfinder drawing and print look (grain, develop fade).
- `tuning_panel.gd`: live sliders that save to a `tuned.cfg`.
- `toy_world.gd`, `guard.gd`, `sfx.gd`, `pause_menu.gd`, `vignette.gdshader`: test room, a patrolling figure, placeholder sounds, menus.

Paths inside the scripts still point at `res://toys/camera/...`, so they will not load from here without editing. Reuse the techniques, not the content.
