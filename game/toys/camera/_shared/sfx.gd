extends RefCounted
## Placeholder sounds generated in code, so the toys need no audio files.
## Rough on purpose: they exist for feel (timing, weight), not for the final mix.

const RATE := 22050


static func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


static func _buf(seconds: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(RATE * seconds))
	return s


## Mechanical shutter: mirror slap, then curtain, with a little metal ring.
static func shutter() -> AudioStreamWAV:
	var s := _buf(0.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	var hits := [[0.0, 1.0], [0.07, 0.75]]
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for h in hits:
			var d: float = t - float(h[0])
			if d >= 0.0 and d < 0.06:
				var g: float = h[1]
				v += (rng.randf() * 2.0 - 1.0) * exp(-d * 160.0) * g
				v += sin(TAU * 2100.0 * d) * exp(-d * 70.0) * 0.25 * g
		lp += (v - lp) * 0.55
		s[i] = lp * 0.9
	return _wav(s)


## Film advance lever: a quick ratchet.
static func advance() -> AudioStreamWAV:
	var s := _buf(0.32)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in s.size():
		var t := float(i) / RATE
		var k := fmod(t, 0.04)
		var v := (rng.randf() * 2.0 - 1.0) * exp(-k * 400.0) * 0.5
		v += sin(TAU * 3200.0 * k) * exp(-k * 300.0) * 0.2
		s[i] = v * (1.0 - t / 0.32)
	return _wav(s)


static func dry_click() -> AudioStreamWAV:
	var s := _buf(0.06)
	for i in s.size():
		var t := float(i) / RATE
		s[i] = sin(TAU * 1500.0 * t) * exp(-t * 120.0) * 0.6
	return _wav(s)


static func tick() -> AudioStreamWAV:
	var s := _buf(0.03)
	for i in s.size():
		var t := float(i) / RATE
		s[i] = sin(TAU * 4000.0 * t) * exp(-t * 300.0) * 0.3
	return _wav(s)


## Footstep on wet concrete: a dull low thud with grit.
static func step() -> AudioStreamWAV:
	var s := _buf(0.16)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lp := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var n := rng.randf() * 2.0 - 1.0
		lp += (n - lp) * 0.08
		var v := lp * 3.0 * exp(-t * 30.0) + sin(TAU * 70.0 * t) * exp(-t * 40.0) * 0.5
		v += n * exp(-t * 90.0) * 0.08
		s[i] = v * 0.8
	return _wav(s)


static func heartbeat() -> AudioStreamWAV:
	var s := _buf(0.45)
	for i in s.size():
		var t := float(i) / RATE
		var v := 0.0
		for start in [0.0, 0.17]:
			var d: float = t - float(start)
			if d >= 0.0:
				v += sin(TAU * 48.0 * d) * exp(-d * 22.0) * (1.0 if start == 0.0 else 0.7)
		s[i] = v * 0.9
	return _wav(s)


## Flash capacitor whine, rising.
static func charge() -> AudioStreamWAV:
	var s := _buf(1.2)
	var ph := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var f := 900.0 + 3200.0 * (t / 1.2)
		ph += TAU * f / RATE
		s[i] = sin(ph) * 0.08 * (1.0 - exp(-t * 10.0))
	return _wav(s)


static func flash_pop() -> AudioStreamWAV:
	var s := _buf(0.12)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in s.size():
		var t := float(i) / RATE
		s[i] = (rng.randf() * 2.0 - 1.0) * exp(-t * 60.0) * 0.7
	return _wav(s)


## A soldier barking. A falling square-ish blip, placeholder for a voice.
static func alert() -> AudioStreamWAV:
	var s := _buf(0.5)
	var ph := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var f := 320.0 - 140.0 * t
		ph += TAU * f / RATE
		var sq := 1.0 if sin(ph) > 0.0 else -1.0
		var env := minf(1.0, t * 40.0) * exp(-t * 4.0)
		s[i] = (sq * 0.25 + sin(ph * 2.0) * 0.15) * env
	return _wav(s)


## Low drone for "you have been noticed".
static func sting() -> AudioStreamWAV:
	var s := _buf(1.4)
	for i in s.size():
		var t := float(i) / RATE
		var env := minf(1.0, t * 3.0) * exp(-t * 1.6)
		s[i] = (sin(TAU * 55.0 * t) + sin(TAU * 58.3 * t) * 0.8 + sin(TAU * 110.0 * t) * 0.3) * env * 0.35
	return _wav(s)


static func all() -> Dictionary:
	return {
		"shutter": shutter(),
		"advance": advance(),
		"dry": dry_click(),
		"tick": tick(),
		"step": step(),
		"heart": heartbeat(),
		"charge": charge(),
		"pop": flash_pop(),
		"alert": alert(),
		"sting": sting(),
	}
