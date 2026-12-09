## Shared data for the journal board: the sample facts, what's pinned, the player's
## strings and notes, and the run count. Saved to user:// so knowledge survives a fake
## death (Stav: only knowledge carries over).
extends RefCounted

const ENTRIES := "res://toys/journal/_shared/entries.json"

var sections: Array = []
var entries: Array = []
var connections: Array = []
var known: Array = []         # fact ids the journal has, in order learned
var pinned: Array = []        # fact ids on the board
var strings: Array = []       # [key_a, key_b] drawn by the player (card keys)
var notes := {}               # fact id -> note; "note:<n>" -> loose note; "pos:<key>" -> "x,y"
var run := 1
var save_path := ""


func _init(p_save_path: String) -> void:
	save_path = p_save_path
	var f := FileAccess.open(ENTRIES, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	sections = d.sections
	entries = d.entries
	connections = d.get("connections", [])
	_load()


func entry(id: String) -> Dictionary:
	for e in entries:
		if e.id == id:
			return e
	return {}


## The journal learns the next fact it doesn't have (unlockable facts only come from strings).
## Key facts pin themselves. Returns the id, or "".
func learn_next() -> String:
	for e in entries:
		if e.get("unlocked", false) or e.id in known:
			continue
		_learn(e.id)
		return e.id
	return ""


func _learn(id: String) -> void:
	known.append(id)
	if entry(id).get("key", false):
		pinned.append(id)
	save()


func unpinned() -> Array:
	return known.filter(func(id): return not id in pinned)


func pin(id: String) -> void:
	if id in known and not id in pinned:
		pinned.append(id)
		save()


## The player drew a string. Returns the id of a fact it unlocked, or "" (wrong or nothing new).
func add_string(a: String, b: String) -> String:
	for s in strings:
		if (s[0] == a and s[1] == b) or (s[0] == b and s[1] == a):
			return ""
	strings.append([a, b])
	save()
	for c in connections:
		if (c.a == a and c.b == b) or (c.a == b and c.b == a):
			if not c.unlocks in known:
				_learn(c.unlocks)
				return c.unlocks
	return ""


func remove_string(i: int) -> void:
	strings.remove_at(i)
	save()


func open_leads() -> Array:
	var out := []
	for id in known:
		for l in entry(id).get("leads", []):
			out.append([id, l])
	return out


func in_section(s: String) -> Array:
	return known.filter(func(id): return entry(id).section == s)


func fake_death() -> void:
	run += 1
	save()


func wipe() -> void:
	known.clear()
	pinned.clear()
	strings.clear()
	notes.clear()
	run = 1
	save()


func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"known": known, "pinned": pinned, "strings": strings, "notes": notes, "run": run}, "  "))


func _load() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var d = JSON.parse_string(FileAccess.open(save_path, FileAccess.READ).get_as_text())
	if d is Dictionary:
		known = d.get("known", [])
		pinned = d.get("pinned", [])
		strings = d.get("strings", [])
		notes = d.get("notes", {})
		run = int(d.get("run", 1))
