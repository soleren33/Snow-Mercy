// VEIL 0.18.5 - snow over the territory map (a full-rect ColorRect MapLife adds above the mist, below the banners; the sibling of map_rain.gdshader).
// Three depth sheets of small, CRISP flakes (the far ones are specks, the near ones a few px). Subtle and varied on purpose - it sits over a map people have to read.
//   amount     0 = none, ~0.3 = flurries, 1 = a blizzard (denser, quicker)
//   blizzard   0..1: more wind and a hint of streaking, and a thin whiteout haze drifting across the land
//   wind       slant, -1..1 (positive = blowing toward +x). Kept SMALL: snow mostly FALLS; the wind is a lean, never a conveyor belt
//   tone       the flakes' colour (MapLife cools and dims it at night)
// Cheap on purpose (web): a few hashes per pixel per sheet; the haze and the gusts read two taps of MapLife's baked noise.
shader_type canvas_item;
render_mode blend_mix;

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float flake_detail : hint_range(0.0, 1.0) = 0.6;   // 0 = plain round dots; >0 = faint crystal lobes on the larger flakes (cell-hash shape, fades to a dot below ~3 px)
uniform float blizzard : hint_range(0.0, 1.0) = 0.0;
uniform float wind : hint_range(-1.0, 1.0) = 0.10;
// `pace` is the blizzard's CONSTANT strength for everything that multiplies TIME (flake fall + drift, the haze banks): `blizzard` itself may now ARRIVE gradually (MapLife ramps it over ~40 s), and a TIME-multiplied term whose factor changes
// every frame makes the whole pattern lurch (TIME x delta-factor) - that was the blizzard "zig-zags and intense cloud movement". Amplitude-type uses of `blizzard` (streaks, haze alpha, weave size) still ramp.
uniform float pace : hint_range(0.0, 1.0) = 0.0;
uniform float speed = 3.2;
uniform float alpha_scale = 1.0;
uniform float gain = 2.2;
uniform vec3 tone : source_color = vec3(0.90, 0.94, 1.0);
uniform vec3 haze_tone : source_color = vec3(0.80, 0.86, 0.95);
uniform sampler2D noise_tex : repeat_enable, filter_linear;
// v0.17.1 extended world: the rect spans more than the old map, so UV is mapped back into the old map's frame (identity by default).
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_off = vec2(0.0);

uniform float aspect_y = 1.7778;

float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smooth gusting: the flow speeds up and eases off. The pattern's clock is the INTEGRAL of the gust, so the speed changes without ever making the flakes jump.
// Each sheet has its own gust clock, so the depth layers surge out of step with each other.
float flow_clock(float a, float w1, float b, float w2) {
	return TIME + (a / w1) * (1.0 - cos(w1 * TIME)) + (b / w2) * (1.0 - cos(w2 * TIME));
}

