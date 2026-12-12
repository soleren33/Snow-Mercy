// Snow Mercy: the mountain slope, seen from above and behind. It scrolls with the run: snow with drifts, wind-ripples, glints, and a darker forest floor at the edges.
shader_type canvas_item;
uniform vec2 rect_px = vec2(720.0, 1280.0);
uniform float scroll = 0.0;
uniform vec3 lit : source_color = vec3(0.90, 0.94, 1.0);
uniform vec3 shade : source_color = vec3(0.62, 0.72, 0.90);
uniform vec3 forest : source_color = vec3(0.16, 0.26, 0.30);
uniform float night = 0.0;
uniform float field_l = 56.0;
uniform float field_r = 664.0;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vn(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }

void fragment() {
	vec2 px = UV * rect_px;
	float wy = px.y + scroll;
	float side = abs(px.x - 360.0) / 304.0;
	vec3 g = mix(lit, shade, smoothstep(0.2, 1.1, side) * 0.55);
	// big soft drifts, then finer wind ripples running down the slope
	float dr = fbm(vec2(px.x * 0.0045, wy * 0.0028));
	g *= 0.88 + 0.22 * dr;
	float rip = sin((px.x * 0.021 + fbm(vec2(px.x * 0.01, wy * 0.006)) * 6.0)) * 0.5 + 0.5;
	g += (lit - shade) * 0.10 * rip * smoothstep(0.35, 0.8, fbm(vec2(px.x * 0.012 + 3.0, wy * 0.01)));
	// glints
	vec2 gg = floor(vec2(px.x / 4.0, wy / 4.0));
	float gh = h21(gg + 11.0);
	float tw = step(0.9968, gh) * (0.5 + 0.5 * sin(TIME * (2.0 + gh * 6.0) + gh * 60.0));
	g += vec3(1.0) * tw * (0.45 + 0.4 * night);
	// the forest floor at the edges
	float edge = smoothstep(field_l - 6.0, field_l - 44.0, px.x) + smoothstep(field_r + 6.0, field_r + 44.0, px.x);
	vec3 f = mix(forest, forest * 1.35, fbm(vec2(px.x * 0.02, wy * 0.01)));
	f = mix(f, g, 0.18);
	g = mix(g, f, clamp(edge, 0.0, 1.0));
	COLOR = vec4(g, 1.0);
}
