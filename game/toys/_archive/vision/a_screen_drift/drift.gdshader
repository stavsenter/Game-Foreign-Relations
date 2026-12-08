shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float dose = 0.0; // 0..3, smoothed

void fragment() {
	vec2 uv = SCREEN_UV;
	float d1 = clamp(dose, 0.0, 1.0);
	float d2 = clamp(dose - 1.0, 0.0, 1.0);
	float d3 = clamp(dose - 2.0, 0.0, 1.0);
	// 2: slow breathing warp.
	uv += vec2(sin(uv.y * 9.0 + TIME * 0.7), cos(uv.x * 7.0 + TIME * 0.5)) * 0.006 * d2;
	// 3: swirl toward the centre.
	vec2 c = uv - 0.5;
	float a = d3 * 0.35 * sin(TIME * 0.3) * (0.6 - length(c));
	uv = 0.5 + mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * c;
	// 1: colour fringes at the edges.
	float edge = length(SCREEN_UV - 0.5) * 2.0;
	float off = 0.004 * d1 * edge + 0.01 * d3;
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(off, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(off, 0.0)).b;
	// 3: a second, late image.
	vec3 ghost = texture(screen_tex, uv + vec2(sin(TIME * 0.4) * 0.03, 0.0)).rgb;
	col = mix(col, max(col, ghost), 0.45 * d3);
	// 2+: sickly warm cast, crushed blacks.
	col = mix(col, col * vec3(1.15, 1.0, 0.7) + vec3(0.02, 0.0, 0.03), 0.6 * d2);
	COLOR = vec4(col, 1.0);
}
