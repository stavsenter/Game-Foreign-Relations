## RUN state: one run (clock, deadline, manhunt, flags, notebook) plus the journal's knowledge and
## photos, which are the only things that survive death (Stav: knowledge-only, like Outer Wilds).
## Static so it lives across scene changes without an autoload.
## Every number here is a placeholder for tuning, not design.
class_name RunState
extends RefCounted

const DATA_PATH := "res://data/events/run_skeleton.json"
const SAVE_PATH := "user://skeleton_journal.json"
const PHOTO_DIR := "user://photos"

const START_CLOCK := 16 * 60        # placeholder: run starts 16:00
const DEADLINE := 5 * 60            # placeholder: declared missing after 5 h
const NIGHT_FROM := 19              # placeholder: night 19:00-06:00
const NIGHT_TO := 6
const BOARD_SAVE := "user://skeleton_board.json"
const FLIGHTS := 3                  # placeholder: planes at the airport
const FLIGHT_EVERY := 30            # placeholder: one plane leaves every 30 min of manhunt
const RISK_CALM := 0.15             # placeholder chance of being stopped while travelling
const RISK_MANHUNT := 0.5
const NOTEBOOK_SOLD_AFTER := 90     # placeholder: minutes until a lost notebook is sold to the regime
const STREET_MINUTES := 30          # placeholder: time a 3D manhunt street costs

# --- this run ---
static var minutes := 0             # minutes since the crash
static var deadline := DEADLINE
static var missing_at := -1         # minutes when declared missing, -1 = not yet
static var flags := {}
static var node := "crash"
static var learned_this_run: Array = []
static var just_declared := false   # one-shot: show the broadcast notice
static var notebook_lost_at := -1   # Stav: the notebook can get lost in a text scene
static var notebook_sold := false   # Stav: sold to the regime -> the manhunt starts
static var bar_visits_in_manhunt := 0
static var street_to := ""          # where a 3D manhunt street leads when you get through
static var player_state := "normal" # normal / injured / afraid (movement toy states; what sets them is Stav's call)

# --- persistent ---
static var knowledge: Array = []
static var photos: Array = []       # [{id, file, text}]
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
			photos = d.get("photos", [])
			run = int(d.get("run", 1))


static func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"knowledge": knowledge, "photos": photos, "run": run}, "  "))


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
	notebook_lost_at = -1
	notebook_sold = false
	bar_visits_in_manhunt = 0
	street_to = ""
	player_state = "normal"
	save()


static func wipe_journal() -> void:
	knowledge = []
	photos = []
	run = 1
	save()
	if FileAccess.file_exists(BOARD_SAVE):
		DirAccess.remove_absolute(BOARD_SAVE)
	var dir := DirAccess.open(PHOTO_DIR)
	if dir:
		for f in dir.get_files():
			dir.remove(f)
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


static func knowledge_entry(id: String) -> Dictionary:
	for p in photos:
		if p.id == id:
			return {"section": "Photos", "text": p.text, "photo": true, "file": p.file}
	var e = data().knowledge.get(id, {})
	return e if e is Dictionary else {"text": str(e)}


static func knowledge_text(id: String) -> String:
	return str(knowledge_entry(id).get("text", id))


## Words the journal has learned (Stav: only learned words come through clear in speech).
static func known_words() -> Dictionary:
	var out := {}
	for id in knowledge:
		for w in knowledge_entry(id).get("words", []):
			out[str(w).to_lower()] = true
	return out


## A photo from the SLR goes into the journal (Stav: photos are viewed in the journal, as polaroids).
static func add_photo(img: Image, text: String) -> String:
	DirAccess.make_dir_recursive_absolute(PHOTO_DIR)
	var id := "photo_%d_%d" % [run, Time.get_ticks_msec()]
	var file := PHOTO_DIR.path_join(id + ".png")
	if img:
		img.save_png(file)
	photos.append({"id": id, "file": file, "text": text})
	learn(id)
	return id


static func photo_texture(file: String) -> Texture2D:
	if file == "" or not FileAccess.file_exists(file):
		return null
	var img := Image.load_from_file(file)
	return ImageTexture.create_from_image(img) if img else null


## Night, placeholder hours. Stav: the bar can only be entered at night.
static func is_night() -> bool:
	var h := ((START_CLOCK + minutes) / 60) % 24
	return h >= NIGHT_FROM or h < NIGHT_TO


# --- the notebook (Stav: lost in a text scene = like confiscation; board locked until recovered,
# or sold to the regime and the manhunt starts) ---
static func notebook_lost() -> bool:
	return notebook_lost_at >= 0 or notebook_sold


static func lose_notebook() -> void:
	if not notebook_lost():
		notebook_lost_at = minutes


static func recover_notebook() -> void:
	if not notebook_sold:
		notebook_lost_at = -1


static func sold_in() -> int:
	return maxi(0, NOTEBOOK_SOLD_AFTER - (minutes - notebook_lost_at))


# --- time ---
static func manhunt() -> bool:
	return missing_at >= 0


## Danger for the murmur (Stav: aggressive only in danger). Placeholder: danger = the manhunt.
static func danger() -> float:
	return 1.0 if manhunt() else 0.0


static func advance(m: int) -> void:
	minutes += m
	_check_notebook()
	_check_deadline()


static func shift_deadline(m: int) -> void:
	if not manhunt():
		deadline = maxi(minutes, deadline + m)
		_check_deadline()


static func declare_missing_now() -> void:
	if not manhunt():
		deadline = minutes
		_check_deadline()


static func _check_notebook() -> void:
	if notebook_lost_at >= 0 and not notebook_sold and minutes - notebook_lost_at >= NOTEBOOK_SOLD_AFTER:
		notebook_sold = true
		declare_missing_now()


static func _check_deadline() -> void:
	if not manhunt() and minutes >= deadline:
		missing_at = mini(deadline, minutes)
		just_declared = true
		learn("k_missing")


static func flights_left() -> int:
	if not manhunt():
		return FLIGHTS
	return maxi(0, FLIGHTS - int((minutes - missing_at) / FLIGHT_EVERY))


static func clock_text() -> String:
	var t := START_CLOCK + minutes
	return "%02d:%02d" % [(t / 60) % 24, t % 60]


## The bar reflects the manhunt (Stav: raided during a manhunt, in two stages).
## 0 normal night, 1 raid (soldiers there), 2 after the raid (wrecked, empty).
static func bar_stage() -> int:
	if not manhunt():
		return 0
	return 1 if bar_visits_in_manhunt <= 1 else 2


## Travel risk roll. Returns "" (nothing happens), a node to cut to, or "@street" for the 3D manhunt.
static func roll_risk() -> String:
	var chance := RISK_MANHUNT if manhunt() else RISK_CALM
	if randf() >= chance:
		return ""
	if not flags.has("gray_clothes"):
		return "caught_clothes"
	return "@street" if manhunt() else ""
