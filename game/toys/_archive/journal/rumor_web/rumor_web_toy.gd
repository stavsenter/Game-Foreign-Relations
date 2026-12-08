## JOURNAL TOY B · "Rumor web"
## The same knowledge as toy A, laid out as a detective's board (Outer Wilds rumor mode).
## Cards for what you know, strings for links, "?" ghost cards for threads you haven't
## pulled yet. Drag the background to pan, wheel to zoom, drag cards to rearrange.
extends Control

const Style = preload("res://toys/_archive/journal/_shared/style.gd")
const JournalStore = preload("res://toys/_archive/journal/_shared/journal_store.gd")
const WorldPanel = preload("res://toys/_archive/journal/_shared/world_panel.gd")
const DeathOverlay = preload("res://toys/_archive/journal/_shared/death_overlay.gd")

const CARD_W := 250.0
const ANCHORS := {
	"Rules": Vector2(80, 80), "Words": Vector2(700, 60), "People": Vector2(1320, 80),
	"Places": Vector2(80, 620), "Rumors": Vector2(700, 600), "Visions": Vector2(1320, 620),
	"Lessons": Vector2(700, 1120),
}


class Board extends Control:
	var toy
	func _draw() -> void:
		if toy == null:
			return
		var drawn := {}
		for a in toy.cards:
			if not toy.store.is_known(a):
				continue
			for b in toy.store.entry(a).get("links", []):
				var key: String = (a + "|" + b) if a < b else (b + "|" + a)
				if not toy.cards.has(b) or drawn.has(key):
					continue
				drawn[key] = true
				var ca: Control = toy.cards[a]
				var cb: Control = toy.cards[b]
				var p1 := ca.position + ca.size * 0.5
				var p2 := cb.position + cb.size * 0.5
				if toy.store.is_known(b):
					var col := Color("a3362b") if toy.store.status_of(a) != "heard" and toy.store.status_of(b) != "heard" else Color("a3362b", 0.45)
					draw_line(p1, p2, col, 3.0, true)
				else:
					draw_dashed_line(p1, p2, Color(0.85, 0.8, 0.7, 0.35), 2.0, 10.0)
		# section labels
		for s in ANCHORS:
			draw_string(Style.font(true), ANCHORS[s] + Vector2(0, -14), s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.8, 0.7, 0.25))


var store: JournalStore
var world_panel: WorldPanel
var overlay: DeathOverlay
var viewport_box: Control
var board: Board
var detail: RichTextLabel
var toast_box: VBoxContainer
var gone_label: Label
var cards := {}        # entry id -> Control (known card or ghost)
var slot_of := {}      # entry id -> fixed board position
var moved := {}        # entry id -> position the player dragged it to
var selected := ""
var confiscated := false
var _pending_death := false

var _panning := false
var _dragging := ""
var _drag_offset := Vector2.ZERO

# knobs
var show_ghosts := true
var ghost_hints := true
var pan_to_new := true


