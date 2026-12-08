// Post-process for the low-res frame: color depth / palette with ordered dithering,
// grade, grain, tape effects, and the vision ("dose") layer.
shader_type canvas_item;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

uniform vec2 internal_res = vec2(320.0, 240.0);
uniform float color_levels = 32.0;
uniform float dither = 1.0;
uniform bool use_palette = false;
uniform vec3 palette[16];
uniform int palette_size = 0;
uniform float palette_spread = 0.12;

uniform float saturation = 1.0;
uniform float red_keep = 0.0;
uniform float contrast = 1.0;
uniform float brightness = 0.0;
uniform vec3 tint = vec3(1.0);

uniform float scanlines = 0.0;
uniform float chroma = 0.0;
uniform float noise = 0.0;
uniform float vignette = 0.0;
uniform float dose = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(UV * internal_res);
	vec2 suv = (px + 0.5) / internal_res;

	if (dose > 0.0) {
		suv.x += sin(suv.y * 18.0 + TIME * 1.7) * 0.004 * dose;
		suv.y += sin(suv.x * 11.0 + TIME * 1.1) * 0.003 * dose;
	}

	vec3 c;
	if (chroma > 0.0) {
		vec2 o = vec2(chroma / internal_res.x, 0.0);
		c = vec3(texture(TEXTURE, suv + o).r, texture(TEXTURE, suv).g, texture(TEXTURE, suv - o).b);
	} else {
		c = texture(TEXTURE, suv).rgb;
	}

	if (dose > 0.0) {
		vec2 go = vec2(sin(TIME * 0.7), cos(TIME * 0.53)) * 0.025 * dose;
		vec3 ghost = texture(TEXTURE, suv + go).rgb;
		c = mix(c, max(c, ghost * vec3(1.1, 0.6, 0.5)), 0.6 * dose);
		vec3 blood = vec3(c.r * 1.15 + c.g * 0.35, c.g * 0.45, c.b * 0.35);
		c = mix(c, blood, dose * 0.65);
		float pulse = 0.5 + 0.5 * sin(TIME * 1.3);
		c *= 1.0 - dose * 0.15 * pulse;
	}

	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float redness = clamp((c.r - max(c.g, c.b) - 0.18) * 4.0, 0.0, 1.0);
	float sat = mix(saturation, max(saturation, 1.15), redness * red_keep);
	c = mix(vec3(l), c, sat);
	c = (c - 0.5) * contrast + 0.5 + brightness;
	c *= tint;

	if (noise > 0.0) {
		float n = hash(px + floor(TIME * 24.0) * vec2(13.1, 7.7));
		c += (n - 0.5) * noise;
		float band = step(0.995, hash(vec2(floor(TIME * 12.0), floor(px.y / 3.0))));
		c += band * noise * 1.5;
	}

	if (vignette > 0.0) {
		vec2 d = UV - 0.5;
		c *= 1.0 - vignette * dot(d, d) * 2.2;
	}

	int bi = int(mod(px.x, 4.0)) + int(mod(px.y, 4.0)) * 4;
	float th = (BAYER[bi] + 0.5) / 16.0 - 0.5;

	if (use_palette && palette_size > 0) {
		c += th * dither * palette_spread;
		float best = 1e9;
		vec3 pick = c;
		for (int i = 0; i < 16; i++) {
			if (i >= palette_size) { break; }
			vec3 d = c - palette[i];
			float dd = dot(d, d);
			if (dd < best) { best = dd; pick = palette[i]; }
		}
		c = pick;
	} else {
		c += th * dither / color_levels;
		c = floor(clamp(c, 0.0, 1.0) * (color_levels - 1.0) + 0.5) / (color_levels - 1.0);
	}

	if (scanlines > 0.0) {
		float line = fract(UV.y * internal_res.y);
		c *= 1.0 - scanlines * smoothstep(0.45, 0.95, line);
	}

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
