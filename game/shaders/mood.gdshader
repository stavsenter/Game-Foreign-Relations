// RUN SKELETON world mood (Stav: calm = mildly sun-bleached with a bit of color;
// manhunt/lockdown = grey and red; the contrast should be jarring).
// Placeholder grade over the whole screen. Final look belongs to the style thread and Stav.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float manhunt : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 calm = mix(vec3(l), c, 0.6) * vec3(1.05, 1.0, 0.9) + vec3(0.07, 0.06, 0.03);
	vec3 grey = vec3(l) * 0.85;
	vec3 red = vec3(l * 1.1 + 0.04, l * 0.3, l * 0.27);
	vec3 hunt = mix(grey, red, smoothstep(0.2, 0.8, l) * 0.35);
	COLOR = vec4(mix(calm, hunt, manhunt), 1.0);
}
