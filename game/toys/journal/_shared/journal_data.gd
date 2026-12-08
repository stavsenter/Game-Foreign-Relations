## Shared data for the journal page toys: the sample entries, which ones the journal
## has written so far, the player's own notes, and the run count. Saved to user:// so
## knowledge survives a fake death (Stav: only knowledge carries over).
extends RefCounted

const ENTRIES := "res://toys/journal/_shared/entries.json"

var sections: Array = []
var entries: Array = []
var known: Array = []         # entry ids, in the order the journal wrote them
var notes := {}               # entry id -> player's note; "free:<n>" -> loose note
var run := 1
var save_path := ""


func _init(p_save_path: String) -> void:
	save_path = p_save_path
	var f := FileAccess.open(ENTRIES, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	sections = d.sections
	entries = d.entries
	_load()


func entry(id: String) -> Dictionary:
	for e in entries:
		if e.id == id:
			return e
	return {}


## The journal writes the next entry it doesn't have yet. Returns its id, or "".
func learn_next() -> String:
	for e in entries:
		if not e.id in known:
			known.append(e.id)
			save()
			return e.id
	return ""


func in_section(s: String) -> Array:
	var out := []
	for id in known:
		if entry(id).section == s:
			out.append(id)
	return out


func open_leads() -> Array:
	var out := []
	for id in known:
		for l in entry(id).get("leads", []):
			out.append([id, l])
	return out


func fake_death() -> void:
	run += 1
	save()


func wipe() -> void:
	known.clear()
	notes.clear()
	run = 1
	save()


func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"known": known, "notes": notes, "run": run}, "  "))


func _load() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var d = JSON.parse_string(FileAccess.open(save_path, FileAccess.READ).get_as_text())
	if d is Dictionary:
		known = d.get("known", [])
		notes = d.get("notes", {})
		run = int(d.get("run", 1))
