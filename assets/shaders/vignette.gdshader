shader_type canvas_item;
uniform vec3 tint : source_color = vec3(0.02, 0.04, 0.12);
uniform float strength = 0.55;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.46)) * vec2(1.0, 0.78);
	float v = smoothstep(0.28, 0.78, length(d));
	COLOR = vec4(tint, v * strength);
}
