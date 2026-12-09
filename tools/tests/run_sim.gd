## Simulated play-through of the run (walks, talks, photographs, raid, journal, manhunt street).
## Run from the project root:
##   Godot_v4.7.2-stable_win64_console.exe --path game --fixed-fps 60 -s ../tools/tests/run_sim.gd -- --shots=<dir>
## (leave out --headless to also save screenshots to <dir>). Prints PASS / FAIL lines.
extends SceneTree

var shots := ""
var fails := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	_run()


func ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))


func hold_key(k: Key, n: int) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await frames(n)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)


func tap(k: Key) -> void:
	await hold_key(k, 1)


func load_scene(path: String) -> Node:
	change_scene_to_file(path)
	await frames(30)
	return current_scene


func _run() -> void:
	await process_frame
	RunState.ensure_loaded()
	RunState.wipe_journal()
	RunState.new_run(false)
	RunState.advance(200)    # 19:20, night
	ok(RunState.is_night(), "night at %s" % RunState.clock_text())

	# ---------------------------------------------------------------- bar, normal night
	var bar = await load_scene("res://scenes/locations/bar.tscn")
	ok(bar != null and bar.player != null, "bar loads with the player")
	ok(bar.people.size() == 13, "13 people placed from the stand-ins (%d)" % bar.people.size())
	var p = bar.player
	await frames(20)
	ok(p.is_on_floor(), "player stands on the alley floor at %s" % p.global_position)
	var start: Vector3 = p.global_position
	await hold_key(KEY_W, 120)
	var moved: float = p.global_position.distance_to(start)
	ok(moved > 2.0, "W for 2 s walks %.2f m (to %s)" % [moved, p.global_position])
	await shot("bar_alley")

	# walk down the stairs by teleporting to the stairs and walking into the main room
	p.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), bar.B(1.0, 9.6, 0.25)))
	await frames(20)
	var y0: float = p.global_position.y
	await hold_key(KEY_W, 150)
	ok(p.global_position.y < y0 - 0.3 or p.global_position.distance_to(bar.B(1.0, 9.6, 0.25)) > 2.0,
		"walking from the stairs top moves on (y %.2f -> %.2f, at %s)" % [y0, p.global_position.y, p.global_position])

	# talk to PATRON 1 (stand-in main_2)
	var npc: Npc = bar.people["standin_main_2"]
	var look_from: Vector3 = npc.global_position + (-npc.global_transform.basis.z) * 1.3
	p.teleport(Transform3D(Basis(Vector3.UP, npc.rotation.y + PI), Vector3(look_from.x, bar.FLOOR + 0.05, look_from.z)))
	await frames(20)
	ok(p.is_on_floor(), "player on the main room floor at %s" % p.global_position)
	await shot("bar_patron1")
	ok(p.looked_at == npc, "looking at PATRON 1 shows a prompt: '%s'" % p.prompt.text)
	await tap(KEY_E)
	await frames(5)
	ok(p.talking, "E starts talking (Fallout style)")
	await shot("bar_talk")
	await frames(240)
	ok(p.talk_choices.visible, "choices appear after the line is typed out")
	await tap(KEY_1)
	ok(not p.talking and RunState.knows("k_airport_route"), "choice 1 ends the talk and teaches the airport knowledge")
	ok(RunState.known_words().has("airport"), "the word 'airport' is now learned")

	# take a photo with the SLR
	p.raise_t = 1.0
	p.focus_distance = 1.3
	await p._shoot()
	await frames(5)
	ok(RunState.photos.size() == 1, "a photo goes into the journal (%s)" % (RunState.photos[0].text if RunState.photos.size() else "none"))
	ok(not p.wound, "the film needs winding after a shot")
	await tap(KEY_SPACE)
	await frames(200)
	ok(p.wound, "Space winds the film on (progress %.2f)" % p.wind_progress)
	ok(p.qte_base >= 0.15 and p.qte_base + p.qte_w() <= 0.55 + 0.001, "green zone inside 15-55%% (%.2f-%.2f)" % [p.qte_base, p.qte_base + p.qte_w()])
	p.raise_t = 0.0

	# crouch
	var ce: InputEventKey = InputEventKey.new()
	ce.physical_keycode = KEY_CTRL
	ce.pressed = true
	Input.parse_input_event(ce)
	await frames(30)
	ok(p.crouching, "holding Ctrl crouches")
	ce = ce.duplicate(); ce.pressed = false
	Input.parse_input_event(ce)
	await frames(30)
	ok(not p.crouching, "letting go stands up")

	# journal opens and pauses
	await tap(KEY_TAB)
	await process_frame
	ok(bar.journal.visible and paused, "Tab opens the journal board and pauses the game")
	print("  known=%s pinned=%s rs=%s cards=%s" % [bar.journal.data.known, bar.journal.data.pinned, RunState.knowledge, bar.journal.board.cards.keys()])
	ok(bar.journal.board.cards.size() == 2, "journal pins the learned fact and the photo (%d cards)" % bar.journal.board.cards.size())
	await shot("bar_journal")
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = KEY_TAB
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	e = e.duplicate(); e.pressed = false
	Input.parse_input_event(e)
	await frames(3)
	ok(not bar.journal.visible and not paused, "Tab closes it again")

	# a view of the counter + portrait, and a seated patron
	p.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(80.0)), bar.B(6.5, 3.4, bar.FLOOR + 0.05) + Vector3(0, 0, -1.2)))
	await frames(10)
	await shot("bar_counter")
	p.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(-145.0)), bar.B(5.25, 6.0, bar.FLOOR + 0.05)))
	await frames(10)
	await shot("bar_main_room")

	# violent patron (test choice)
	var v: Npc = bar.people["standin_main_1"]
	var vf: Vector3 = v.global_position + Vector3(0.9, 0, 0.6)
	p.teleport(Transform3D(Basis.IDENTITY, Vector3(vf.x, bar.FLOOR + 0.05, vf.z)))
	await frames(5)
	bar._talk(v)
	await frames(260)
	print("  talking=%s choices=%s opts=%s" % [p.talking, p.talk_choices.visible, p.talk_options])
	await tap(KEY_2)
	print("  after pick: mode=%s talking=%s" % [v.mode, p.talking])
	await frames(60)
	print("  60f: mode=%s dist=%.2f lost=%.2f" % [v.mode, v.global_position.distance_to(p.global_position), v._lost_t])
	await frames(180)
	ok(p.holder == v or v.mode == "holding", "the violent patron chases and holds you up (mode %s)" % v.mode)
	await shot("bar_held")
	if p.talking:
		await frames(200)
		await tap(KEY_1)
	await frames(200)

	# ---------------------------------------------------------------- bar during the manhunt: raid
	RunState.node = "hub_a"
	RunState.declare_missing_now()
	ok(RunState.manhunt(), "declared missing: manhunt on")
	bar = await load_scene("res://scenes/locations/bar.tscn")
	p = bar.player
	ok(bar.stage == 1, "first bar visit in the manhunt is the RAID")
	ok(bar.soldiers.size() == 4, "4 soldiers in the raid")
	p.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(160.0)), bar.B(2.3, 5.2, bar.FLOOR + 0.05)))
	await frames(10)
	await shot("raid_portrait")
	# move the portrait
	var area: Area3D
	for c in bar.state_root.get_children():
		if c is Area3D:
			area = c
	ok(area != null, "the crooked portrait can be used")
	bar._use(area)
	ok(bar.portrait_moved, "E moves the portrait: hole and padlock")
	bar._use(area)
	ok(bar.lock_open, "the padlock opens its 4-digit wheels")
	await tap(KEY_ENTER)
	ok(bar.lock_msg.contains("clues"), "it doesn't open without clues")
	await tap(KEY_ESCAPE)
	await shot("raid_safe")
	# stand right in front of the guard: spotted -> last chance page
	var g: Npc = bar.soldiers[0].npc
	var gp: Vector3 = g.global_position + (-g.global_transform.basis.z) * 0.8
	p.teleport(Transform3D(Basis.IDENTITY, Vector3(gp.x, bar.FLOOR + 0.05, gp.z)))
	await frames(5)
	var ge: Vector3 = g.eye()
	var gh: Vector3 = p.eye_position()
	var gq := PhysicsRayQueryParameters3D.create(ge, gh)
	gq.exclude = [p.get_rid(), g.get_rid()]
	print("  guard kind=%s eye=%s head=%s angle=%.1f hit=%s" % [bar.soldiers[0].kind, ge, gh, rad_to_deg((-g.global_transform.basis.z).angle_to(Vector3(gh.x-ge.x,0,gh.z-ge.z))), p.get_world_3d().direct_space_state.intersect_ray(gq)])
	for k in 10:
		await frames(20)
		print("  t=%.2f susp=%.2f out=%.2f paging=%s spotted=%s ppos=%s paused=%s" % [bar.t, bar.suspicion, bar.outage_t, bar._paging, bar.spotted, p.global_position, paused])
	ok(bar.spotted, "standing in front of a soldier gets you spotted (suspicion %.2f)" % bar.suspicion)
	await shot("raid_spotted")

	# ---------------------------------------------------------------- the manhunt streets
	RunState.street_to = "hub_a"
	var st = await load_scene("res://scenes/locations/manhunt_street.tscn")
	ok(st != null and st.hunters.size() == 3, "manhunt street loads with 3 hunters")
	ok(st.hunters[0].body.has_meta("look"), "hunters use the character candidates")
	var s0: Vector3 = st.player.global_position
	await hold_key(KEY_W, 90)
	ok(st.player.global_position.distance_to(s0) > 1.5, "walking in the street works (%.2f m)" % st.player.global_position.distance_to(s0))
	await shot("street")
	st.player.global_position = st.EXIT + Vector3(0.5, 0, 0)
	await frames(10)
	ok(current_scene != null and current_scene.name == "DecisionScreen", "reaching WAY OUT goes back to the text (%s)" % (current_scene.name if current_scene else "none"))

	# ---------------------------------------------------------------- text: notebook lost / sold
	await frames(10)
	RunState.manhunt()
	RunState.missing_at = -1
	RunState.deadline = 9999
	RunState.lose_notebook()
	RunState.advance(RunState.NOTEBOOK_SOLD_AFTER)
	ok(RunState.notebook_sold and RunState.manhunt(), "a lost notebook not recovered in time is sold: the manhunt starts")
	print("DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
