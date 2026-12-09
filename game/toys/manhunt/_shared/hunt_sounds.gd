## Procedural sounds for the manhunt by ear (no audio assets yet, every sound is a placeholder):
## soldiers' boots, radio crackle, dog barks and panting, the whistle.
## Stav (2026-12-09): you can't see where the hunters are, you HEAR them: boots, radios, dogs.
extends RefCounted

const RATE := 22050

static func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clamp(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

## A soldier's boot on stone: heavy heel thump and a gritty crunch.
static func boot(seed_i: int) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = seed_i
	var n := int(RATE * 0.16)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	var pitch := r.randf_range(0.85, 1.15)
	for i in n:
		var t := float(i) / RATE
		lp += 0.25 * (r.randf_range(-1, 1) - lp)
		var thump := sin(TAU * 70.0 * pitch * t) * exp(-t * 26.0)
		var heel := r.randf_range(-1, 1) * exp(-t * 90.0) * 0.5
		var grit := lp * 2.2 * exp(-t * 18.0)
		s[i] = (thump * 0.8 + heel + grit) * 0.7
	return _wav(s)

## A burst of radio: squelch click, a garbled voice in band-limited noise, squelch tail.
static func radio(seed_i: int) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = seed_i
	var dur := r.randf_range(0.8, 1.6)
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var syll := 0.0
	var syll_rate := r.randf_range(5.0, 8.0)
	var f0 := r.randf_range(110.0, 150.0)
	for i in n:
		var t := float(i) / RATE
		var noise := r.randf_range(-1, 1)
		lp1 += 0.5 * (noise - lp1)
		lp2 += 0.08 * (lp1 - lp2)
		var band := lp1 - lp2
		syll = 0.5 + 0.5 * sin(TAU * syll_rate * t + sin(TAU * 1.7 * t) * 2.0)
		var voice := signf(sin(TAU * f0 * t * (1.0 + 0.1 * sin(TAU * 3.0 * t)))) * 0.25 * syll * syll
		var body := (band * 1.6 + voice) * (0.6 + 0.4 * syll)
		var edge: float = clamp(t / 0.02, 0.0, 1.0) * clamp((dur - t) / 0.05, 0.0, 1.0)
		var click := 0.0
		if t < 0.012 or t > dur - 0.012:
			click = r.randf_range(-1, 1) * 0.8
		s[i] = (body * edge + click) * 0.55
	return _wav(s)

## A dog's bark: a sharp, falling, rough tone.
static func bark(seed_i: int) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = seed_i
	var dur := r.randf_range(0.16, 0.26)
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var f := r.randf_range(420.0, 560.0)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / dur
		ph += TAU * f * (1.0 - 0.45 * k) / RATE
		lp += 0.6 * (r.randf_range(-1, 1) - lp)
		var tone := sin(ph) + 0.6 * sin(ph * 2.0) + 0.35 * sin(ph * 3.0)
		var env := minf(t / 0.008, 1.0) * pow(1.0 - k, 1.6)
		s[i] = (tone * 0.45 + lp * 0.7) * env * 0.8
	return _wav(s)

## Panting on the trail: quick rough breaths.
static func pant(seed_i: int) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = seed_i
	var n := int(RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		lp1 += 0.4 * (r.randf_range(-1, 1) - lp1)
		lp2 += 0.05 * (lp1 - lp2)
		var env: float = pow(max(sin(TAU * 4.5 * t), 0.0), 2.0)
		s[i] = (lp1 - lp2) * env * 0.9
	return _wav(s)

## The whistle: two shrill blasts.
static func whistle() -> AudioStreamWAV:
	var n := int(RATE * 1.3)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in n:
		var t := float(i) / RATE
		var on := 0.0
		if t < 0.35:
			on = min(t / 0.02, 1.0) * min((0.35 - t) / 0.03, 1.0)
		elif t > 0.45:
			on = min((t - 0.45) / 0.02, 1.0) * min((1.3 - t) / 0.1, 1.0)
		var f := 2900.0 + 180.0 * sin(TAU * 32.0 * t)   # the pea in the whistle trills
		ph += TAU * f / RATE
		s[i] = (sin(ph) * 0.8 + r.randf_range(-1, 1) * 0.12) * on * 0.6
	return _wav(s)
