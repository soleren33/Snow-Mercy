extends CanvasLayer
# Level title, snowballs left, Snow Mercy's patience bar (his face changes with it), the wind pennant, retry, and the result card.
const Gnome := preload("res://scripts/Gnome.gd")
signal retry
signal next_level

var gfx: Control
var title: Label
var panel: Control
var panel_title: Label
var panel_sub: Label
var stars_ctl: Control
var next_btn: Button
var balls_left := 0
var balls_total := 0
var gnomes_total := 0
var gnomes_down := 0
var pop_t := 0.0
var pop_expr := 2
var pop_word := "OOF!"
var level_name := ""
var wind := 0.0
var star_count := 0
var star_reveal := 0.0
var _t := 0.0
var _font: Font
var _head: Font

func _ready() -> void:
	layer = 10
	_font = _mk_font("res://assets/fonts/Alegreya-VariableFont_wght.ttf", 700)
	_head = _mk_font("res://assets/fonts/Grenze-VariableFont_wght.ttf", 600)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	gfx = Control.new()
	gfx.set_anchors_preset(Control.PRESET_FULL_RECT)
	gfx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gfx.draw.connect(_draw_gfx)
	root.add_child(gfx)
	title = Label.new()
	title.position = Vector2(30, 22)
	title.add_theme_font_override("font", _head)
	title.add_theme_font_size_override("font_size", 50)
	title.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.1, 0.25, 0.7))
	title.add_theme_constant_override("shadow_offset_y", 3)
	root.add_child(title)
	var rb := Button.new()
	rb.text = "Retry"
	rb.position = Vector2(720 - 190, 24)
	rb.size = Vector2(160, 76)
	rb.pressed.connect(func(): retry.emit())
	root.add_child(rb)
	panel = Control.new()
	panel.visible = false
	root.add_child(panel)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.14, 0.45)
	panel.add_child(dim)
	var card := PanelContainer.new()
	card.position = Vector2(70, 380)
	card.size = Vector2(580, 470)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.14, 0.27, 0.96)
	sb.border_color = Color(0.62, 0.80, 0.97)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(28)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 18
	sb.anti_aliasing = true
	card.add_theme_stylebox_override("panel", sb)
	panel.add_child(card)
	panel_title = Label.new()
	panel_title.position = Vector2(70, 420)
	panel_title.size = Vector2(580, 90)
	panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_title.add_theme_font_override("font", _head)
	panel_title.add_theme_font_size_override("font_size", 66)
	panel_title.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	panel.add_child(panel_title)
	panel_sub = Label.new()
	panel_sub.position = Vector2(70, 520)
	panel_sub.size = Vector2(580, 50)
	panel_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_sub.add_theme_font_override("font", _font)
	panel_sub.add_theme_font_size_override("font_size", 30)
	panel_sub.add_theme_color_override("font_color", Color(0.72, 0.84, 0.98))
	panel.add_child(panel_sub)
	stars_ctl = Control.new()
	stars_ctl.position = Vector2(70, 590)
	stars_ctl.size = Vector2(580, 120)
	stars_ctl.draw.connect(_draw_stars)
	panel.add_child(stars_ctl)
	var again := Button.new()
	again.text = "Again"
	again.position = Vector2(110, 735)
	again.size = Vector2(230, 90)
	again.pressed.connect(func(): retry.emit())
	panel.add_child(again)
	next_btn = Button.new()
	next_btn.text = "Next"
	next_btn.position = Vector2(380, 735)
	next_btn.size = Vector2(230, 90)
	next_btn.pressed.connect(func(): next_level.emit())
	panel.add_child(next_btn)

func _mk_font(path: String, weight: int) -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): weight}
	return f

func _theme() -> Theme:
	var th := Theme.new()
	th.default_font = _font
	th.default_font_size = 34
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(22)
		sb.set_border_width_all(3)
		sb.anti_aliasing = true
		match st:
			"normal":
				sb.bg_color = Color(0.20, 0.40, 0.68)
				sb.border_color = Color(0.70, 0.86, 1.0)
			"hover":
				sb.bg_color = Color(0.27, 0.50, 0.80)
				sb.border_color = Color(0.85, 0.94, 1.0)
			"pressed":
				sb.bg_color = Color(0.14, 0.30, 0.54)
				sb.border_color = Color(0.70, 0.86, 1.0)
		sb.shadow_color = Color(0, 0, 0, 0.3)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		th.set_stylebox(st, "Button", sb)
	th.set_color("font_color", "Button", Color(0.97, 0.99, 1.0))
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_font("font", "Button", _font)
	th.set_font_size("font_size", "Button", 36)
	return th

func _process(delta: float) -> void:
	_t += delta
	pop_t = maxf(0.0, pop_t - delta)
	if panel.visible:
		star_reveal = minf(1.0, star_reveal + delta * 1.6)
		stars_ctl.queue_redraw()
	gfx.queue_redraw()

func set_level(i: int, nm: String = "") -> void:
	title.text = "Level %d" % (i + 1)
	level_name = nm

func set_balls(left: int, total: int) -> void:
	balls_left = left
	balls_total = total

