extends RefCounted
# Everything on the mountain is drawn here, in code, as little side-view sprites standing on the slope (SkiFree style). `p` is the foot / ground point.
const Gnome := preload("res://scripts/Gnome.gd")
const SNOW := Color(0.96, 0.98, 1.0)
const SNOW_D := Color(0.72, 0.80, 0.94)
# v0.5: true while the high-quality tier is on (opt-in only: ?hq=1): lines get smoothed edges
static var hq := false

static func shadow(ci: CanvasItem, p: Vector2, rx: float, ry: float) -> void:
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(p + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, Color(0.25, 0.33, 0.55, 0.28))

static func tree(ci: CanvasItem, p: Vector2, h: float, night: float) -> void:
	var g := Color(0.13, 0.32, 0.30).lerp(Color(0.05, 0.13, 0.18), night)
	var w := h * 0.38
	shadow(ci, p, w * 0.9, h * 0.07)
	ci.draw_rect(Rect2(p.x - h * 0.04, p.y - h * 0.12, h * 0.08, h * 0.12), Color(0.30, 0.20, 0.14))
	for k in 4:
		var u := float(k) / 4.0
		var y0 := p.y - h * (0.10 + u * 0.62)
		var tw := w * (1.0 - u * 0.58)
		var th := h * 0.34
		ci.draw_colored_polygon(PackedVector2Array([Vector2(p.x - tw, y0), Vector2(p.x + tw, y0), Vector2(p.x, y0 - th)]), g.lightened(0.04 * k))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(p.x - tw * 0.92, y0 - th * 0.08), Vector2(p.x - tw * 0.1, y0 - th * 0.86), Vector2(p.x + tw * 0.1, y0 - th * 0.9), Vector2(p.x + tw * 0.6, y0 - th * 0.40), Vector2(p.x + tw * 0.2, y0 - th * 0.28), Vector2(p.x - tw * 0.2, y0 - th * 0.36)]), SNOW)

static func rock(ci: CanvasItem, p: Vector2, s: float, seed_v: float) -> void:
	shadow(ci, p, s * 1.0, s * 0.22)
	var pts := PackedVector2Array()
	var n := 9
	for k in n:
		var a := PI + TAU * k / float(n) * 0.5 * 2.0
		var rr := s * (0.85 + 0.22 * sin(k * 2.3 + seed_v))
		pts.append(p + Vector2(cos(PI + PI * k / float(n - 1)) * rr, -sin(PI * k / float(n - 1)) * rr * 0.9))
	ci.draw_colored_polygon(pts, Color(0.44, 0.47, 0.55))
	ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], p + Vector2(0, -s * 0.2)]), Color(0.55, 0.58, 0.66))
	ci.draw_polyline(pts, Color(0.2, 0.22, 0.3), 2.5)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 0.7, -s * 0.55), p + Vector2(-s * 0.1, -s * 0.95), p + Vector2(s * 0.5, -s * 0.8), p + Vector2(s * 0.2, -s * 0.62), p + Vector2(-s * 0.3, -s * 0.66)]), SNOW)

static func cabin(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	shadow(ci, p, s * 1.1, s * 0.2)
	var w := s * 1.5
	var h := s * 0.85
	ci.draw_rect(Rect2(p.x - w * 0.5, p.y - h, w, h), Color(0.50, 0.32, 0.20))
	for k in 5:
		ci.draw_line(Vector2(p.x - w * 0.5, p.y - h + k * h / 5.0), Vector2(p.x + w * 0.5, p.y - h + k * h / 5.0), Color(0.36, 0.22, 0.14), 2.0)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w * 0.62, p.y - h), Vector2(p.x + w * 0.62, p.y - h), Vector2(p.x, p.y - h - s * 0.62)]), Color(0.36, 0.20, 0.18))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w * 0.62, p.y - h), Vector2(p.x + w * 0.62, p.y - h), Vector2(p.x + w * 0.5, p.y - h - s * 0.1), Vector2(p.x, p.y - h - s * 0.72), Vector2(p.x - w * 0.5, p.y - h - s * 0.1)]), SNOW)
	ci.draw_rect(Rect2(p.x - w * 0.1, p.y - h * 0.62, w * 0.2, h * 0.62), Color(0.28, 0.17, 0.12))
	ci.draw_rect(Rect2(p.x + w * 0.2, p.y - h * 0.75, w * 0.18, w * 0.16), Color(1.0, 0.78, 0.38))
	ci.draw_rect(Rect2(p.x - w * 0.36, p.y - h - s * 0.5, w * 0.12, s * 0.36), Color(0.42, 0.34, 0.34))
	for k in 3:
		var ph := fmod(t * 0.7 + k * 0.33, 1.0)
		ci.draw_circle(Vector2(p.x - w * 0.30 + ph * 14.0, p.y - h - s * 0.55 - ph * 46.0), 5.0 + ph * 9.0, Color(1, 1, 1, (1.0 - ph) * 0.5))

