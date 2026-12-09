## RUN: the journal is Stav's pick, the string board (game/toys/journal/string_board).
## The toy's board script is reused (extended, not edited): it gets the run's knowledge instead of the
## toy's sample facts, the run's SLR photos as polaroids, and the run's notebook state.
## Kept from the toy (Stav's answers): key facts pin themselves, cards drag, right-drag draws red
## strings that the game checks (a correct one unlocks a fact, a wrong one just stays), sticky notes,
## polaroids with a line to write, letters, red lead boxes. Tab opens it anywhere and the game is
## paused while it is open. A lost notebook locks the board until it is recovered (or sold).
class_name JournalBoard
extends CanvasLayer

const BaseData := preload("res://toys/journal/_shared/journal_data.gd")
const BoardScript := preload("res://toys/journal/string_board/string_board.gd")


## The toy's data class, filled from RunState instead of the toy's sample entries.
class RunData extends BaseData:
	func _init() -> void:
		super(RunState.BOARD_SAVE)
		sync()

	func sync() -> void:
		sections = ["Rules", "Words", "People", "Places", "Routes", "Photos", "Endings"]  # placeholder columns
		connections = RunState.data().get("connections", [])
		entries = []
		for id in RunState.data().knowledge:
			if id.begins_with("_"):
				continue
			var k := RunState.knowledge_entry(id)
			entries.append({"id": id, "section": k.get("section", "Rules"), "text": k.get("text", id),
				"mark": k.get("mark", ""), "key": true, "leads": k.get("leads", []),
				"unlocked": k.get("unlocked", false)})
		for p in RunState.photos:
			entries.append({"id": p.id, "section": "Photos", "text": p.text, "photo": true, "file": p.file, "key": true})
		known = RunState.knowledge.filter(func(id): return not entry(id).is_empty())
		run = RunState.run
		# Placeholder: every fact counts as key, so the game pins it.
		pinned = pinned.filter(func(id): return id in known)
		for id in known:
			if not id in pinned:
				pinned.append(id)
		save()

	## A correct string unlocks a fact: the run learns it too.
	func _learn(id: String) -> void:
		super(id)
		RunState.learn(id)


## The toy's board with the toy's stand-in controls hidden and the run's photos on the polaroids.
class RunBoard extends BoardScript:
	func _ready() -> void:
		super._ready()
		data = RunData.new()
		# root is [bg, HBox[left margin, right]]; the left column is the toy's stand-in buttons
		for c in get_children():
			if c is HBoxContainer:
				c.get_child(0).visible = false
		# the lock panel's "recover (stand-in)" button: in the run, recovering happens in a text scene
		for b in lock_panel.find_children("*", "Button", true, false):
			b.visible = false
		set_process_unhandled_key_input(false)

	func _process(_dt: float) -> void:
		if string_from != "":
			board.queue_redraw()

	func _polaroid(e: Dictionary) -> Control:
		var p := super._polaroid(e)
		var tex := RunState.photo_texture(str(e.get("file", "")))
		if tex:
			for t in p.find_children("*", "TextureRect", true, false):
				(t as TextureRect).texture = tex
				(t as TextureRect).custom_minimum_size = Vector2(CARD_W - 24, (CARD_W - 24) * 0.66)
		var cap := P.label(str(e.text), 12)
		cap.custom_minimum_size.x = CARD_W - 24
		p.get_child(0).add_child(cap)
		return p

	func show_lock_state() -> void:
		notebook_lost = RunState.notebook_lost()
		sold = RunState.notebook_sold
		board_open = true
		if notebook_lost:
			if sold:
				lock_label.text = "SOLD TO THE REGIME.\nThe manhunt has started.\n\n[placeholder text]"
				lock_label.add_theme_color_override("font_color", U.RED)
			else:
				lock_label.text = "The notebook is lost.\nThe board is locked until you get it back.\nSold to the regime in %d min (placeholder).\n\n[placeholder text]" % RunState.sold_in()
				lock_label.add_theme_color_override("font_color", U.INK)
		_refresh_views()


var board: RunBoard
var data: RunData
## 3D scenes want the mouse captured again when the board closes; text scenes do not.
var capture_mouse_on_close := false


static func attach(parent: Node) -> JournalBoard:
	var j := JournalBoard.new()
	j.layer = 80
	j.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(j)
	return j


func _ready() -> void:
	board = RunBoard.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	visible = false


## Opens or closes the board. The game is paused while it is open (Stav).
func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	if visible:
		data = RunData.new()
		board.data = data
		board.show_lock_state()
		for id in RunState.learned_this_run:
			if id in data.known:
				board.fresh = id
		board._rebuild()


## The tree is paused while the board is open, so the scene under it cannot hear Tab: close it here.
func _unhandled_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.physical_keycode in [KEY_TAB, KEY_J, KEY_ESCAPE]:
		toggle()
		if capture_mouse_on_close:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false
