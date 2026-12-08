## The journal's knowledge, persisted to user:// so it survives fake deaths and quitting.
## Toy code only: the real system gets rebuilt in game/scripts/systems/.
extends RefCounted

const WORLD_PATH := "res://toys/_archive/journal/_shared/world.json"

var world: Dictionary
var save_path: String
## entry_id -> { "status": String, "run": int, "order": int }
var known: Dictionary = {}
var run := 1
var deaths := 0
var _order := 0


func _init(p_save_path: String) -> void:
	save_path = p_save_path
	world = load_json(WORLD_PATH)
	load_save()


static func load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Journal toy: can't open %s" % path)
		return {}
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		return d
	push_error("Journal toy: bad JSON in %s" % path)
	return {}


func rank(status: String) -> int:
	return world.status_order.find(status)


func entry(id: String) -> Dictionary:
	return world.entries.get(id, {})


func is_known(id: String) -> bool:
	return known.has(id)


func status_of(id: String) -> String:
	return known[id].status if known.has(id) else ""


## Returns "new", "upgraded" or "" (nothing changed).
func grant(id: String, status: String) -> String:
	if not world.entries.has(id):
		push_warning("Journal toy: unknown entry %s" % id)
		return ""
	var result := ""
	if known.has(id):
		if rank(status) <= rank(known[id].status):
			return ""
		known[id].status = status
		known[id].run = run
		result = "upgraded"
	else:
		_order += 1
		known[id] = {"status": status, "run": run, "order": _order}
		result = "new"
	save()
	return result


## Applies a discovery's grants. Returns [{ "id", "kind", "scrap" }] for what changed.
func apply_discovery(d: Dictionary) -> Array:
	var changes := []
	for g in d.get("grants", []):
		var kind := grant(g.entry, g.status)
		if kind != "":
			changes.append({"id": g.entry, "kind": kind, "scrap": g.get("scrap", "")})
	return changes


## Best text at or below the known status.
func entry_text(id: String, status := "") -> String:
	var e := entry(id)
	if status == "":
		status = status_of(id)
	var texts: Dictionary = e.get("text", {})
	var r := rank(status)
	var best := ""
	for s in world.status_order:
		if rank(s) <= r and texts.has(s):
			best = texts[s]
	return best


func status_label(id: String, status := "") -> String:
	if status == "":
		status = status_of(id)
	var section: String = entry(id).get("section", "")
	var overrides: Dictionary = world.get("section_status_labels", {}).get(section, {})
	return overrides.get(status, world.status_labels.get(status, status.to_upper()))


func title_of(id: String) -> String:
	var e := entry(id)
	if e.get("section", "") == "Lessons":
		return "Run %d" % int(known.get(id, {}).get("run", run))
	return e.get("title", id)


## Linked entries not yet in the journal: the "there's more to find" threads.
func unexplored_links(id: String) -> Array:
	var out := []
	for l in entry(id).get("links", []):
		if not known.has(l):
			out.append(l)
	return out


func known_in_section(section: String) -> Array:
	var ids := []
	for id in known:
		if entry(id).get("section", "") == section:
			ids.append(id)
	ids.sort_custom(func(a, b): return known[a].order < known[b].order)
	return ids


func next_run() -> void:
	run += 1
	deaths += 1
	save()


func burn() -> void:
	known.clear()
	run = 1
	deaths = 0
	_order = 0
	save()


func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"known": known, "run": run, "deaths": deaths, "order": _order}, "  "))


func load_save() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var d := load_json(save_path)
	known = d.get("known", {})
	run = int(d.get("run", 1))
	deaths = int(d.get("deaths", 0))
	_order = int(d.get("order", 0))
	for id in known:
		known[id].run = int(known[id].run)
		known[id].order = int(known[id].order)
