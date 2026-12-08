shader_type canvas_item;
// Screen-edge darkening used for fear, tunnel vision and peering.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	float d = distance(UV, vec2(0.5)) * 1.41421;
	float a = smoothstep(1.05 - strength, 1.35 - strength * 0.4, d) * clamp(strength * 1.8, 0.0, 1.0);
	COLOR = vec4(tint.rgb, a * tint.a);
}
