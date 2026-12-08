## Launcher for the journal toys. Open journal_toys.tscn and press F6 (Run Current Scene).
## Esc inside any toy comes back here.
extends Control

const Style = preload("res://toys/_archive/journal/_shared/style.gd")
const TOYS := [
	["A · Notebook pages", "res://toys/_archive/journal/notebook/notebook.tscn",
		"Auto-written notebook with section tabs, status stamps, unpulled threads. Also: the notebook gets confiscated."],
	["B · Rumor web", "res://toys/_archive/journal/rumor_web/rumor_web.tscn",
		"Same knowledge as a detective board: cards, red string, ? cards for leads you haven't followed."],
	["C · Filed notes", "res://toys/_archive/journal/filed_notes/filed_notes.tscn",
		"You file raw scraps yourself and choose how sure you are. Your later self heckles you in the margin."],
	["D · Word glossary", "res://toys/_archive/journal/glossary/glossary.tscn",
		"Guess the invented script from context. The journal confirms guesses in batches. Words translate in the world."],
	["E · Death loop", "res://toys/_archive/journal/death_loop/death_loop.tscn",
		"A 2-minute text run. Die, the lesson writes itself, restart. Knowledge opens new choices and two exits."],
]


func _ready() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Style.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 760
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	v.add_child(Style.label("FOREIGN RELATIONS · JOURNAL TOYS", 26, Style.PAPER, true))
	v.add_child(Style.label("Five rough takes on the reporter's journal. Play each for a few minutes. Esc returns here. Each toy saves its own journal, so deaths and quitting keep what you learned.", 15, Style.DIM))
	for t in TOYS:
		var b := Button.new()
		b.text = t[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func(): get_tree().change_scene_to_file(t[1]))
		v.add_child(b)
		v.add_child(Style.label(t[2], 14, Style.TEXT))
