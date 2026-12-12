// Snow Mercy: the whole backdrop in one pass - sky, stars, moon, aurora, three mountain ridges, and the snow field with drifts and glints.
// Pixel space (not UV) so the ground sits where the physics ground is on any screen height.
shader_type canvas_item;
uniform vec2 rect_px = vec2(720.0, 1280.0);
uniform float ground_px = 1120.0;
uniform vec3 sky_top : source_color = vec3(0.04, 0.06, 0.16);
uniform vec3 sky_mid : source_color = vec3(0.08, 0.12, 0.28);
uniform vec3 sky_hor : source_color = vec3(0.22, 0.30, 0.50);
uniform vec3 snow_lit : source_color = vec3(0.60, 0.70, 0.90);
uniform vec3 snow_shade : source_color = vec3(0.22, 0.30, 0.52);
uniform float stars = 1.0;
uniform float moon = 1.0;
uniform vec2 moon_px = vec2(560.0, 230.0);
uniform float aurora = 0.0;
uniform float haze = 0.25;
uniform float night = 1.0;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }

float ridge(float x, float seed, float amp, float freq) { return amp * (0.25 + 0.75 * fbm(vec2(x * freq + seed, seed * 1.7))); }

void fragment() {
	vec2 px = UV * rect_px;
	float t = clamp(px.y / ground_px, 0.0, 1.0);
	vec3 col = mix(sky_top, sky_mid, smoothstep(0.0, 0.62, t));
	col = mix(col, sky_hor, pow(smoothstep(0.50, 1.0, t), 1.6));
	// stars
	vec2 sg = px / 7.0;
	vec2 sc = floor(sg);
	float sh = h21(sc + 3.1);
	vec2 sp = fract(sg) - vec2(0.5) - (vec2(h21(sc + 9.2), h21(sc + 1.4)) - 0.5) * 0.5;
	float star = smoothstep(0.17, 0.0, length(sp)) * step(0.972, sh) * (0.55 + 0.45 * sin(TIME * (1.0 + sh * 3.0) + sh * 40.0));
	col += vec3(0.85, 0.9, 1.0) * star * stars * (1.0 - t) * 1.1;
	// moon + glow
	float md = length(px - moon_px);
	float disc = smoothstep(46.0, 43.0, md);
	float crater = fbm((px - moon_px) * 0.055);
	vec3 mcol = mix(vec3(0.78, 0.84, 0.95), vec3(0.97, 0.98, 1.0), crater);
	col += vec3(0.30, 0.40, 0.65) * (0.16 / (1.0 + md * 0.022)) * moon * 3.0;
	col = mix(col, mcol, disc * moon);
	// aurora: soft curtains that drift
	float ax = px.x / 720.0;
	float wob = vn(vec2(ax * 3.0 + TIME * 0.03, 1.0));
	float cur = smoothstep(0.30, 0.95, vn(vec2(ax * 10.0 + TIME * 0.05, px.y * 0.004 + wob * 2.2)));
	float aband = smoothstep(80.0, 260.0, px.y) * smoothstep(760.0, 380.0, px.y);
	vec3 acol = mix(vec3(0.20, 0.95, 0.65), vec3(0.55, 0.30, 0.95), smoothstep(250.0, 650.0, px.y));
	col += acol * cur * aband * aurora * (0.35 + 0.25 * sin(TIME * 0.4 + ax * 6.0));
	// three ridges, far to near
	float xn = px.x / 720.0;
	float r1 = ground_px - 470.0 - ridge(xn, 1.0, 280.0, 2.2);
	float r2 = ground_px - 310.0 - ridge(xn, 5.0, 220.0, 3.1);
	float r3 = ground_px - 170.0 - ridge(xn, 9.0, 140.0, 4.4);
	vec3 base = mix(sky_hor, sky_top, 0.15);
	vec3 m1 = mix(base, sky_mid, 0.25) * (night > 0.5 ? 0.80 : 0.92);
	vec3 m2 = m1 * 0.78;
	vec3 m3 = m1 * 0.58;
	vec3 sn = mix(snow_lit, vec3(1.0), 0.2);
	if (px.y > r1) { float cap = smoothstep(r1 + 38.0, r1, px.y); float lit = smoothstep(-0.5, 0.5, fbm(vec2(xn * 8.0, px.y * 0.01)) - 0.45); col = mix(m1, sn * 0.9, cap * (0.35 + 0.4 * lit)); col = mix(col, sky_hor, haze * 0.55 * smoothstep(r1, ground_px, px.y)); }
	if (px.y > r2) { float cap = smoothstep(r2 + 30.0, r2, px.y); float lit = smoothstep(-0.5, 0.5, fbm(vec2(xn * 10.0 + 4.0, px.y * 0.012)) - 0.45); col = mix(m2, sn * 0.8, cap * (0.3 + 0.35 * lit)); col = mix(col, sky_hor, haze * 0.38 * smoothstep(r2, ground_px, px.y)); }
	if (px.y > r3) { float cap = smoothstep(r3 + 22.0, r3, px.y); col = mix(m3, sn * 0.6, cap * 0.35); col = mix(col, sky_hor, haze * 0.22 * smoothstep(r3, ground_px, px.y)); }
	// the snow field
	if (px.y >= ground_px) {
		float gy = clamp((px.y - ground_px) / 400.0, 0.0, 1.0);
		vec3 g = mix(snow_lit, snow_shade, pow(gy, 0.7) * 0.7);
		float dr = fbm(vec2(px.x * 0.006, px.y * 0.02 + 3.0));
		g *= 0.90 + 0.18 * dr;
		g += (snow_lit - snow_shade) * 0.22 * smoothstep(0.55, 0.9, fbm(vec2(px.x * 0.015 + 9.0, px.y * 0.05))) * (1.0 - gy);
		// glints
		vec2 gg = floor(vec2(px.x / 4.0, px.y / 4.0));
		float gh = h21(gg + 17.0);
		float tw = step(0.9965, gh) * (0.5 + 0.5 * sin(TIME * (2.0 + gh * 6.0) + gh * 60.0));
		g += vec3(1.0) * tw * (0.5 + night * 0.35);
		g = mix(g, sky_hor, haze * 0.35 * (1.0 - smoothstep(0.0, 0.08, gy)));
		float rim = smoothstep(5.0, 0.0, px.y - ground_px);
		g += (snow_lit * 1.2) * rim * 0.28;
		col = g;
	}
	COLOR = vec4(col, 1.0);
}
