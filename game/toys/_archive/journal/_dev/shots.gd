extends Node
## Dev-only: drives each toy and saves screenshots. Delete freely.
const OUT := "C:/Users/stav8/AppData/Local/Temp/claude/s/758142185964/scratchpad/shots/"

func disc(toy, id):
	for d in toy.store.world.discoveries:
		if d.id == id:
			toy.world_panel._on_pressed(d)

func wait(s):
	await get_tree().create_timer(s).timeout

func shot(name):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + name + ".png")

func _ready():
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("journal_toy_"): DirAccess.remove_absolute("user://" + f)
	var t = load("res://toys/journal/journal_toys.tscn").instantiate(); add_child(t); await wait(0.5); await shot("0_launcher"); t.queue_free()

	t = load("res://toys/journal/notebook/notebook.tscn").instantiate(); add_child(t); await wait(0.3)
	t.show_hints = true
	for id in ["talk_old_woman", "watch_square"]:
		disc(t, id); await wait(0.2)
	await wait(3.0); await shot("a1_notebook")
	disc(t, "die_statue"); await wait(4.0); await shot("a2_death")
	t.overlay._close(); await wait(0.5); await shot("a3_lessons")
	t._flip_to("Rules"); await wait(0.3); await shot("a4_rules"); t.queue_free()

	t = load("res://toys/journal/rumor_web/rumor_web.tscn").instantiate(); add_child(t); await wait(0.3)
	t.pan_to_new = false
	for id in ["talk_old_woman", "watch_square", "ferryman", "drink_pump", "checkpoint"]:
		disc(t, id); await wait(0.2)
	await wait(1.5); await shot("b1_web"); t.queue_free()

	t = load("res://toys/journal/filed_notes/filed_notes.tscn").instantiate(); add_child(t); await wait(0.3)
	disc(t, "talk_old_woman"); await wait(0.2)
	t.selected = 1; t.pick_section = "Rules"; t.pick_certainty = "confirmed"; t._file_selected(); await wait(0.2)
	t.selected = 0; t.pick_section = "People"; t.pick_certainty = "observed"; t._rebuild_inbox(); await wait(2.0); await shot("c1_filed"); t.queue_free()

	t = load("res://toys/journal/glossary/glossary.tscn").instantiate(); add_child(t); await wait(0.3)
	t.guesses = {"forbidden": "forbidden", "enter": "enter", "water": "water"}
	for c in t.data.contexts: t._visit(c.id)
	t.picking = "leader"; t._visit("plinth"); t.picking = "leader"; t._show_bank()
	await wait(0.5); await shot("d1_glossary"); t.queue_free()

	t = load("res://toys/journal/death_loop/death_loop.tscn").instantiate(); add_child(t); await wait(0.3)
	t._go("square"); t._go("old_woman"); t._go("square"); await wait(3.0); await shot("e1_loop")
	t._go("checkpoint"); t.show_locked = true; t._show_node(); await wait(3.0); await shot("e2_checkpoint")
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("journal_toy_"): DirAccess.remove_absolute("user://" + f)
	get_tree().quit()