static func person(ci: CanvasItem, p: Vector2, t: float, jacket: Color, face_right: bool, ski: bool, scale: float, panic: bool = false) -> void:
	var f := 1.0 if face_right else -1.0
	var bob := sin(t * 9.0) * (1.0 if not ski else 0.4)
	shadow(ci, p, 13.0 * scale, 3.5 * scale)
	var s := scale
	if ski:
		# legs from the jacket down to the skis (the figure used to hover a few pixels above them)
		ci.draw_line(p + Vector2(-3, -9) * s, p + Vector2(-3, 0) * s, Color(0.17, 0.18, 0.28), 3.4 * s, hq)
		ci.draw_line(p + Vector2(3, -9) * s, p + Vector2(3, 2) * s, Color(0.17, 0.18, 0.28), 3.4 * s, hq)
		ci.draw_line(p + Vector2(-9, 1) * s, p + Vector2(9, 5) * s, Color(0.15, 0.15, 0.2), 3.0 * s, hq)
		ci.draw_line(p + Vector2(-9, -3) * s, p + Vector2(9, 1) * s, Color(0.85, 0.2, 0.2), 3.0 * s, hq)
	else:
		ci.draw_line(p + Vector2(-3, -10) * s, p + Vector2(-5 - 3 * bob * 0.2, 0) * s, Color(0.2, 0.2, 0.3), 4.0 * s)
		ci.draw_line(p + Vector2(3, -10) * s, p + Vector2(5 + 3 * bob * 0.2, 0) * s, Color(0.2, 0.2, 0.3), 4.0 * s)
	ci.draw_rect(Rect2(p.x - 8 * s, p.y - 28 * s + bob * 0.6, 16 * s, 20 * s), jacket)
	ci.draw_rect(Rect2(p.x - 8 * s - f * 5 * s, p.y - 25 * s + bob * 0.6, 7 * s, 14 * s), jacket.darkened(0.3))
	ci.draw_circle(p + Vector2(0, -34 * s + bob * 0.6), 7.5 * s, Color(0.97, 0.80, 0.68))
	var hc := p + Vector2(0, -34 * s + bob * 0.6)
	if ski:
		_beanie(ci, hc, s, jacket, t, f)
		# a scarf streaming out behind him
		var neck := p + Vector2(0, -27 * s + bob * 0.6)
		var sc_col := jacket.lightened(0.45)
		var fl := sin(t * 11.0) * 1.6 * s
		ci.draw_polyline(PackedVector2Array([neck, neck + Vector2(-f * 6.0 * s, 1.5 * s + fl * 0.4), neck + Vector2(-f * 11.0 * s, 4.5 * s + fl), neck + Vector2(-f * 16.0 * s, 4.0 * s - fl * 0.6)]), sc_col, 3.4 * s, hq)
	else:
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8 * s, -37 * s + bob * 0.6), p + Vector2(8 * s, -37 * s + bob * 0.6), p + Vector2(0, -48 * s + bob * 0.6)]), jacket.lightened(0.25))
	if panic:
		ci.draw_line(p + Vector2(-7 * s, -24 * s), p + Vector2(-15 * s, -42 * s + bob), Color(0.4, 0.3, 0.2), 2.5 * s)
		ci.draw_line(p + Vector2(7 * s, -24 * s), p + Vector2(15 * s, -42 * s - bob), Color(0.4, 0.3, 0.2), 2.5 * s)
	else:
		ci.draw_line(p + Vector2(f * 8 * s, -22 * s), p + Vector2(f * 17 * s, -2 * s), Color(0.4, 0.3, 0.2), 2.0 * s)

# the skier's pom-pom beanie: a round dome in the jacket colour, a cream turned-up band, a fluffy pom that bounces with the run
static func _beanie(ci: CanvasItem, hc: Vector2, s: float, jacket: Color, t: float, f: float) -> void:
	var dome := PackedVector2Array()
	for k in 11:
		var a := PI + PI * float(k) / 10.0
		dome.append(hc + Vector2(cos(a) * 8.8 * s, sin(a) * 9.4 * s - 1.2 * s))
	ci.draw_colored_polygon(dome, jacket.lightened(0.22))
	ci.draw_rect(Rect2(hc.x - 9.0 * s, hc.y - 6.2 * s, 18.0 * s, 3.8 * s), Color(0.97, 0.95, 0.90))
	ci.draw_rect(Rect2(hc.x - 9.0 * s, hc.y - 3.0 * s, 18.0 * s, 0.9 * s), jacket.darkened(0.15))
	var pom := hc + Vector2(sin(t * 8.0) * 1.1 * s - f * 1.0 * s, -12.2 * s + absf(sin(t * 8.0)) * 0.9 * s)
	ci.draw_circle(pom + Vector2(0, 0.6 * s), 3.7 * s, Color(0.80, 0.84, 0.94))
	ci.draw_circle(pom, 3.4 * s, Color(1.0, 1.0, 1.0))

