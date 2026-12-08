extends RefCounted
## Stav (2026-12-08): "during a manhunt or lockdown the world should be grey and red and scary;
## other times it should be mildly sun-bleached, with a bit of color permeating through the
## bleakness. The contrast should be jarring."
## CALM and HUNT are the two ends; the toys blend between them (hunt = 0..1).
## Exact colors are placeholders until Stav picks from the color brainstorm.

const CALM := {
	"ambient": Color(0.62, 0.6, 0.55),
	"sun_color": Color(0.6, 0.56, 0.48),
	"sun_dir": Vector3(0.4, -1.0, 0.6),
	"fog_color": Color(0.85, 0.83, 0.77),
	"fog_start": 25.0,
	"fog_end": 130.0,
	"saturation": 0.75,
	"red_keep": 0.0,
	"contrast": 0.85,
	"brightness": 0.07,
	"tint": Color(1.04, 1.0, 0.9),
	"vignette": 0.0,
	"siren": 0.0,
}

const HUNT := {
	"ambient": Color(0.3, 0.3, 0.32),
	"sun_color": Color(0.1, 0.1, 0.11),
	"sun_dir": Vector3(0.1, -1.0, 0.2),
	"fog_color": Color(0.24, 0.24, 0.25),
	"fog_start": 4.0,
	"fog_end": 60.0,
	"saturation": 0.0,
	"red_keep": 1.0,
	"contrast": 1.25,
	"brightness": -0.04,
	"tint": Color(1, 1, 1),
	"vignette": 0.45,
	"siren": 1.0,
}


static func blend(h: float) -> Dictionary:
	var out := {}
	for k in CALM:
		var a = CALM[k]
		var b = HUNT[k]
		if a is Color:
			out[k] = (a as Color).lerp(b, h)
		elif a is Vector3:
			out[k] = (a as Vector3).lerp(b, h)
		else:
			out[k] = lerpf(a, b, h)
	return out