func set_gnomes(down: int, total: int) -> void:
	gnomes_down = down
	gnomes_total = total

func pop_face(e: int, word: String) -> void:
	pop_t = 0.85
	pop_expr = e
	pop_word = word

func hide_result() -> void:
	panel.visible = false

func show_result(win: bool, s: int, sub: String) -> void:
	panel.visible = true
	star_count = s
	star_reveal = 0.0
	next_btn.visible = win
	panel_title.text = "All gnomes down!" if win else "Out of snowballs"
	panel_sub.text = sub

func _star_poly(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		var rr := r if k % 2 == 0 else r * 0.46
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts

func _draw_stars() -> void:
	for k in 3:
		var c := Vector2(145 + k * 145, 62)
		var on := k < star_count
		var u := clampf(star_reveal * 3.0 - k, 0.0, 1.0)
		var r := 50.0 * (0.4 + 0.6 * (1.0 - pow(1.0 - u, 3.0))) if on else 44.0
		stars_ctl.draw_colored_polygon(_star_poly(c, r), Color(1.0, 0.84, 0.28) if on and u > 0.0 else Color(0.22, 0.30, 0.46))
		if on and u > 0.0:
			stars_ctl.draw_polyline(_star_poly(c, r).slice(0) + PackedVector2Array([_star_poly(c, r)[0]]), Color(1.0, 0.96, 0.7), 3.0)

func _draw_gfx() -> void:
	# snowballs left
	for k in balls_total:
		var c := Vector2(48 + k * 44, 128)
		var on := k < balls_left
		gfx.draw_circle(c, 16.0, Color(0.97, 0.98, 1.0) if on else Color(0.3, 0.38, 0.55, 0.55))
		if on:
			gfx.draw_arc(c, 16.0, 0, TAU, 24, Color(0.55, 0.68, 0.88), 3.0, true)
			gfx.draw_circle(c + Vector2(-5, -5), 4.5, Color(1, 1, 1, 0.9))
	# the gnomes: a little hat for each, greyed once he is down
	for k in gnomes_total:
		var c := Vector2(54 + k * 52, 190)
		var off := k < gnomes_down
		var hc := Color(0.35, 0.40, 0.55, 0.6) if off else Color(0.84, 0.20, 0.24)
		gfx.draw_circle(c + Vector2(0, 8), 14.0, Color(0.97, 0.80, 0.68) if not off else Color(0.5, 0.55, 0.68, 0.6))
		gfx.draw_colored_polygon(PackedVector2Array([c + Vector2(-17, 0), c + Vector2(17, 0), c + Vector2(3, -34)]), hc)
		gfx.draw_circle(c + Vector2(3, -34), 4.5, Color(1, 1, 1, 0.5 if off else 1.0))
		gfx.draw_circle(c + Vector2(0, 22), 11.0, Color(1, 1, 1, 0.45 if off else 0.95))
		if off:
			gfx.draw_line(c + Vector2(-12, -10), c + Vector2(12, 28), Color(1, 0.4, 0.35), 4.0)
			gfx.draw_line(c + Vector2(12, -10), c + Vector2(-12, 28), Color(1, 0.4, 0.35), 4.0)
	# the comic close-up that pops in on a big moment
	if pop_t > 0.0:
		var u := 1.0 - pop_t / 0.85
		var sc := (0.5 + 0.5 * (1.0 - pow(1.0 - minf(u * 5.0, 1.0), 3.0))) * (1.0 - maxf(0.0, u - 0.8) * 5.0)
		var pc := Vector2(360, 440)
		gfx.draw_circle(pc, 128.0 * sc, Color(0.05, 0.08, 0.2, 0.55))
		gfx.draw_circle(pc, 116.0 * sc, Color(1.0, 0.94, 0.55))
		Gnome.draw_face(gfx, pc + Vector2(0, -18), 62.0 * sc, pop_expr, _t)
		gfx.draw_string(_head, pc + Vector2(-150, 150) * sc, pop_word, HORIZONTAL_ALIGNMENT_CENTER, 300.0 * sc, int(72.0 * sc), Color(1.0, 0.95, 0.4))
	# the wind pennant
	if absf(wind) > 0.01:
		var base := Vector2(470, 190)
		gfx.draw_line(base, base + Vector2(0, -64), Color(0.85, 0.9, 1.0), 4.0)
		var dir := signf(wind)
		var len := 24.0 + 52.0 * absf(wind)
		var pts := PackedVector2Array()
		for k in 9:
			var u := float(k) / 8.0
			pts.append(base + Vector2(0, -64) + Vector2(dir * len * u, 8.0 * sin(_t * 6.0 - u * 5.0) * u))
		for k in range(8, -1, -1):
			var u := float(k) / 8.0
			pts.append(base + Vector2(0, -64) + Vector2(dir * len * u * 0.96, 22.0 * (1.0 - u * 0.55) + 8.0 * sin(_t * 6.0 - u * 5.0 + 0.5) * u))
		gfx.draw_colored_polygon(pts, Color(0.94, 0.34, 0.30))