static func sled(ci: CanvasItem, p: Vector2, s: float, face_right: bool, t: float) -> void:
	var f := 1.0 if face_right else -1.0
	shadow(ci, p, s * 1.1, s * 0.22)
	ci.draw_line(p + Vector2(-s * 0.9, -2), p + Vector2(s * 0.9 * f * 0.9 + f * 6.0, -2), Color(0.15, 0.15, 0.2), 5.0)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 0.9, -4), p + Vector2(s * 0.9, -4), p + Vector2(s * 0.8, -s * 0.55), p + Vector2(-s * 0.7, -s * 0.6)]), Color(0.82, 0.16, 0.16))
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(f * s * 0.2, -s * 0.55), p + Vector2(f * s * 0.85, -s * 0.5), p + Vector2(f * s * 0.5, -s * 0.95)]), Color(0.6, 0.85, 0.95, 0.9))
	ci.draw_circle(p + Vector2(-f * s * 0.2, -s * 0.9), s * 0.28, Color(0.97, 0.80, 0.68))
	ci.draw_circle(p + Vector2(-f * s * 0.2, -s * 1.0), s * 0.3, Color(0.2, 0.2, 0.25))
	for k in 3:
		var ph := fmod(t * 2.0 + k * 0.33, 1.0)
		ci.draw_circle(p + Vector2(-f * (s * 0.9 + ph * 30.0), -s * 0.3 - ph * 6.0), 4.0 + ph * 7.0, Color(0.85, 0.88, 0.95, (1.0 - ph) * 0.5))

static func gnome_gold(ci: CanvasItem, p: Vector2, t: float) -> void:
	shadow(ci, p, 12.0, 3.5)
	ci.draw_circle(p + Vector2(0, -26), 30.0 + sin(t * 4.0) * 2.0, Color(1.0, 0.85, 0.3, 0.18))
	ci.draw_rect(Rect2(p.x - 9, p.y - 20, 18, 17), Color(0.2, 0.42, 0.72))
	Gnome.draw_face(ci, p + Vector2(0, -28), 9.0, 0, t)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -34), p + Vector2(10, -34), p + Vector2(2, -58)]), Color(1.0, 0.8, 0.2))
	ci.draw_circle(p + Vector2(2, -58), 3.0, SNOW)

static func ramp(ci: CanvasItem, p: Vector2, w: float, t: float) -> void:
	shadow(ci, p + Vector2(0, 6), w * 0.6, 14)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.5, 0), p + Vector2(w * 0.5, 0), p + Vector2(w * 0.38, -26), p + Vector2(-w * 0.38, -26)]), Color(0.86, 0.91, 0.99))
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.38, -26), p + Vector2(w * 0.38, -26), p + Vector2(w * 0.3, -34), p + Vector2(-w * 0.3, -34)]), Color(0.62, 0.42, 0.26))
	ci.draw_polyline(PackedVector2Array([p + Vector2(-w * 0.5, 0), p + Vector2(-w * 0.38, -26), p + Vector2(w * 0.38, -26), p + Vector2(w * 0.5, 0)]), Color(0.45, 0.58, 0.8), 2.5)
	for k in 3:
		var ph := fmod(t * 1.5 + k * 0.33, 1.0)
		var cy := -4.0 - ph * 18.0
		ci.draw_polyline(PackedVector2Array([p + Vector2(-10, cy + 6), p + Vector2(0, cy), p + Vector2(10, cy + 6)]), Color(1.0, 0.75, 0.2, 1.0 - ph), 3.0)

