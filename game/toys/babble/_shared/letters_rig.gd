extends "res://toys/babble/_shared/babble_rig.gd"
## Stav's babble verdict (2026-12-08): murmuring, different NPCs with different pitches, and like
## Animal Crossing the murmurs read out the letters quickly, "so when you figure out what they say
## you can hear the letters". Speech ungarbles only through words learned in the journal.
## Stav (2026-12-09): the murmur was too aggressive; it should only become aggressive in danger,
## like the Heilwald Loophole doctor's "where are you going" turning distorted and terrifying.
##
## Every letter a-z has its own fixed sound. Unknown words are a soft murmur; learned words are
## clear. Danger (here: the manhunt, M) bends every letter into something distorted.
##
## E: next speaker talks · K learn a word · M calm / manhunt (= danger) · [ ] set danger by hand

## Placeholder speakers; only their pitch matters here.
const SPEAKERS := [
	{"name": "[placeholder] low voice", "pitch": 0.78},
	{"name": "[placeholder] middle voice", "pitch": 1.0},
	{"name": "[placeholder] high voice", "pitch": 1.32},
]

## Letter -> phoneme recipe. kind: v = vowel, p = plosive (burst then short vowel),
## f = fricative (noise band), n = nasal / liquid (voiced, low formants).
## f1/f2 formants (Hz), burst = noise centre (Hz), voiced: plosives/fricatives with voice.
const PHONEMES := {
	"a": {"kind": "v", "f1": 800.0, "f2": 1250.0}, "e": {"kind": "v", "f1": 520.0, "f2": 1900.0},
	"i": {"kind": "v", "f1": 300.0, "f2": 2300.0}, "o": {"kind": "v", "f1": 500.0, "f2": 880.0},
	"u": {"kind": "v", "f1": 330.0, "f2": 780.0}, "y": {"kind": "v", "f1": 290.0, "f2": 2150.0},
	"b": {"kind": "p", "burst": 700.0, "voiced": true}, "p": {"kind": "p", "burst": 800.0, "voiced": false},
	"d": {"kind": "p", "burst": 3200.0, "voiced": true}, "t": {"kind": "p", "burst": 3800.0, "voiced": false},
	"g": {"kind": "p", "burst": 1800.0, "voiced": true}, "k": {"kind": "p", "burst": 2000.0, "voiced": false},
	"c": {"kind": "p", "burst": 2100.0, "voiced": false}, "q": {"kind": "p", "burst": 1600.0, "voiced": false},
	"j": {"kind": "p", "burst": 2600.0, "voiced": true},
	"s": {"kind": "f", "burst": 6000.0, "voiced": false}, "z": {"kind": "f", "burst": 5500.0, "voiced": true},
	"f": {"kind": "f", "burst": 4200.0, "voiced": false}, "v": {"kind": "f", "burst": 3800.0, "voiced": true},
	"h": {"kind": "f", "burst": 1500.0, "voiced": false}, "x": {"kind": "f", "burst": 4800.0, "voiced": false},
	"m": {"kind": "n", "f1": 260.0, "f2": 1000.0}, "n": {"kind": "n", "f1": 260.0, "f2": 1650.0},
	"l": {"kind": "n", "f1": 380.0, "f2": 1050.0}, "r": {"kind": "n", "f1": 450.0, "f2": 1250.0},
	"w": {"kind": "n", "f1": 300.0, "f2": 650.0},
}

const DANGER_STEPS := 4
var letter_bank := {}  # "a@u@d" -> AudioStreamWAV (letter, unknown 0/1, danger step)
var speaker := -1
## Stand-in for the journal's learned words: only these come through clear.
var known := {}
## Danger 0..1. Follows the manhunt mood unless set by hand with [ ].
var danger := 0.0
var danger_manual := -1.0


func _ready() -> void:
	voice = "murmur"
	every_letter = true
	chars_per_sec = 16.0
	super._ready()
	for ds in DANGER_STEPS:
		var d := float(ds) / (DANGER_STEPS - 1)
		for letter in PHONEMES:
			for ug in 2:
				letter_bank["%s@%d@%d" % [letter, ug, ds]] = _to_wav(_letter(letter, float(ug), d))
	_update_hud()


