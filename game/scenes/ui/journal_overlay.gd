## RUN SKELETON: the journal as a plain overlay listing what it knows.
## Knowledge is the only thing kept between runs. Layout and look are placeholders:
## the journal toys (game/toys/journal/) are where its real form is being found.
class_name JournalOverlay
extends CanvasLayer

const PAGE := preload("res://toys/journal/_shared/page_ui.gd")

var _panel: PanelContainer
var _list: VBoxContainer


static func attach(parent: Node) -> JournalOverlay:
	var j := JournalOverlay.new()
	j.layer = 80
	parent.add_child(j)
	return j


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", PAGE.box(PAGE.PAPER, PAGE.PAPER_EDGE, 3, 24))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(720, 640)
	_panel.position = Vector2(-360, -320)
	add_child(_panel)
	var scroll := ScrollContainer.new()
	_panel.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	visible = false


func toggle() -> void:
	visible = not visible
	if visible:
		refresh()


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	_list.add_child(PAGE.label("JOURNAL · RUN %d   (placeholder layout)" % RunState.run, 22))
	_list.add_child(PAGE.label("Only what is written here survives death.", 14, PAGE.PENCIL))
	_list.add_child(HSeparator.new())
	if RunState.knowledge.is_empty():
		_list.add_child(PAGE.label("(empty)", 16, PAGE.PENCIL))
	for id in RunState.knowledge:
		var is_new: bool = id in RunState.learned_this_run
		var l := PAGE.label(("NEW  " if is_new else "") + RunState.knowledge_text(id), 17,
			PAGE.LEAD if is_new else PAGE.INK)
		_list.add_child(l)
	_list.add_child(HSeparator.new())
	_list.add_child(PAGE.label("Tab / J to close", 13, PAGE.PENCIL))
