extends "res://toys/style/_shared/mood_rig.gd"
## Babble toy. Stav (2026-12-08): no voice acting; speech is text over the 3D scene and
## people talk in babble sounds (garbled vocal blips). Each variant synthesizes a different babble.
##
## E: someone speaks (text reveals letter by letter with babble). M still switches calm / manhunt.

## "blips" = short pitched beeps per letter, "murmur" = vowel-shaped syllables,
## "loudspeaker" = murmur pushed through a cheap, clipped, band-limited speaker.
@export var voice := "blips"
## Letters revealed per second, and whether every letter makes a sound (else every second one).
@export var chars_per_sec := 30.0
@export var every_letter := false

const RATE := 22050
## Placeholder lines only. They test timing and readability; they are not game text.
const LINES := [
	"[placeholder] This is a test line to hear how the babble sounds.",
	"[placeholder] A longer line, so you can judge if the voice gets tiring after a while, or stays readable.",
	"[placeholder] Short one.",
]

var bank: Array[AudioStreamWAV] = []
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var sub_label: Label
var line := ""
var shown := 0.0
var line_idx := 0
var last_char := 0
var last_line := ""
var rng2 := RandomNumberGenerator.new()


func _ready() -> void:
	super._ready()
	rng2.seed = 11
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		players.append(p)
	for i in 10:
		bank.append(_make_syllable(i))
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	sub_label = U.label("", 26)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub_label.offset_top = -170
	sub_label.offset_bottom = -40
	sub_label.offset_left = 120
	sub_label.offset_right = -120
	sub_label.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	sub_label.add_theme_color_override("font_outline_color", Color.BLACK)
	sub_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(sub_label)
	_update_hud()


func _update_hud() -> void:
	super._update_hud()
	if hud:
		hud.text += " · E someone speaks"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		line = LINES[line_idx % LINES.size()]
		last_line = line
		line_idx += 1
		shown = 0.0
		last_char = 0
		return
	super._unhandled_input(event)


func _process(delta: float) -> void:
	super._process(delta)
	if line == "":
		return
	shown = minf(shown + delta * chars_per_sec, line.length() + 1.5 * chars_per_sec)
	var n := mini(int(shown), line.length())
	while last_char < n:
		var ch := line[last_char]
		last_char += 1
		if ch.strip_edges() == "" or ch in ".,[]?!":
			continue
		if voice == "blips" or every_letter or last_char % 2 == 0:
			_say(ch)
	sub_label.text = line.substr(0, n)
	if shown >= line.length() + 1.5 * chars_per_sec:
		line = ""
		sub_label.text = ""
		_line_finished()


func _line_finished() -> void:
	pass


func _say(ch: String) -> void:
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = bank[ch.unicode_at(0) % bank.size()]
	p.pitch_scale = 1.0 + rng2.randf_range(-0.06, 0.06)
	p.play()


func _make_syllable(i: int) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	match voice:
		"blips":
			s = _blip(170.0 + i * 17.0, 0.055)
		"murmur":
			s = _formant(i, false)
		_:
			s = _formant(i, true)
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for k in s.size():
		data.encode_s16(k * 2, int(clampf(s[k], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _blip(freq: float, dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(dur * RATE)
	for k in n:
		var tt := float(k) / RATE
		var env := minf(1.0, tt / 0.004) * (1.0 - float(k) / n)
		var sq := 1.0 if fmod(tt * freq, 1.0) < 0.5 else -1.0
		out.append(sq * env * 0.35)
	return out


## Glottal sawtooth through two band-pass resonators (vowel formants), with an
## occasional noisy consonant at the start.
func _formant(i: int, speaker: bool) -> PackedFloat32Array:
	var vowels := [[800.0, 1200.0], [500.0, 1900.0], [320.0, 2300.0], [500.0, 900.0], [330.0, 800.0]]
	var v: Array = vowels[i % vowels.size()]
	var f0 := 115.0 + (i * 13) % 50
	var dur := 0.09 + 0.05 * ((i * 7) % 3) / 2.0
	var n := int(dur * RATE)
	var r := RandomNumberGenerator.new()
	r.seed = i * 31 + 5
	var bp1 := _bp_coeffs(v[0], 6.0)
	var bp2 := _bp_coeffs(v[1], 9.0)
	var s1 := [0.0, 0.0, 0.0, 0.0]
	var s2 := [0.0, 0.0, 0.0, 0.0]
	var phase := 0.0
	var out := PackedFloat32Array()
	var consonant := i % 3 != 0
	var crush := 0.0
	for k in n:
		var tt := float(k) / RATE
		var glide := 1.0 + 0.08 * sin(tt * 18.0)
		phase = fmod(phase + f0 * glide / RATE, 1.0)
		var src := phase * 2.0 - 1.0
		if consonant and tt < 0.018:
			src = r.randf_range(-1.0, 1.0) * 1.5
		var y1 := _bp(bp1, s1, src)
		var y2 := _bp(bp2, s2, src)
		var y := y1 * 1.0 + y2 * 0.6
		var env := minf(1.0, tt / 0.01) * pow(1.0 - float(k) / n, 0.6)
		y *= env * 1.6
		if speaker:
			y = clampf(y * 4.0, -0.6, 0.6) + r.randf_range(-0.06, 0.06)
			if k % 3 == 0:
				crush = y
			y = crush
		out.append(y * 0.6)
	return out


func _bp_coeffs(freq: float, q: float) -> Array:
	var w0 := TAU * freq / RATE
	var alpha := sin(w0) / (2.0 * q)
	var a0 := 1.0 + alpha
	return [alpha / a0, 0.0, -alpha / a0, -2.0 * cos(w0) / a0, (1.0 - alpha) / a0]


func _bp(c: Array, st: Array, x: float) -> float:
	var y: float = c[0] * x + c[1] * st[0] + c[2] * st[1] - c[3] * st[2] - c[4] * st[3]
	st[1] = st[0]
	st[0] = x
	st[3] = st[2]
	st[2] = y
	return y


## Test hook: --talkshot=<png> speaks the first line, saves a frame mid-sentence and quits.
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--talkshot="):
			_talkshot.call_deferred(a.substr(11))


func _talkshot(path: String) -> void:
	await get_tree().process_frame
	hud.visible = false
	cam.position = Vector3(-5.5, 1.65, -9.0)
	cam.look_at(Vector3(-10, 1.3, -15))
	set_process_unhandled_input(false)
	line = LINES[1]
	await get_tree().create_timer(2.2).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(640, 480, Image.INTERPOLATE_BILINEAR)
	img.save_png(path)
	var wav_dir := path.get_base_dir()
	bank[0].save_to_wav(wav_dir.path_join("%s_syllable.wav" % voice))
	get_tree().quit()