static func patch(ci: CanvasItem, kind: String, p: Vector2, rx: float, ry: float, seed_v: float) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var wob := 1.0 + 0.08 * sin(a * 3.0 + seed_v) + 0.05 * sin(a * 5.0 + seed_v * 2.0)
		pts.append(p + Vector2(cos(a) * rx * wob, sin(a) * ry * wob))
	match kind:
		"ice":
			ci.draw_colored_polygon(pts, Color(0.55, 0.80, 0.96, 0.75))
			ci.draw_polyline(pts, Color(0.85, 0.96, 1.0, 0.9), 3.0)
			for k in 4:
				ci.draw_line(p + Vector2(-rx * 0.5 + k * rx * 0.3, -ry * 0.3), p + Vector2(-rx * 0.3 + k * rx * 0.3, ry * 0.2), Color(1, 1, 1, 0.45), 3.0)
		"bare":
			ci.draw_colored_polygon(pts, Color(0.40, 0.36, 0.33, 0.92))
			ci.draw_polyline(pts, Color(0.30, 0.27, 0.25), 3.0)
			for k in 7:
				ci.draw_circle(p + Vector2(sin(k * 2.7 + seed_v) * rx * 0.6, cos(k * 3.9 + seed_v) * ry * 0.5), 5.0 + (k % 3) * 2.0, Color(0.52, 0.5, 0.48))
		"drift":
			ci.draw_colored_polygon(pts, Color(1.0, 1.0, 1.0, 0.9))
			ci.draw_polyline(pts, Color(0.74, 0.84, 1.0), 3.0)
			for k in 4:
				ci.draw_arc(p + Vector2((k - 1.5) * rx * 0.4, ry * 0.15), rx * 0.3, PI + 0.4, TAU - 0.4, 10, Color(0.72, 0.82, 0.98), 2.5)

static func gate(ci: CanvasItem, p: Vector2, w: float, done: bool, hit: bool, t: float) -> void:
	var col := Color(0.9, 0.2, 0.25) if not done else (Color(0.3, 0.85, 0.45) if hit else Color(0.5, 0.5, 0.6))
	for sgn: float in [-1.0, 1.0]:
		var x := p.x + sgn * w * 0.5
		shadow(ci, Vector2(x, p.y), 10.0, 3.0)
		ci.draw_line(Vector2(x, p.y), Vector2(x, p.y - 64.0), Color(0.35, 0.25, 0.2), 4.0)
		var fl := sin(t * 6.0 + sgn) * 4.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, p.y - 64.0), Vector2(x + sgn * 28.0 + fl, p.y - 58.0), Vector2(x, p.y - 44.0)]), col)
	ci.draw_line(Vector2(p.x - w * 0.5, p.y - 4.0), Vector2(p.x + w * 0.5, p.y - 4.0), Color(col.r, col.g, col.b, 0.28), 3.0)

static func boost(ci: CanvasItem, p: Vector2, used: bool, t: float) -> void:
	var a := 0.35 if used else 1.0
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-46, 14), p + Vector2(46, 14), p + Vector2(34, -22), p + Vector2(-34, -22)]), Color(0.25, 0.55, 0.95, 0.55 * a))
	for k in 3:
		var ph := fmod(t * 2.0 - k * 0.3, 1.0)
		var y := 10.0 - ph * 30.0
		ci.draw_polyline(PackedVector2Array([p + Vector2(-20, y + 10), p + Vector2(0, y), p + Vector2(20, y + 10)]), Color(1.0, 0.95, 0.5, a * (1.0 - ph)), 5.0)

static func finish(ci: CanvasItem, p: Vector2, t: float) -> void:
	for sgn: float in [-1.0, 1.0]:
		var x := p.x + sgn * 300.0
		ci.draw_rect(Rect2(x - 8, p.y - 190, 16, 190), Color(0.45, 0.3, 0.2))
	ci.draw_rect(Rect2(p.x - 306, p.y - 200, 612, 54), Color(0.80, 0.18, 0.22))
	ci.draw_rect(Rect2(p.x - 306, p.y - 200, 612, 54), Color(1, 1, 1, 0.9), false, 4.0)
	for k in 14:
		ci.draw_rect(Rect2(p.x - 300 + k * 44, p.y - 194 + (k % 2) * 20, 44, 20), Color(1, 1, 1, 0.9) if (k % 2) == 0 else Color(0.1, 0.1, 0.14, 0.9))
	for k in 3:
		cabin(ci, Vector2(p.x - 220 + k * 220, p.y + 160), 60.0, t)

static func bank(ci: CanvasItem, p: Vector2, w: float) -> void:
	var pts := PackedVector2Array()
	for k in 15:
		var a := PI + PI * k / 14.0
		pts.append(p + Vector2(cos(a) * w * 0.5, sin(a) * w * 0.17 * (0.8 + 0.2 * sin(k * 1.7))))
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.52, 4)] + Array(pts) + [p + Vector2(w * 0.52, 4)]), Color(0.99, 1.0, 1.0))
	ci.draw_polyline(pts, Color(0.70, 0.80, 0.96), 2.5, true)
	ci.draw_arc(p + Vector2(0, -2), w * 0.28, PI + 0.3, TAU - 0.3, 10, Color(0.80, 0.88, 0.98), 2.0)