// One sheet of flakes. `cells` = grid columns across the old map, `fall` = fall speed in cells/s, `radius` = flake radius in cell units, `streak` = how far a blizzard
// elongates a flake along its fall, `dens` = the share of cells that carry a flake, `skew` = this sheet's grid is turned a few degrees off the fall so the sheets never share a
// lattice direction, `clump` = how strongly density follows the drifting gusts, `gust` = this sheet's own gust clock.
// NOT in step, NOT a conveyor (after "too synchronous", then "too linear, all flowing left to right, too blobby"): the mean slant is small; every grid COLUMN falls at its own speed
// and leans its own way (about half of them left, half right), and its path WEAVES - a lateral wave that moves with the flake - so no trajectory is a straight line; every flake
// has its own size, brightness, twinkle, swirl and sway rate; edges are crisp (a flake is a point of light, not a soft disc); the cell is re-rolled each time a column carries a
// new one past; and the three sheets surge on separate gust clocks.
float sheet(vec2 uv, float cells, float fall, float radius, float streak, float seed, float dens, float skew, float clump, float gust) {
	float drift = wind * (0.25 + 0.8 * pace);                   // the mean lean: small
	float th = atan(drift);
	float t = gust * fall * speed * (0.6 + 0.8 * pace) * sqrt(1.0 + drift * drift);
	vec2 q = vec2(uv.x, uv.y * aspect_y) * cells;
	q -= vec2(drift, 1.0) * (t / sqrt(1.0 + drift * drift));        // everything is carried along the (nearly vertical) flow
	float ang = th + skew;
	float cs = cos(ang);
	float sn = sin(ang);
	vec2 p = vec2(q.x * cs - q.y * sn, q.x * sn + q.y * cs);
	float colx = floor(p.x);
	float hc = hash2(vec2(colx, seed + 3.0));                       // this column's own character
	float hc2 = hash2(vec2(colx * 1.7, seed + 11.0));
	p.y -= t * 1.1 * (hc - 0.35);                                   // it falls slower or faster than the rest, some of them against it
	p.x += p.y * (hc2 - 0.5) * 0.45;                                // ...and leans its own way: about half the columns lean left, half right
	// the weave: a lateral wave along the path, each column its own period, phase and strength, drifting with time - no straight lines
	p.x += sin(p.y * (0.55 + hc * 0.9) + TIME * (0.45 + hc2 * 0.9) + hc * 6.28) * (0.26 + 0.28 * hc2) * (1.0 + 0.5 * blizzard);
	float st = 1.0 + pace * streak;   // CONSTANT (pace), not lizzard: p.y holds the accumulated fall, so dividing it by a RAMPING factor slides and re-rolls every cell while the blizzard arrives
	p.y /= st;                                                      // taller cells in a blizzard: room for the elongation
	vec2 c = vec2(floor(p.x), floor(p.y));
	vec2 f = vec2(fract(p.x), fract(p.y));
	float h = hash2(c + seed);
	float h2 = hash2(c * 1.37 + seed + 9.1);
	float h3 = hash2(c * 0.73 + seed + 21.7);
	float h4 = hash2(c * 2.11 + seed + 5.3);
	float h5 = hash2(c * 3.37 + seed + 13.9);
	// where in its cell the flake sits and how it swirls (each at its own rate)
	float sway = 0.10 * (0.4 + 1.2 * h5);
	vec2 pos = vec2(0.5 + (h4 - 0.5) * 0.30 + sway * sin(TIME * (0.5 + h2 * 2.4) + h * 6.28),
	                0.5 + (h5 - 0.5) * 0.22 + 0.09 * sin(TIME * (0.4 + h3 * 1.6) + h2 * 6.28));
	vec2 d = f - pos;
	float r = radius * (0.38 + 0.80 * h3 * h3);                     // mostly specks, a few larger (all small)
	float L = 1.0 + blizzard * streak * 0.12 * (0.3 + 0.7 * h4);    // only a hint of elongation in a blizzard
	d.y *= st / L;
	// SUBTLE UNIQUE FLAKES: the outline is modulated by a few lobes (mostly six - a crystal - sometimes 3 or 12) with a per-flake rotation, all from the CELL HASH (never TIME).
	// The detail fades out as the flake's apparent size falls toward ~2-4 px (fwidth), so small flakes are plain soft dots: nothing crawls or twinkles.
	float dl = length(d);
	float apx = r / max(fwidth(dl), 1e-5);
	float dw = flake_detail * smoothstep(2.2, 5.0, apx);
	float lobes = h4 < 0.12 ? 3.0 : (h4 < 0.30 ? 12.0 : 6.0);
	float rot = h5 * 6.2832;
	float shape = 1.0 + dw * (0.16 + 0.20 * h2) * cos(lobes * (atan(d.y, d.x) + rot));
	float re = r * shape;
	float flake = 1.0 - smoothstep(re * 0.62, re, dl);         // crisp: a point of light, not a blob
	float on = step(1.0 - min(dens * st * clump, 0.95), h);
	float twinkle = 0.78 + 0.22 * sin(TIME * (1.4 + 3.0 * h4) + h * 40.0);
	float bright = (0.50 + 0.50 * h2 * h2) * twinkle;               // mostly faint, a few bright
	return flake * on * bright;
}

