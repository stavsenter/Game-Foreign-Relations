// PS1 world shader for the style toys.
// Per-vertex (Gouraud) lighting, per-vertex fog, vertex snapping (jitter),
// affine texture warping, nearest-filtered textures, and a "dose" wobble for visions.
// Texture alpha: 1 = normal, ~0.5 = self-lit (lamps, windows), 0 = cut out (leaves).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float emission = 0.0;

uniform vec2 snap_res = vec2(320.0, 240.0);
uniform float snap_on = 1.0;
uniform float affine = 1.0;
uniform float light_steps = 0.0;

uniform vec4 ambient : source_color = vec4(0.1, 0.1, 0.12, 1.0);
uniform vec3 sun_dir = vec3(0.3, -1.0, 0.4);
uniform vec4 sun_color : source_color = vec4(0.12, 0.12, 0.16, 1.0);
uniform vec4 light_pos[8];
uniform vec4 light_col[8];
uniform int light_count = 0;

uniform vec4 fog_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float fog_start = 6.0;
uniform float fog_end = 40.0;

uniform float dose = 0.0;
uniform float glow_pierce = 0.6;

varying vec3 v_light;
varying float v_fog;
varying vec3 v_affine;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);

	if (dose > 0.0) {
		float t = TIME;
		vec3 off = vec3(
			sin(wpos.y * 1.7 + t * 1.3),
			sin(wpos.x * 1.3 + wpos.z * 0.7 + t * 0.9) * 0.6,
			cos(wpos.z * 1.1 + t * 1.1));
		float breathe = 0.5 + 0.5 * sin(t * 0.6 + wpos.y * 0.3);
		wpos += off * dose * 0.14 * breathe;
	}

	vec3 lit = ambient.rgb + sun_color.rgb * max(dot(wn, -normalize(sun_dir)), 0.0);
	for (int i = 0; i < light_count; i++) {
		vec3 d = light_pos[i].xyz - wpos;
		float dist = length(d);
		float att = clamp(1.0 - dist / light_pos[i].w, 0.0, 1.0);
		att *= att;
		float ndl = max(dot(wn, d / max(dist, 0.001)), 0.0);
		lit += light_col[i].rgb * light_col[i].a * att * (0.35 + 0.65 * ndl);
	}
	if (light_steps > 0.0) {
		lit = floor(lit * light_steps + 0.5) / light_steps;
	}
	v_light = lit;

	vec4 view = VIEW_MATRIX * vec4(wpos, 1.0);
	v_fog = clamp((-view.z - fog_start) / max(fog_end - fog_start, 0.01), 0.0, 1.0);

	vec4 clip = PROJECTION_MATRIX * view;
	if (snap_on > 0.5) {
		vec2 g = snap_res * 0.5;
		clip.xy = round(clip.xy / clip.w * g) / g * clip.w;
	}
	POSITION = clip;
	v_affine = vec3(UV * clip.w, clip.w);
}

void fragment() {
	vec2 aff_uv = v_affine.xy / v_affine.z;
	vec2 uv = mix(UV, aff_uv, affine);
	vec4 tex = texture(albedo_tex, uv);
	if (tex.a < 0.25) { discard; }
	float glow = max(emission, step(tex.a, 0.75));
	vec3 c = tex.rgb * tint.rgb;
	c *= mix(v_light, vec3(1.0), glow);
	c = mix(c, fog_color.rgb, v_fog * (1.0 - glow * glow_pierce));
	ALBEDO = c;
}