func _update_hud() -> void:
	super._update_hud()
	if hud:
		var who: String = SPEAKERS[speaker].name if speaker >= 0 else "-"
		var src := "manual" if danger_manual >= 0.0 else "follows manhunt"
		hud.text = "%s\nSpeaker: %s · Danger %.2f (%s)\nLearned words (stand-in for the journal): %s\nE next speaker talks · K learn a word · M calm/manhunt · [ ] danger by hand · Esc menu" % [title, who, danger, src, ", ".join(known.keys()) if known.size() > 0 else "none"]


func _process(delta: float) -> void:
	super._process(delta)
	var target := danger_manual if danger_manual >= 0.0 else hunt
	if absf(target - danger) > 0.001:
		danger = move_toward(danger, target, delta * 2.0)
		_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_K:
				_learn_word()
				return
			KEY_E:
				speaker = (speaker + 1) % SPEAKERS.size()
				_update_hud()
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				var cur := danger_manual if danger_manual >= 0.0 else danger
				cur += 1.0 / (DANGER_STEPS - 1) * (1.0 if event.keycode == KEY_BRACKETRIGHT else -1.0)
				danger_manual = clampf(cur, 0.0, 1.0)
				_update_hud()
				return
			KEY_M:
				danger_manual = -1.0
	super._unhandled_input(event)


func _say(ch: String) -> void:
	var c := ch.to_lower()
	if not PHONEMES.has(c):
		return
	var ug := 0 if known.has(_word_at(last_char - 1)) else 1
	var ds := int(round(danger * (DANGER_STEPS - 1)))
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = letter_bank["%s@%d@%d" % [c, ug, ds]]
	var base: float = SPEAKERS[maxi(speaker, 0)].pitch
	p.pitch_scale = base * (1.0 - 0.12 * danger) * (1.0 + rng2.randf_range(-0.04, 0.04) + rng2.randf_range(-0.15, 0.15) * danger)
	p.volume_db = -6.0 - 1.0 * danger
	p.play()


func _to_wav(s: PackedFloat32Array) -> AudioStreamWAV:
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


## One letter's sound. u_g = unknown word (0 known, 1 unknown): a gentle blur, formants nudged
## off (fixed per letter, so each letter stays itself), softer edges. d = danger (0..1): Stav
## (2026-12-09) wants it aggressive only in danger, like the Heilwald Loophole doctor's
## "where are you going": voice drops and drags, wobbles and growls. Kept dark and soft-saturated
## so it menaces without piercing (Stav, 2026-12-09).
func _letter(letter: String, u_g: float, d: float) -> PackedFloat32Array:
	var ph: Dictionary = PHONEMES[letter]
	var r := RandomNumberGenerator.new()
	r.seed = hash(letter) + 7
	var shift1 := 1.0 + u_g * r.randf_range(-0.25, 0.25)
	var shift2 := 1.0 + u_g * r.randf_range(-0.25, 0.25)
	var ring_f := r.randf_range(28.0, 55.0)  # low: a growl, not a metallic whine
	var f0 := 135.0 * (1.0 - 0.38 * d)
	var dur := 0.075 + 0.02 * u_g + 0.09 * d
	var n := int(dur * RATE)
	var kind: String = ph.kind
	var f1: float = ph.get("f1", 550.0)
	var f2: float = ph.get("f2", 1500.0)
	var bpv1 := _bp_coeffs(f1 * shift1, 5.0)
	var bpv2 := _bp_coeffs(f2 * shift2, 8.0 - 3.0 * u_g)
	var bpn := _bp_coeffs(clampf(ph.get("burst", 2000.0) * shift2, 200.0, RATE * 0.45), 2.5)
	var sv1 := [0.0, 0.0, 0.0, 0.0]
	var sv2 := [0.0, 0.0, 0.0, 0.0]
	var sn := [0.0, 0.0, 0.0, 0.0]
	var phase := 0.0
	var lp := 0.0
	var dark := 0.0
	var out := PackedFloat32Array()
	var voiced: bool = ph.get("voiced", true)
	for k in n:
		var tt := float(k) / RATE
		var u := float(k) / n
		var vib := 1.0 + 0.012 * sin(tt * 30.0) + d * 0.22 * sin(tt * 41.0) - d * 0.25 * u
		phase = fmod(phase + f0 * vib / RATE, 1.0)
		var buzz := phase * 2.0 - 1.0
		var noise := r.randf_range(-1.0, 1.0)
		var y := 0.0
		match kind:
			"v":
				y = _bp(bpv1, sv1, buzz) + 0.6 * _bp(bpv2, sv2, buzz)
			"n":
				y = 0.7 * (_bp(bpv1, sv1, buzz) + 0.35 * _bp(bpv2, sv2, buzz))
			"p":
				if u < 0.22:
					y = _bp(bpn, sn, noise) * 2.2 * (1.0 - u / 0.22)
					if voiced:
						y += 0.3 * _bp(bpv1, sv1, buzz)
				else:
					y = _bp(bpv1, sv1, buzz) + 0.5 * _bp(bpv2, sv2, buzz)
			"f":
				y = _bp(bpn, sn, noise) * 1.6
				if voiced:
					y += 0.45 * _bp(bpv1, sv1, buzz)
		# Unknown word: soften (one-pole low-pass) so it murmurs instead of speaking.
		lp += (y - lp) * (1.0 - 0.55 * u_g)
		y = lp
		# Danger (Stav 2026-12-09: menacing, not ear-piercing): low growl modulation, soft
		# saturation instead of hard clipping, and a dark low-pass that removes the harsh highs.
		y += noise * 0.025 * d
		y = lerpf(y, y * (0.6 + 0.4 * sin(TAU * ring_f * tt)), 0.6 * d)
		var sat := y * 2.0
		sat = sat / (1.0 + absf(sat)) * 0.6
		y = lerpf(y, sat, 0.7 * d)
		dark += (y - dark) * (1.0 - 0.8 * d)
		y = dark * (1.0 + 0.6 * d)
		var env := minf(1.0, tt / 0.006) * pow(1.0 - u, 0.5 + 0.8 * (1.0 - d))
		out.append(y * env * 0.8)
	return out