// slow drifting banks (the haze, and the gusts that decide where the snow thickens)
float bank(vec2 uv) {
	vec2 p = vec2(uv.x * 1.6, uv.y * aspect_y * 2.6);
	p.x -= TIME * (0.020 + 0.030 * wind) * (0.6 + pace);
	p.y -= TIME * 0.006;
	float n = texture(noise_tex, p).r * 0.62 + texture(noise_tex, p * 2.4 + vec2(0.31, 0.17)).g * 0.38;
	return smoothstep(0.38, 0.78, n);
}

void fragment() {
	vec2 muv = UV * uv_scale + uv_off;
	float a = amount;
	// share of cells carrying a flake: sparse flurries -> a firm blizzard (the nearer sheets are fewer and faster)
	float lead = pow(a, 1.35);   // the density builds as a SQUARE of the amount: at the first trace of a squall there are only a handful of flakes, then it thickens
	float far_d  = mix(0.0, 0.50, lead);
	float mid_d  = mix(0.0, 0.40, lead);
	float near_d = mix(0.0, 0.21 + 0.09 * blizzard, lead);   // 0.18.7: a blizzard's near sheet is thicker (amplitude only)
	// drifting gusts of density: clumps and lulls - two different banks so the sheets thicken in different places
	float gust_a = mix(0.35, 1.9, bank(muv * 1.7 + vec2(0.4, 0.2)));
	float gust_b = mix(0.35, 1.9, bank(muv * 1.3 + vec2(2.1, 0.7)));
	float c_far  = flow_clock(0.10, 0.29, 0.06, 0.77);
	float c_mid  = flow_clock(0.13, 0.37, 0.08, 0.91);
	float c_near = flow_clock(0.17, 0.53, 0.10, 1.13);
	float f_far  = sheet(muv, 150.0, 2.6, 0.34, 2.0, 0.0, far_d, 0.07, gust_a, c_far);
	float f_mid  = sheet(muv, 96.0, 3.1, 0.34, 2.6, 3.7, mid_d, -0.09, gust_b, c_mid);
	float f_near = sheet(muv, 58.0, 3.5, 0.32 + 0.04 * blizzard, 3.4, 8.3, near_d, 0.13, gust_a, c_near);   // ...and a few big, soft flakes cross the lens
	float flakes = (f_far * 0.42 + f_mid * 0.66 + f_near * 0.95) * gain;
	// fewer, fainter flakes in the hazed distance (the top of the map)
	flakes *= mix(0.55, 1.0, clamp(muv.y, 0.0, 1.0));
	// the whole fall breathes a little (alpha only, never density: nothing blinks on or off)
	float breathe = 1.0 + 0.10 * sin(TIME * 0.21) + 0.06 * sin(TIME * 0.53 + 1.3);
	float fa = flakes * (1.00 + 0.25 * a) * breathe * smoothstep(0.0, 0.22, a);   // and the flakes themselves fade up from nothing, so the first ones are barely there
	// the blizzard's haze: thin, patchy white-blue air in the gusts - the map must stay readable through it
	float far_k = 1.0 - clamp(muv.y, 0.0, 1.0);   // 0.18.7: visibility falls with distance - the far (top) of the map sinks into the white, the foreground stays crisp
	float hz = bank(muv) * blizzard * (0.05 + 0.08 * far_k) + blizzard * (0.04 + 0.12 * far_k);   // 0.18.7: mostly an even distance fade; the blobby banks were the "smoke"
	vec3 col = mix(haze_tone, tone, clamp(fa * 2.4, 0.0, 1.0));
	float al = max(clamp(fa, 0.0, 0.85), hz);
	COLOR = vec4(col, clamp(al, 0.0, 0.58 + 0.12 * blizzard) * step(0.001, a) * alpha_scale);
}
