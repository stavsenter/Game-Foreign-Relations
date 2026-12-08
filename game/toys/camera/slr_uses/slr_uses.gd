extends "res://toys/camera/slr_focus_wind/slr_focus_wind.gd"
## Camera toy 2 · SLR uses.
## Same SLR handling as toy 1, plus placeholders for the uses and film sources Stav named
## (2026-12-08): proof for endings, clues for the journal, revealing visions; film that is
## found, or bought from smugglers. Each is one plain reading of his words, for him to react to.
## Here the VISION placeholder can't be seen by eye, only on the developed photo.

const PICK_RANGE := 2.2

var pickups: Array = []        # [{node, kind, amount, used}]
var prompt: Label


func _extra_room() -> void:
	var proof := Node3D.new()
	proof.position = Vector3(-10, 0, -12)
	add_child(proof)
	_box(proof, Vector3(1.2, 1.6, 1.2), Vector3(0, 0.8, 0), Color(0.4, 0.45, 0.55))
	_tag(proof, "PROOF (placeholder)", 2.1, Color(0.7, 0.85, 1.0))
	_subject(proof, "PROOF", false, AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, 1.6, 1.2)))
	proof.set_meta("use", "proof")

	var clue := Node3D.new()
	clue.position = Vector3(8, 0, 2)
	add_child(clue)
	_box(clue, Vector3(0.6, 0.3, 0.4), Vector3(0, 0.15, 0), Color(0.5, 0.5, 0.35))
	_tag(clue, "CLUE (placeholder)", 0.8, Color(0.9, 0.9, 0.6))
	_subject(clue, "CLUE", false, AABB(Vector3(-0.3, 0, -0.2), Vector3(0.6, 0.3, 0.4)))
	clue.set_meta("use", "clue")

	var vision := Node3D.new()
	vision.position = Vector3(10, 0, -15)
	add_child(vision)
	var v := _box(vision, Vector3(0.6, 2.6, 0.4), Vector3(0, 1.3, 0), Color(0.05, 0.05, 0.05), false)
	v.layers = 2   # the eye's camera skips layer 2; the photo camera does not
	var vt := Label3D.new()
	vt.text = "VISION (placeholder, film only)"
	vt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vt.font_size = 64
	vt.pixel_size = 0.004
	vt.modulate = Color(0.8, 0.6, 1.0)
	vt.position.y = 3.0
	vt.layers = 2
	vision.add_child(vt)
	_subject(vision, "VISION", false, AABB(Vector3(-0.3, 0, -0.2), Vector3(0.6, 2.6, 0.4)))
	vision.set_meta("use", "vision")

	_pickup(Vector3(-12, 0, 8), "FILM (placeholder, found)\nE: pick up", "found", 3)
	_pickup(Vector3(12, 0, 8), "SMUGGLER (placeholder)\nE: buy film", "bought", 6)


func _pickup(pos: Vector3, text: String, kind: String, amount: int) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var h := 0.4 if kind == "found" else 1.8
	_box(n, Vector3(0.5, h, 0.5), Vector3(0, h * 0.5, 0), Color(0.55, 0.45, 0.3) if kind == "found" else Color(0.35, 0.3, 0.4))
	_tag(n, text, h + 0.6, Color(0.95, 0.85, 0.55))
	pickups.append({"node": n, "kind": kind, "amount": amount, "used": false})


func _ready() -> void:
	super._ready()
	help.text += "\n\nE: pick up / buy film\nPROOF, CLUE, VISION: the uses Stav named"
	prompt = U.label("", 20)
	prompt.set_anchors_preset(Control.PRESET_CENTER)
	prompt.position = Vector2(-200, 60)
	prompt.size = Vector2(400, 40)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.get_parent().add_child(prompt)


func _near_pickup() -> Dictionary:
	for p in pickups:
		if p["used"] and p["kind"] == "found":
			continue
		var n: Node3D = p["node"]
		if n.global_position.distance_to(rig.global_position) < PICK_RANGE:
			return p
	return {}


func _process(dt: float) -> void:
	super._process(dt)
	var p := _near_pickup()
	if p.is_empty() or raise_t > 0.1:
		prompt.text = ""
	else:
		prompt.text = "E: pick up film" if p["kind"] == "found" else "E: buy film"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		var p := _near_pickup()
		if not p.is_empty():
			film_left += int(p["amount"])
			p["used"] = true
			if p["kind"] == "found":
				(p["node"] as Node3D).visible = false
			_sfx("advance", -8.0, 0.8)
			_show_result("Film %s: +%d frames (placeholder amount)." % [p["kind"], p["amount"]])
			return
	super._unhandled_input(event)


## A sharp, mostly framed photo of a use subject becomes a journal line.
func _after_photo(lines: Array) -> String:
	var out := ""
	for r in lines:
		var s: Node3D = null
		for sub in subjects:
			if sub.get_meta("label") == r["label"]:
				s = sub
		if s == null or not s.has_meta("use"):
			continue
		var usable: bool = r["sharp"] and int(r["in_frame"]) >= 60
		match String(s.get_meta("use")):
			"proof":
				out += "Journal: proof for an ending%s\n" % ("" if usable else " (not usable: blurred or cut off)")
			"clue":
				out += "Journal: clue noted%s\n" % ("" if usable else " (not usable: blurred or cut off)")
			"vision":
				out += "Journal: something is on the film that wasn't there\n"
	return out
