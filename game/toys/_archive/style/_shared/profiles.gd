extends RefCounted
## The four look variants. Every knob of the PS1 pipeline lives here, so a new
## variant is a new entry. Colors are sRGB.

static func _pal(hexes: Array) -> Array:
	var out := []
	for h in hexes:
		out.append(Color(h))
	return out


static func all() -> Dictionary:
	return {
		"a_faithful": {
			"label": "A · Faithful PS1",
			"desc": "320x240, hard vertex jitter, full affine warp, 15-bit color + dither, black night fog.",
			"res": Vector2i(320, 240), "snap": Vector2(320, 240), "affine": 1.0, "light_steps": 0.0,
			"ambient": Color(0.16, 0.16, 0.18), "sun_dir": Vector3(0.3, -1.0, 0.4), "sun_color": Color(0.12, 0.12, 0.16),
			"lamp_mul": 1.0, "fog_color": Color(0.02, 0.02, 0.03), "fog_start": 8.0, "fog_end": 46.0, "glow_pierce": 0.6,
			"levels": 32.0, "dither": 1.0, "palette": [], "palette_spread": 0.12,
			"saturation": 1.0, "red_keep": 0.0, "contrast": 1.0, "brightness": 0.0, "tint": Color(1, 1, 1),
			"scanlines": 0.0, "chroma": 0.0, "noise": 0.0, "vignette": 0.0,
		},
		"b_fog_grime": {
			"label": "B · Fog & grime",
			"desc": "256x192 chunky pixels, heavy jitter, 16-color mud palette, thick grey-brown day fog, grain.",
			"res": Vector2i(256, 192), "snap": Vector2(160, 120), "affine": 0.8, "light_steps": 0.0,
			"ambient": Color(0.46, 0.44, 0.41), "sun_dir": Vector3(0.2, -1.0, 0.3), "sun_color": Color(0.2, 0.2, 0.18),
			"lamp_mul": 0.4, "fog_color": Color("#5c5852"), "fog_start": 2.0, "fog_end": 34.0, "glow_pierce": 0.2,
			"levels": 32.0, "dither": 0.9, "palette_spread": 0.06,
			"palette": _pal(["#0e0d0c", "#1f1c19", "#33302b", "#4a4640", "#635e56", "#7d776d", "#9a9388", "#b8b1a5",
				"#d6cfc2", "#3b2a1e", "#5c4330", "#7a5c3e", "#5e1a14", "#8c2a1e", "#4b5040", "#6e7360"]),
			"saturation": 0.8, "red_keep": 0.5, "contrast": 0.95, "brightness": 0.0, "tint": Color(1.0, 0.99, 0.95),
			"scanlines": 0.0, "chroma": 0.0, "noise": 0.04, "vignette": 0.25,
		},
		"c_vhs_tape": {
			"label": "C · Tape (found footage)",
			"desc": "640x480 sharper geometry, mild jitter, VHS: chroma bleed, scanlines, tape noise, vignette, pitch-black fog.",
			"res": Vector2i(640, 480), "snap": Vector2(320, 240), "affine": 0.5, "light_steps": 0.0,
			"ambient": Color(0.08, 0.08, 0.1), "sun_dir": Vector3(0.3, -1.0, 0.4), "sun_color": Color(0.05, 0.06, 0.09),
			"lamp_mul": 1.4, "fog_color": Color(0, 0, 0), "fog_start": 4.0, "fog_end": 38.0, "glow_pierce": 0.7,
			"levels": 24.0, "dither": 0.5, "palette": [], "palette_spread": 0.12,
			"saturation": 0.85, "red_keep": 0.0, "contrast": 1.15, "brightness": 0.0, "tint": Color(1.0, 0.97, 0.9),
			"scanlines": 0.3, "chroma": 1.4, "noise": 0.1, "vignette": 0.7,
		},
		"d_state_red": {
			"label": "D · State red",
			"desc": "320x240, banded lighting, 8-color grey palette where only red survives. Color means something.",
			"res": Vector2i(320, 240), "snap": Vector2(320, 240), "affine": 0.9, "light_steps": 5.0,
			"ambient": Color(0.32, 0.32, 0.34), "sun_dir": Vector3(0.3, -1.0, 0.4), "sun_color": Color(0.3, 0.3, 0.32),
			"lamp_mul": 1.0, "fog_color": Color("#0b0b0d"), "fog_start": 8.0, "fog_end": 46.0, "glow_pierce": 0.6,
			"levels": 32.0, "dither": 1.0, "palette_spread": 0.16,
			"palette": _pal(["#050506", "#1a1a1c", "#333336", "#55555a", "#86868a", "#bdbab3", "#e4dfd2", "#6e120e", "#b8221a"]),
			"saturation": 0.0, "red_keep": 1.0, "contrast": 1.1, "brightness": 0.06, "tint": Color(1, 1, 1),
			"scanlines": 0.0, "chroma": 0.0, "noise": 0.0, "vignette": 0.3,
		},
	}
