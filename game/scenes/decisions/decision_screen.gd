## RUN: the text decision screen. A journal page with an attached photo
## (Stav: authored photos; here a noise placeholder) and the choices.
## Flow and text come from res://data/events/run_skeleton.json. Leads into the bar (3D), and during the
## manhunt a risky trip can cut into the 3D manhunt streets.
extends Control

const PAGE := preload("res://toys/journal/_shared/page_ui.gd")
const U := preload("res://toys/_shared/toy_util.gd")

var _photo_slot: Control
var _text_box: VBoxContainer
var _choices: VBoxContainer
var _header: Label
var _debug: Label
var _journal: JournalBoard
var _visible_choices: Array = []


func _ready() -> void:
	RunState.ensure_loaded()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	U.bg(self, Color(0.09, 0.085, 0.08))

	_header = U.label("", 16, U.DIM)
	_header.position = Vector2(40, 18)
	_header.size = Vector2(1200, 24)
	add_child(_header)

	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", PAGE.box(PAGE.PAPER, PAGE.PAPER_EDGE, 3, 28))
	paper.position = Vector2(60, 60)
	paper.size = Vector2(1160, 800)
	add_child(paper)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	paper.add_child(row)
	_photo_slot = VBoxContainer.new()
	row.add_child(_photo_slot)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 18)
	row.add_child(right)
	_text_box = VBoxContainer.new()
	_text_box.add_theme_constant_override("separation", 10)
	right.add_child(_text_box)
	right.add_child(HSeparator.new())
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	right.add_child(_choices)

	_debug = U.label("", 13, Color(0.55, 0.75, 0.55))
	_debug.position = Vector2(40, 900)
	_debug.size = Vector2(1200, 50)
	add_child(_debug)

	Mood.attach(self)
	_journal = JournalBoard.attach(self)
	show_node(RunState.node)


func show_node(id: String) -> void:
	RunState.node = id
	var n: Dictionary = RunState.data().nodes[id]
	for k in n.get("learn", []):
		RunState.learn(k)

	for c in _photo_slot.get_children():
		c.queue_free()
	_photo_slot.add_child(PAGE.photo(U.noise_still(96, 64, int(n.get("photo", 1)),
		Color(0.9, 0.85, 0.7)), 340))

	for c in _text_box.get_children():
		c.queue_free()
	if RunState.just_declared:
		RunState.just_declared = false
		var why := " (the notebook was sold to the regime)" if RunState.notebook_sold else ""
		_text_box.add_child(PAGE.label("[PLACEHOLDER BROADCAST] You have been declared missing." + why, 20, PAGE.LEAD))
	if RunState.notebook_lost() and not RunState.notebook_sold:
		_text_box.add_child(PAGE.label("[PLACEHOLDER] Your notebook is gone. (Sold in %d min unless you get it back.)" % RunState.sold_in(), 16, PAGE.LEAD))
	var body := PAGE.label(str(n.text), 22)
	_text_box.add_child(body)
	PAGE.write_in(body, 90.0)

	for c in _choices.get_children():
		c.queue_free()
	_visible_choices = []
	if n.get("end", false):
		_add_choice("Start the next run (the journal is kept)", func():
			RunState.new_run(true)
			show_node(RunState.node))
		_add_choice("Main menu", func():
			RunState.new_run(true)
			get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn"))
	else:
		for c in n.get("choices", []):
			if _choice_visible(c):
				_add_choice(str(c.label), _choose.bind(c))
	_refresh_header()


func _add_choice(text: String, cb: Callable) -> void:
	var i := _visible_choices.size() + 1
	var b := U.button("%d.  %s" % [i, text], 20)
	b.add_theme_color_override("font_color", PAGE.INK)
	b.add_theme_color_override("font_hover_color", PAGE.LEAD)
	b.pressed.connect(cb)
	_choices.add_child(b)
	_visible_choices.append(cb)


func _choice_visible(c: Dictionary) -> bool:
	if c.has("needs") and not RunState.knows(c.needs):
		return false
	if c.has("hide_if_flag") and RunState.flags.has(c.hide_if_flag):
		return false
	if c.get("needs_flights", false) and RunState.flights_left() <= 0:
		return false
	if c.get("no_flights", false) and RunState.flights_left() > 0:
		return false
	if c.get("needs_manhunt", false) and not RunState.manhunt():
		return false
	if c.get("hide_in_manhunt", false) and RunState.manhunt():
		return false
	if c.get("lose_notebook", false) and RunState.notebook_lost():
		return false
	if c.get("recover_notebook", false) and (not RunState.notebook_lost() or RunState.notebook_sold):
		return false
	return true


func _choose(c: Dictionary) -> void:
	RunState.advance(int(c.get("minutes", 0)))
	if c.has("deadline_shift"):
		RunState.shift_deadline(int(c.deadline_shift))
	for k in c.get("learn", []):
		RunState.learn(k)
	if c.has("set_flag"):
		RunState.flags[c.set_flag] = true
	if c.get("lose_notebook", false):
		RunState.lose_notebook()
	if c.get("recover_notebook", false):
		RunState.recover_notebook()
	if c.get("declare_now", false):
		RunState.declare_missing_now()
	if c.get("night_only", false) and not RunState.is_night():
		show_node(str(c.get("day_to", RunState.node)))
		return
	if c.get("scene", "") == "bar":
		RunState.node = "hub_a"   # where the bar's door leads back to
		get_tree().change_scene_to_file("res://scenes/locations/bar.tscn")
		return
	var to: String = c.get("to", RunState.node)
	if c.get("scene", "") == "manhunt":
		_to_street(to)
		return
	if c.has("roll") and randf() >= float(c.roll):
		to = c.fail_to
	if c.get("risk", false):
		var r := RunState.roll_risk()
		if r == "@street":
			_to_street(to)
			return
		if r != "":
			to = r
	show_node(to)


## During the manhunt a risky trip can turn into the 3D streets (the manhunt toy). Getting through
## leads on to where you were going; being caught gives the last chance.
func _to_street(to: String) -> void:
	RunState.street_to = to
	RunState.node = to
	get_tree().change_scene_to_file("res://scenes/locations/manhunt_street.tscn")


func _refresh_header() -> void:
	_header.text = "RUN %d    %s  %s" % [RunState.run, RunState.clock_text(), "night" if RunState.is_night() else "day"]
	_debug.text = "DEBUG (not in the game, F3 hides): node %s · deadline %s%s · planes left %d · gray clothes %s · notebook %s · knowledge %d · photos %d · learned words %s" % [
		RunState.node,
		"%02d:%02d" % [((RunState.START_CLOCK + RunState.deadline) / 60) % 24, (RunState.START_CLOCK + RunState.deadline) % 60],
		"  MANHUNT ON" if RunState.manhunt() else "",
		RunState.flights_left(),
		"yes" if RunState.flags.has("gray_clothes") else "no",
		"sold" if RunState.notebook_sold else ("lost" if RunState.notebook_lost() else "kept"),
		RunState.knowledge.size(),
		RunState.photos.size(),
		", ".join(RunState.known_words().keys())]


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	var k: int = e.physical_keycode
	if k == KEY_TAB or k == KEY_J:
		_journal.toggle()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif k == KEY_F3:
		_debug.visible = not _debug.visible
	elif k == KEY_ESCAPE:
		if _journal.visible:
			_journal.toggle()
		else:
			get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
	elif k >= KEY_1 and k <= KEY_9:
		var i := k - KEY_1
		if i < _visible_choices.size() and not _journal.visible:
			_visible_choices[i].call()
