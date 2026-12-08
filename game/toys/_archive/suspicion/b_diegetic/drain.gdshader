shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;   // 0..1 suspicion
uniform float pulse = 0.0;    // 0..1 momentary flinch

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(g), clamp(amount * 1.2, 0.0, 1.0));
	vec2 d = SCREEN_UV - 0.5;
	float vig = smoothstep(0.75 - amount * 0.35 - pulse * 0.1, 0.2, length(d * vec2(1.3, 1.0)));
	c *= mix(1.0, vig, 0.4 + amount * 0.5);
	c = mix(c, c * vec3(1.1, 0.85, 0.8), pulse * 0.5);
	COLOR = vec4(c, 1.0);
}
