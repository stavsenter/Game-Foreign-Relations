shader_type canvas_item;
uniform float desat = 1.0;
uniform float pixel = 1.0;
uniform float grain = 0.08;
uniform float darken = 0.65;
uniform float flash = 0.0;

void fragment() {
	vec2 res = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV;
	if (pixel > 1.0) { uv = (floor(uv * res / pixel) + 0.5) * pixel / res; }
	vec3 c = texture(TEXTURE, uv).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(g) * vec3(1.05, 0.97, 0.86), desat);
	c += (fract(sin(dot(floor(UV * res) + floor(TIME * 12.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * grain;
	c *= darken;
	c = mix(c, vec3(1.0), flash);
	COLOR = vec4(c, 1.0);
}
