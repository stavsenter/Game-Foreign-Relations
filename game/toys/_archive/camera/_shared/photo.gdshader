shader_type canvas_item;
// How a print looks: grain, vignette, warm desaturated film, optional motion blur,
// light leak, and a "develop" value that brings the image up out of the dark.

uniform float develop : hint_range(0.0, 1.0) = 1.0;
uniform float grain = 0.09;
uniform vec2 blur_dir = vec2(0.0);
uniform float vignette = 0.45;
uniform float leak = 0.0;
uniform float exposure = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed * 17.13) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		float t = float(i) / 8.0 - 0.5;
		c += texture(TEXTURE, uv + blur_dir * t).rgb;
	}
	c /= 9.0;
	c *= exposure;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l), 0.4) * vec3(1.06, 1.0, 0.88);
	float d = distance(uv, vec2(0.5));
	c *= 1.0 - vignette * smoothstep(0.25, 0.75, d);
	c += leak * vec3(1.0, 0.35, 0.08) * smoothstep(0.7, 0.0, distance(uv, vec2(0.95, 0.15)));
	c += (hash(floor(uv * vec2(360.0, 240.0))) - 0.5) * grain;

	// developing: shadows arrive first, then midtones, the paper starts near-black
	float dv = clamp(develop, 0.0, 1.0);
	vec3 paper = vec3(0.05, 0.035, 0.03);
	vec3 partial = smoothstep(vec3(1.0 - dv), vec3(1.0), c) * dv;
	vec3 shown = mix(partial, c, smoothstep(0.6, 1.0, dv));
	c = mix(paper, shown, smoothstep(0.0, 0.25, dv));
	COLOR = vec4(c, 1.0);
}