func _ready() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	store = JournalStore.new("user://journal_toy_rumor_web.json")
	_compute_slots()

	var bg := ColorRect.new()
	bg.color = Style.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	world_panel = WorldPanel.new()
	world_panel.setup(store, "Each button is something that happens in a run. New knowledge pins itself to the board.")
	world_panel.discovery_chosen.connect(_on_discovery)
	world_panel.burn_requested.connect(_on_burn)
	root.add_child(world_panel)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 0)
	root.add_child(right)

	var top := VBoxContainer.new()
	var topm := MarginContainer.new()
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		topm.add_theme_constant_override(m, 10)
	topm.add_child(top)
	right.add_child(topm)
	top.add_child(Style.label("TOY B · RUMOR WEB   (drag background to pan, wheel to zoom, drag cards, click a card to read it)", 13, Style.DIM, true))
	var knobs := HFlowContainer.new()
	knobs.add_theme_constant_override("h_separation", 16)
	top.add_child(knobs)
	_knob(knobs, "Show ? cards for unpulled threads", show_ghosts, func(v): show_ghosts = v; _rebuild())
	_knob(knobs, "? cards show a hint", ghost_hints, func(v): ghost_hints = v; _rebuild())
	_knob(knobs, "Pan to new cards", pan_to_new, func(v): pan_to_new = v)
	var recenter := Button.new()
	recenter.text = "Re-center"
	recenter.add_theme_font_size_override("font_size", 13)
	recenter.pressed.connect(func(): board.scale = Vector2.ONE * 0.6; board.position = Vector2(20, 30))
	knobs.add_child(recenter)

	viewport_box = Control.new()
	viewport_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_box.clip_contents = true
	viewport_box.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_box.gui_input.connect(_on_board_input)
	right.add_child(viewport_box)
	var cork := ColorRect.new()
	cork.color = Color("2b231b")
	cork.set_anchors_preset(Control.PRESET_FULL_RECT)
	cork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_box.add_child(cork)
	board = Board.new()
	board.toy = self
	board.size = Vector2(2000, 1500)
	board.scale = Vector2.ONE * 0.6
	board.position = Vector2(20, 30)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_box.add_child(board)
	gone_label = Style.label("The notebook is gone, and the board with it.\nWhatever you learn now, you'll have to keep in your head until the next run.", 18)
	gone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gone_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	gone_label.visible = false
	viewport_box.add_child(gone_label)

	toast_box = VBoxContainer.new()
	toast_box.position = Vector2(16, 16)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_box.add_child(toast_box)

	var dpanel := PanelContainer.new()
	dpanel.custom_minimum_size.y = 150
	dpanel.add_theme_stylebox_override("panel", Style.box(Style.PAPER, Style.PAPER_DARK, 2, 0, 14))
	right.add_child(dpanel)
	detail = RichTextLabel.new()
	detail.bbcode_enabled = true
	detail.add_theme_color_override("default_color", Style.INK)
	detail.add_theme_font_size_override("normal_font_size", 16)
	detail.add_theme_font_override("bold_font", Style.font(true))
	detail.add_theme_font_override("italics_font", Style.font(false, true))
	dpanel.add_child(detail)

	overlay = DeathOverlay.new()
	add_child(overlay)
	overlay.finished.connect(_on_overlay_done)
	_rebuild()
	_show_detail("")


func _knob(parent: Control, text: String, value: bool, cb: Callable) -> void:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = value
	c.add_theme_font_size_override("font_size", 13)
	c.toggled.connect(cb)
	parent.add_child(c)


## Every entry gets a fixed spot so the board never reshuffles between runs.
func _compute_slots() -> void:
	var count := {}
	for id in store.world.entries:
		var s: String = store.entry(id).section
		var i: int = count.get(s, 0)
		count[s] = i + 1
		var cols := 3 if s == "Lessons" else 2
		slot_of[id] = ANCHORS[s] + Vector2((i % cols) * (CARD_W + 40), (i / cols) * 170)


func _rebuild() -> void:
	for id in cards:
		cards[id].queue_free()
	cards.clear()
	board.visible = not confiscated
	gone_label.visible = confiscated
	for id in store.known:
		_make_card(id, false)
	if show_ghosts:
		for id in store.known.keys():
			for l in store.unexplored_links(id):
				if not cards.has(l):
					_make_card(l, true)
	board.queue_redraw()


func _make_card(id: String, ghost: bool) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = CARD_W
	p.position = moved.get(id, slot_of[id])
	var e := store.entry(id)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	if ghost:
		p.add_theme_stylebox_override("panel", Style.box(Color(0.85, 0.8, 0.7, 0.08), Color(0.85, 0.8, 0.7, 0.4), 2, 2, 10))
		v.add_child(Style.label("?", 26, Color(0.9, 0.85, 0.75, 0.6), true))
		if ghost_hints:
			v.add_child(Style.label(e.get("hint", ""), 14, Color(0.9, 0.85, 0.75, 0.6)))
	else:
		var st := store.status_of(id)
		var paper_col := Style.PAPER if st != "heard" else Color("cdbf8f")
		p.add_theme_stylebox_override("panel", Style.box(paper_col, Style.STATUS_COLORS.get(st, Style.INK), 3, 1, 10))
		v.add_child(Style.label(e.section.to_upper(), 11, Style.PENCIL, true))
		var t := store.title_of(id) if e.section != "Lessons" else store.entry_text(id)
		v.add_child(Style.label(t, 15 if e.section != "Lessons" else 14, Style.INK, e.section != "Lessons"))
		v.add_child(Style.stamp(store.status_label(id), Style.STATUS_COLORS.get(st, Style.INK)))
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.gui_input.connect(_on_card_input.bind(id))
	board.add_child(p)
	cards[id] = p
	p.resized.connect(board.queue_redraw)
	return p


