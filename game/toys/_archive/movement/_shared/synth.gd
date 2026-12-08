## Tiny procedural sound for toys (no audio assets yet): footstep thumps and breaths.
## One instance plays one queue, so use separate instances for steps and breathing.
extends AudioStreamPlayer

const RATE := 22050.0
var _pb: AudioStreamGeneratorPlayback

func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 1.5
	stream = gen
	play()
	_pb = get_stream_playback()

## A footstep: low thump + gritty noise. intensity 0..1.5, pitch ~0.6..1.4, scrape adds a drag tail.
func step(intensity := 1.0, pitch := 1.0, scrape := 0.0) -> void:
	var dur := 0.12 + scrape * 0.25
	var n := int(RATE * dur)
	var frames := PackedVector2Array()
	frames.resize(n)
	var lp := 0.0
	var a: float = clamp(0.10 * pitch, 0.02, 0.4)
	for i in n:
		var t := float(i) / RATE
		lp += a * (randf_range(-1.0, 1.0) - lp)
		var thump := sin(TAU * 65.0 * pitch * t) * exp(-t * 30.0) * 0.7
		var grit := lp * 2.5 * exp(-t * 40.0)
		var drag := 0.0
		if scrape > 0.0:
			drag = lp * 1.6 * scrape * sin(PI * clamp(t / dur, 0.0, 1.0))
		var s := (thump + grit + drag) * intensity * 0.45
		frames[i] = Vector2(s, s)
	_push(frames)

## One breath (in or out). intensity 0..1, length in seconds.
func breath(intensity := 0.5, length := 0.6, inhale := true) -> void:
	var n := int(RATE * length)
	var frames := PackedVector2Array()
	frames.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var a := 0.35 if inhale else 0.22
	for i in n:
		var t := float(i) / n
		var noise := randf_range(-1.0, 1.0)
		lp1 += a * (noise - lp1)
		lp2 += 0.04 * (lp1 - lp2)
		var band := lp1 - lp2
		var env := pow(sin(PI * t), 1.5)
		var s := band * env * intensity * 0.5
		frames[i] = Vector2(s, s)
	_push(frames)

func _push(frames: PackedVector2Array) -> void:
	if _pb and _pb.can_push_buffer(frames.size()):
		_pb.push_buffer(frames)