## Test hook: --dumpline=<dir> writes the first placeholder line as WAV: calm with no words
## learned, calm with "this", "test", "line" learned, and the same line in full danger.
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dumpline="):
			_dumpline.call_deferred(a.substr(11))


func _dumpline(dir: String) -> void:
	await get_tree().process_frame
	line = LINES[0]
	var spacing := int(RATE / chars_per_sec)
	var cases := [["calm_none_known", [], 0], ["calm_some_known", ["this", "test", "line"], 0], ["danger_none_known", [], DANGER_STEPS - 1]]
	for cs in cases:
		known.clear()
		for w in cs[1]:
			known[w] = true
		var ds: int = cs[2]
		var sp := int(spacing * (1.0 + 0.5 * float(ds) / (DANGER_STEPS - 1)))
		var mix := PackedFloat32Array()
		mix.resize(sp * (line.length() + 8))
		for i in line.length():
			var c := line[i].to_lower()
			if not PHONEMES.has(c):
				continue
			var ug := 0 if known.has(_word_at(i)) else 1
			var w: AudioStreamWAV = letter_bank["%s@%d@%d" % [c, ug, ds]]
			for k in w.data.size() / 2:
				var idx := i * sp + k
				if idx < mix.size():
					mix[idx] += w.data.decode_s16(k * 2) / 32000.0
		_to_wav(mix).save_to_wav(dir.path_join("letters_line_%s.wav" % cs[0]))
	line = ""
	get_tree().quit()


func _word_at(i: int) -> String:
	if i < 0 or i >= line.length():
		return ""
	var a := i
	var b := i
	while a > 0 and _is_letter(line[a - 1]):
		a -= 1
	while b < line.length() - 1 and _is_letter(line[b + 1]):
		b += 1
	return line.substr(a, b - a + 1).to_lower()


func _is_letter(c: String) -> bool:
	return PHONEMES.has(c.to_lower())


## Toy only: learns the next not-yet-known word of the last line spoken.
func _learn_word() -> void:
	var src := line if line != "" else last_line
	for w in src.to_lower().split(" ", false):
		var clean := ""
		for c in w:
			if _is_letter(c):
				clean += c
		if clean != "" and clean != "placeholder" and not known.has(clean):
			known[clean] = true
			break
	_update_hud()