func _on_card_input(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = id
			_drag_offset = cards[id].get_local_mouse_position()
			_show_detail(id)
		else:
			_dragging = ""
	elif event is InputEventMouseMotion and _dragging == id:
		var p: Control = cards[id]
		p.position = board.get_local_mouse_position() - _drag_offset
		moved[id] = p.position
		board.queue_redraw()


func _on_board_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_panning = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var f := 1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1
			var before: Vector2 = (event.position - board.position) / board.scale.x
			var s := clampf(board.scale.x * f, 0.3, 1.6)
			board.scale = Vector2(s, s)
			board.position = event.position - before * s
	elif event is InputEventMouseMotion and _panning:
		board.position += event.relative


func _show_detail(id: String) -> void:
	selected = id
	if id == "" or not store.is_known(id):
		if id != "":
			detail.text = "[b]?[/b]  [i]%s[/i]\n\nYou don't know this yet. Something you know points here." % store.entry(id).get("hint", "")
		else:
			detail.text = "[i]Click a card to read it. Red string: both ends known. Dashed: a thread you haven't pulled.[/i]"
		return
	var e := store.entry(id)
	var links := []
	for l in e.get("links", []):
		links.append(store.title_of(l) if store.is_known(l) else "?")
	detail.text = "[b]%s[/b]   %s   [i](%s)[/i]\n\n%s\n\n[i]Connects to: %s[/i]" % [
		store.title_of(id), store.status_label(id), e.section, store.entry_text(id),
		", ".join(links) if not links.is_empty() else "nothing yet"]


func _toast(text: String) -> void:
	var l := Style.label(text, 14, Style.PAPER)
	l.add_theme_stylebox_override("normal", Style.box(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 0, 2, 6))
	toast_box.add_child(l)
	var t := l.create_tween()
	t.tween_interval(3.0)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)


func _on_discovery(d: Dictionary) -> void:
	if d.get("confiscate", false):
		confiscated = true
		world_panel.set_all_disabled(true)
		overlay.play(d.get("cause", ""), "", store.run, "confiscate")
		return
	var changes := store.apply_discovery(d)
	if d.get("death", false):
		var lesson := "(You already knew this one. You did it anyway.)"
		for c in changes:
			if store.entry(c.id).section == "Lessons":
				lesson = store.entry_text(c.id)
		world_panel.set_all_disabled(true)
		_pending_death = true
		overlay.play(d.cause, lesson, store.run + 1)
		return
	if changes.is_empty():
		_toast("Nothing new. The board already has this.")
		return
	if confiscated:
		_toast("(No notebook. You'll have to remember it.)")
		return
	_rebuild()
	for c in changes:
		_toast("%s: %s" % ["Pinned" if c.kind == "new" else "Updated", store.title_of(c.id)])
		_pop(c.id)
	_show_detail(changes[0].id)
	if pan_to_new:
		var card: Control = cards[changes[0].id]
		var target := viewport_box.size * 0.5 - (card.position + Vector2(CARD_W * 0.5, 60)) * board.scale.x
		create_tween().tween_property(board, "position", target, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _pop(id: String) -> void:
	var card: Control = cards[id]
	card.pivot_offset = Vector2(CARD_W * 0.5, 50)
	card.scale = Vector2(1.35, 1.35)
	card.modulate = Color(1.6, 1.4, 1.2)
	var t := card.create_tween().set_parallel()
	t.tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(card, "modulate", Color.WHITE, 0.9)


func _on_overlay_done(seconds: float) -> void:
	world_panel.set_all_disabled(false)
	if _pending_death:
		_pending_death = false
		store.next_run()
		confiscated = false
		world_panel.new_run()
		_rebuild()
		_toast("Back at the crash in %.1f s (target: under 10)." % seconds)
	else:
		world_panel.refresh()
		_rebuild()


func _on_burn() -> void:
	store.burn()
	moved.clear()
	confiscated = false
	_rebuild()
	_show_detail("")
	_toast("You burned the journal. Every run is the first run again.")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://toys/_archive/journal/journal_toys.tscn")