# a thin pulsing ring and a small sign on anything in your path that would stop you dead
static func danger(ci: CanvasItem, p: Vector2, er: float, h: float, t: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 7.0)
	ci.draw_arc(p, er + 12.0, 0.0, TAU, 32, Color(1.0, 0.3, 0.22, 0.22 + 0.30 * pulse), 3.0, true)
	var sy := p.y - h - 20.0
	var tri := PackedVector2Array([Vector2(p.x, sy - 13.0), Vector2(p.x + 12.0, sy + 7.0), Vector2(p.x - 12.0, sy + 7.0)])
	ci.draw_colored_polygon(tri, Color(1.0, 0.82, 0.2, 0.9))
	ci.draw_rect(Rect2(p.x - 1.2, sy - 6.0, 2.4, 7.0), Color(0.5, 0.05, 0.05))

# a chasm across the mountain with one snow bridge. Hit the bridge (or jump from a ramp) or you fall.
static func cliff(ci: CanvasItem, y: float, h: float, xg: float, gw: float, t: float) -> void:
	var x0 := -60.0
	var x1 := 780.0
	var lip := Color(0.97, 0.98, 1.0)
	var rock := Color(0.30, 0.34, 0.44)
	# the drop
	ci.draw_rect(Rect2(x0, y, x1 - x0, h), Color(0.03, 0.05, 0.12))
	for k in 6:
		ci.draw_rect(Rect2(x0, y + h * k / 6.0, x1 - x0, h / 6.0), Color(0.04 + 0.02 * k, 0.07 + 0.025 * k, 0.16 + 0.03 * k, 0.55))
	# rock walls under the near lip and the far lip, jagged
	var top := PackedVector2Array([Vector2(x0, y - 6.0)])
	var bot := PackedVector2Array([Vector2(x0, y + h + 6.0)])
	var xx := x0
	var i := 0
	while xx <= x1:
		top.append(Vector2(xx, y - 6.0 + 7.0 * sin(i * 1.9) + 4.0 * sin(i * 4.1)))
		bot.append(Vector2(xx, y + h + 6.0 - 6.0 * sin(i * 2.3)))
		xx += 22.0
		i += 1
	var top_poly := PackedVector2Array(top)
	top_poly.append(Vector2(x1, y + 26.0))
	top_poly.append(Vector2(x0, y + 26.0))
	ci.draw_colored_polygon(top_poly, rock)
	ci.draw_polyline(top, lip, 5.0, true)
	var bot_poly := PackedVector2Array(bot)
	bot_poly.append(Vector2(x1, y + h - 20.0))
	bot_poly.append(Vector2(x0, y + h - 20.0))
	ci.draw_colored_polygon(bot_poly, rock.darkened(0.2))
	ci.draw_polyline(bot, lip, 5.0, true)
	# the snow bridge
	var bl := xg - gw * 0.5
	ci.draw_colored_polygon(PackedVector2Array([Vector2(bl, y - 14.0), Vector2(bl + gw, y - 14.0), Vector2(bl + gw, y + h + 14.0), Vector2(bl, y + h + 14.0)]), Color(0.93, 0.96, 1.0))
	ci.draw_line(Vector2(bl, y - 14.0), Vector2(bl, y + h + 14.0), Color(0.62, 0.74, 0.94), 4.0)
	ci.draw_line(Vector2(bl + gw, y - 14.0), Vector2(bl + gw, y + h + 14.0), Color(0.62, 0.74, 0.94), 4.0)
	# warning posts along the lip, and arrows to the bridge
	var px := 20.0
	while px < 720.0:
		if px < bl - 20.0 or px > bl + gw + 20.0:
			ci.draw_line(Vector2(px, y - 8.0), Vector2(px, y - 40.0), Color(0.35, 0.25, 0.2), 4.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(px, y - 40.0), Vector2(px + 20.0, y - 34.0 + sin(t * 5.0 + px) * 2.0), Vector2(px, y - 26.0)]), Color(1.0, 0.25, 0.2))
		px += 70.0
	for k in 3:
		var ph := fmod(t * 1.6 + k * 0.33, 1.0)
		var ay := y - 80.0 - ph * 60.0
		ci.draw_polyline(PackedVector2Array([Vector2(xg - 22.0, ay + 14.0), Vector2(xg, ay), Vector2(xg + 22.0, ay + 14.0)]), Color(0.4, 1.0, 0.55, 1.0 - ph), 7.0)
