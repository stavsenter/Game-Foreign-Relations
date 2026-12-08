## RUN SKELETON state: one run (clock, deadline, manhunt, flags) plus the journal's
## knowledge, which is the only thing that survives death (Stav: knowledge-only, like Outer Wilds).
## Static so it lives across scene changes without an autoload.
## Every number here is a placeholder for tuning, not design.
class_name RunState
extends RefCounted

const DATA_PATH := "res://data/events/run_skeleton.json"
const SAVE_PATH := "user://skeleton_journal.json"

const START_CLOCK := 16 * 60        # placeholder: run starts 16:00
const DEADLINE := 4 * 60            # placeholder: declared missing after 4 h
const FLIGHTS := 3                  # placeholder: planes at the airport
const FLIGHT_EVERY := 30            # placeholder: one plane leaves every 30 min of manhunt
const RISK_CALM := 0.15             # placeholder chance of being stopped while travelling
const RISK_MANHUNT := 0.5

# --- this run ---
static var minutes := 0             # minutes since the crash
static var deadline := DEADLINE
static var missing_at := -1         # minutes when declared missing, -1 = not yet
static var flags := {}
static var node := "crash"
static var learned_this_run: Array = []
static var just_declared := false   # one-shot: show the broadcast notice

# --- persistent ---
static var knowledge: Array = []
static var run := 1

static var _data := {}
static var _loaded := false


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.open(DATA_PATH, FileAccess.READ).get_as_text())
	return _data


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(SAVE_PATH):
		var d = JSON.parse_string(FileAccess.open(SAVE_PATH, FileAccess.READ).get_as_text())
		if d is Dictionary:
			knowledge = d.get("knowledge", [])
			run = int(d.get("run", 1))


static func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"knowledge": knowledge, "run": run}, "  "))


static func new_run(count_it: bool) -> void:
	ensure_loaded()
	if count_it:
		run += 1
	minutes = 0
	deadline = DEADLINE
	missing_at = -1
	flags = {}
	node = "crash"
	learned_this_run = []
	just_declared = false
	save()


static func wipe_journal() -> void:
	knowledge = []
	run = 1
	save()
	new_run(false)


# --- knowledge ---
static func knows(id: String) -> bool:
	return id in knowledge


static func learn(id: String) -> bool:
	if id == "" or knows(id):
		return false
	knowledge.append(id)
	learned_this_run.append(id)
	save()
	return true


static func knowledge_text(id: String) -> String:
	return str(data().knowledge.get(id, id))


## Language clarity 0..1 grows with what the journal knows (placeholder curve).
static func clarity() -> float:
	return clampf(knowledge.size() / 8.0, 0.0, 1.0)


# --- time ---
static func manhunt() -> bool:
	return missing_at >= 0


static func advance(m: int) -> void:
	minutes += m
	_check_deadline()


static func shift_deadline(m: int) -> void:
	if not manhunt():
		deadline = maxi(minutes, deadline + m)
		_check_deadline()


static func _check_deadline() -> void:
	if not manhunt() and minutes >= deadline:
		missing_at = deadline
		just_declared = true
		learn("k_missing")


static func flights_left() -> int:
	if not manhunt():
		return FLIGHTS
	return maxi(0, FLIGHTS - int((minutes - missing_at) / FLIGHT_EVERY))


static func clock_text() -> String:
	var t := START_CLOCK + minutes
	return "%02d:%02d" % [(t / 60) % 24, t % 60]


## Travel risk roll. Returns "" (nothing happens) or the node to cut to.
static func roll_risk() -> String:
	var chance := RISK_MANHUNT if manhunt() else RISK_CALM
	if randf() >= chance:
		return ""
	if not flags.has("gray_clothes"):
		return "caught_clothes"
	return "caught" if manhunt() else ""
