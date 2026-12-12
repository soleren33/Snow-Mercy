extends CanvasLayer
# Snow Mercy's HUD and menus: the title screen (your best run drawn on the mountain), the 3-2-1 countdown, the in-run readouts, pause, how-to-play,
# and the end-of-run summary map. Everything is drawn in code; the buttons are real Buttons.
signal play
signal again
signal menu
signal resume
signal restart
signal toggle_sfx
signal toggle_music
signal toggle_fullscreen
# CrazyGames prohibits custom in-game fullscreen buttons (they can interfere with monetization): the portal build has none, and never fullscreens by itself
var portal_build := OS.has_feature("crazygames")
var _pause_fs: Button
var _pause_menu: Button
signal share
signal share_png(bytes: PackedByteArray)

const Art := preload("res://scripts/Art.gd")
const BUILD := "0.6.8"

var gfx: Control
var title_ui: Control
var pause_ui: Control
var help_ui: Control
var over_ui: Control
var map_title: Control
var map_over: Control
var over_deco: Control
var over_title: Label
var over_sub: Label
var over_stats: Label
var pause_btn: Button
var sfx_btns: Array = []
var icon_btns: Array = []
var _title_icons: Array = []
var _help_steer: Label
var phone := false
var ios := false
var play_main: Label
var play_sub: Label
var share_btn: Button
var music_btns: Array = []
var s := {"m": 0, "bonus": 0, "best": 0, "best_m": 0, "r": 18.0, "r_cap": 96.0, "stuck": 0.0, "combo": 0, "wind": 0.0, "state": "title", "frac": 0.0, "best_frac": 0.0, "gap": 9999.0, "sp": 0.0, "boost": 0.0, "count": 0.0, "runs": 0}
var info := {}
var _t := 0.0
var _font: Font
var _head: Font
var _lines := []
var sfx_on := true
var music_on := true

func _ready() -> void:
	layer = 10
	_font = _mk_font("res://assets/fonts/Alegreya-VariableFont_wght.ttf", 800)
	_head = _mk_font("res://assets/fonts/Grenze-VariableFont_wght.ttf", 600)
	for k in 26:
		_lines.append([randf(), randf(), randf()])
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
	pause_btn = _button("II", Vector2(626, 22), Vector2(72, 72), 34)
	pause_btn.pressed.connect(func(): resume.emit())     # Run decides: pauses during a run
	pause_btn.visible = false
	root.add_child(pause_btn)
	title_ui = _build_title()
	root.add_child(title_ui)
	help_ui = _build_help()
	root.add_child(help_ui)
	pause_ui = _build_pause()
	root.add_child(pause_ui)
	over_ui = _build_over()
	root.add_child(over_ui)
	title_ui.visible = true

func _mk_font(path: String, weight: int) -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): weight}
	return f

func _theme() -> Theme:
	var th := Theme.new()
	th.default_font = _font
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(24)
		sb.set_border_width_all(3)
		sb.anti_aliasing = true
		match st:
			"normal":
				sb.bg_color = Color(0.20, 0.42, 0.72)
				sb.border_color = Color(0.70, 0.86, 1.0)
			"hover":
				sb.bg_color = Color(0.28, 0.52, 0.82)
				sb.border_color = Color(0.85, 0.94, 1.0)
			"pressed":
				sb.bg_color = Color(0.14, 0.30, 0.54)
				sb.border_color = Color(0.70, 0.86, 1.0)
		sb.shadow_color = Color(0, 0, 0, 0.3)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		th.set_stylebox(st, "Button", sb)
	th.set_color("font_color", "Button", Color(0.97, 0.99, 1.0))
	th.set_font("font", "Button", _font)
	th.set_font_size("font_size", "Button", 40)
	return th

func _button(text: String, pos: Vector2, size: Vector2, fsize: int = 40) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", fsize)
	return b

func _label(text: String, pos: Vector2, size: Vector2, fsize: int, col: Color, head: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", _head if head else _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _card(pos: Vector2, size: Vector2) -> PanelContainer:
	var card := PanelContainer.new()
	card.position = pos
	card.size = size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.25, 0.96)
	sb.border_color = Color(0.62, 0.80, 0.97)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(28)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 20
	sb.anti_aliasing = true
	card.add_theme_stylebox_override("panel", sb)
	return card

func _toggle_pair(pos: Vector2, size: Vector2) -> Array:
	var a := _button("Sound: On", pos, size, 30)
	a.pressed.connect(func(): toggle_sfx.emit())
	var b := _button("Music: On", pos + Vector2(size.x + 20.0, 0), size, 30)
	b.pressed.connect(func(): toggle_music.emit())
	sfx_btns.append(a)
	music_btns.append(b)
	return [a, b]

func _build_title() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# a map control kept (empty) so the title and the end card can share the mountain drawing
	map_title = Control.new()
	map_title.size = Vector2(1, 1)
	map_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(map_title)
	var play_b := _button("", Vector2(130, 940), Vector2(460, 132), 72)
	play_b.pressed.connect(func(): play.emit())
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.95, 0.62, 0.16)
	psb.border_color = Color(1.0, 0.9, 0.55)
	psb.set_border_width_all(4)
	psb.set_corner_radius_all(66)
	psb.anti_aliasing = true
	psb.shadow_color = Color(0, 0, 0, 0.4)
	psb.shadow_size = 10
	psb.shadow_offset = Vector2(0, 5)
	var psb_h := psb.duplicate()
	psb_h.bg_color = Color(1.0, 0.72, 0.26)
	var psb_p := psb.duplicate()
	psb_p.bg_color = Color(0.82, 0.5, 0.1)
	play_b.add_theme_stylebox_override("normal", psb)
	play_b.add_theme_stylebox_override("hover", psb_h)
	play_b.add_theme_stylebox_override("pressed", psb_p)
	play_b.add_theme_color_override("font_color", Color(0.22, 0.10, 0.02))
	play_b.add_theme_color_override("font_hover_color", Color(0.22, 0.10, 0.02))
	play_b.add_theme_color_override("font_pressed_color", Color(0.22, 0.10, 0.02))
	play_main = Label.new()
	play_main.position = Vector2(0, 26)
	play_main.size = Vector2(460, 84)
	play_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play_main.add_theme_font_override("font", _font)
	play_main.add_theme_font_size_override("font_size", 72)
	play_main.add_theme_color_override("font_color", Color(0.22, 0.10, 0.02))
	play_main.text = "PLAY"
	play_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_b.add_child(play_main)
	play_sub = Label.new()
	play_sub.position = Vector2(0, 90)
	play_sub.size = Vector2(460, 30)
	play_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play_sub.add_theme_font_override("font", _font)
	play_sub.add_theme_font_size_override("font_size", 24)
	play_sub.add_theme_color_override("font_color", Color(0.36, 0.18, 0.05))
	play_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_b.add_child(play_sub)
	c.add_child(play_b)
	# four round buttons, each with its word under it (an icon alone is a guess). On a phone the Play button already goes fullscreen, so that one is dropped.
	var kinds := ["help", "sound", "music", "full"]
	var words := {"help": "How to play", "sound": "Sound", "music": "Music", "full": "Full screen"}
	for k in kinds:
		var ib := _icon_button(k, Vector2.ZERO)
		c.add_child(ib)
		var lb := _label(words[k], Vector2.ZERO, Vector2(150, 30), 22, Color(0.86, 0.93, 1.0))
		c.add_child(lb)
		_title_icons.append({"k": k, "b": ib, "l": lb})
	_layout_icons()
	return c

# the portal build: no fullscreen button on the pause card either, and the Main menu button takes its place
func apply_portal_ui() -> void:
	if _pause_fs == null or _pause_menu == null:
		return
	_pause_fs.visible = not portal_build
	_pause_menu.position = Vector2(160, 790) if portal_build else Vector2(160, 886)
	_layout_icons()

func _layout_icons() -> void:
	var vis: Array = []
	for e in _title_icons:
		var show: bool = not ((phone or portal_build) and e.k == "full")
		e.b.visible = show
		e.l.visible = show
		if show:
			vis.append(e)
	for i in vis.size():
		var cx: float = 360.0 + (float(i) - (vis.size() - 1) * 0.5) * 160.0
		vis[i].b.position = Vector2(cx - 42.0, 1132.0)
		vis[i].l.position = Vector2(cx - 75.0, 1222.0)

func _icon_button(kind: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = Vector2(84, 84)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(42)
		sb.set_border_width_all(2)
		sb.anti_aliasing = true
		sb.bg_color = Color(0.06, 0.11, 0.25, 0.7) if st == "normal" else (Color(0.14, 0.22, 0.42, 0.85) if st == "hover" else Color(0.04, 0.08, 0.2, 0.9))
		sb.border_color = Color(0.6, 0.78, 1.0, 0.8)
		b.add_theme_stylebox_override(st, sb)
	match kind:
		"help":
			b.pressed.connect(func(): help_ui.visible = true)
		"sound":
			b.pressed.connect(func(): toggle_sfx.emit())
		"music":
			b.pressed.connect(func(): toggle_music.emit())
		"full":
			b.pressed.connect(func(): toggle_fullscreen.emit())
	b.draw.connect(func(): _draw_icon(b, kind))
	icon_btns.append(b)
	return b

func _draw_icon(b: Button, kind: String) -> void:
	var c := Vector2(42, 42)
	var col := Color(0.95, 0.98, 1.0)
	var off := false
	match kind:
		"help":
			b.draw_string(_head, Vector2(0, 60), "?", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 54, col)
			return
		"sound":
			off = not sfx_on
			b.draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -8), c + Vector2(-8, -8), c + Vector2(4, -19), c + Vector2(4, 19), c + Vector2(-8, 8), c + Vector2(-17, 8)]), col if not off else col.darkened(0.45))
			if not off:
				b.draw_arc(c + Vector2(4, 0), 12.0, -0.9, 0.9, 10, col, 3.0, true)
				b.draw_arc(c + Vector2(4, 0), 21.0, -0.9, 0.9, 12, col, 3.0, true)
		"full":
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					var cn := c + Vector2(sx * 17.0, sy * 17.0)
					b.draw_line(cn, cn - Vector2(sx * 11.0, 0), col, 4.0)
					b.draw_line(cn, cn - Vector2(0, sy * 11.0), col, 4.0)
			return
		"music":
			off = not music_on
			var mc := col if not off else col.darkened(0.45)
			b.draw_circle(c + Vector2(-7, 15), 9.0, mc)
			b.draw_line(c + Vector2(1, 15), c + Vector2(1, -17), mc, 4.0)
			b.draw_polyline(PackedVector2Array([c + Vector2(1, -17), c + Vector2(16, -9), c + Vector2(16, 1)]), mc, 4.0)
	if off:
		b.draw_line(c + Vector2(-22, -22), c + Vector2(22, 22), Color(1.0, 0.35, 0.3), 5.0)

func _primary(b: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.62, 0.16)
	sb.border_color = Color(1.0, 0.9, 0.55)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(b.size.y * 0.5))
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	var hv := sb.duplicate()
	hv.bg_color = Color(1.0, 0.72, 0.26)
	var pr := sb.duplicate()
	pr.bg_color = Color(0.82, 0.5, 0.1)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", pr)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color(0.22, 0.10, 0.02))

func _chipify(b: Button) -> void:

	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(18)
		sb.set_border_width_all(2)
		sb.anti_aliasing = true
		sb.bg_color = Color(0.08, 0.13, 0.28, 0.82) if st == "normal" else (Color(0.14, 0.22, 0.42, 0.9) if st == "hover" else Color(0.05, 0.09, 0.2, 0.9))
		sb.border_color = Color(0.55, 0.72, 0.95, 0.9)
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_font_size_override("font_size", 28)

func _num(v: int) -> String:
	var t := str(absi(v))
	var out := ""
	for i in t.length():
		if i > 0 and (t.length() - i) % 3 == 0:
			out += ","
		out += t[i]
	return ("-" if v < 0 else "") + out

func _build_help() -> Control:
	var c := Control.new()
	c.visible = false
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.14, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(dim)
	c.add_child(_card(Vector2(50, 150), Vector2(620, 960)))
	c.add_child(_label("How to play", Vector2(50, 175), Vector2(620, 90), 68, Color(1, 1, 1), true))
	var lines := [
		"Drag left and right to steer." if phone else "Steer with the mouse, A and D, or the arrow keys.",
		"Roll over people to eat them and grow.",
		"Smash anything smaller than you. Anything bigger stops you, so steer round it.",
		"Outrun the avalanche behind you. At each cliff, find the snow bridge.",
		"Roll through gates and boost pads for bonus points.",
	]
	var y := 290.0
	var first := true
	for ln in lines:
		var l := _label(ln, Vector2(90, y), Vector2(540, 100), 31, Color(0.84, 0.92, 1.0))
		if first:
			_help_steer = l
			first = false
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_child(l)
		y += 78.0 if (l == _help_steer or ln.length() < 40) else 128.0
	var back := _button("Back", Vector2(210, 1010), Vector2(300, 80), 40)
	back.pressed.connect(func(): c.visible = false)
	c.add_child(back)
	return c

func _build_pause() -> Control:
	var c := Control.new()
	c.visible = false
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.14, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(dim)
	c.add_child(_card(Vector2(110, 340), Vector2(500, 690)))
	c.add_child(_label("Paused", Vector2(110, 365), Vector2(500, 90), 70, Color(1, 1, 1), true))
	var res := _button("Resume", Vector2(160, 480), Vector2(400, 96), 46)
	res.pressed.connect(func(): resume.emit())
	_primary(res)
	c.add_child(res)
	var rst := _button("Restart", Vector2(160, 596), Vector2(400, 80), 38)
	rst.pressed.connect(func(): restart.emit())
	c.add_child(rst)
	var pair := _toggle_pair(Vector2(140, 696), Vector2(210, 70))
	c.add_child(pair[0])
	c.add_child(pair[1])
	var fsb := _button("Fullscreen", Vector2(160, 790), Vector2(400, 80), 38)
	fsb.pressed.connect(func(): toggle_fullscreen.emit())
	c.add_child(fsb)
	var mn := _button("Main menu", Vector2(160, 886), Vector2(400, 80), 38)
	mn.pressed.connect(func(): menu.emit())
	c.add_child(mn)
	_pause_fs = fsb
	_pause_menu = mn
	apply_portal_ui()
	return c

const OUTCOMES := {
	"Wedged!": ["WEDGED", "Stopped dead by something bigger."],
	"Buried!": ["BURIED", "The avalanche got you."],
	"Fell off a cliff!": ["FELL", "Missed the snow bridge."],
	"Melted away": ["MELTED", "Bare ground ate you alive."],
	"You made it!": ["MADE IT", "You reached the village."],
}
const COSTS := {"hikers": 1800, "skiers": 3200, "gnomes": 900, "trees": 250, "rocks": 600, "cabins": 18000, "sleds": 7500}
const LABELS := {"other": "Everything else", "hikers": "Hikers flattened", "skiers": "Skiers absorbed", "gnomes": "Gnomes collected", "trees": "Trees uprooted", "rocks": "Boulders pulverised", "cabins": "Cabins demolished", "sleds": "Snowmobiles crushed"}

func _build_over() -> Control:
	var c := Control.new()
	c.visible = false
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_deco = Control.new()
	over_deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_deco.draw.connect(_draw_over_deco)
	c.add_child(over_deco)
	over_title = _label("", Vector2(48, 114), Vector2(624, 96), 84, Color(1, 1, 1), true)
	c.add_child(over_title)
	over_sub = _label("", Vector2(48, 212), Vector2(624, 36), 28, Color(1.0, 0.95, 0.78))
	c.add_child(over_sub)
	map_over = Control.new()
	map_over.position = Vector2(60, 376)
	map_over.size = Vector2(600, 236)
	map_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_over.draw.connect(func(): _draw_map(map_over, info))
	c.add_child(map_over)
	var again_b := _button("Roll again", Vector2(130, 984), Vector2(460, 96), 46)
	again_b.pressed.connect(func(): again.emit())
	_primary(again_b)
	c.add_child(again_b)
	var menu_b := _button("Main menu", Vector2(70, 1098), Vector2(270, 58), 28)
	menu_b.pressed.connect(func(): menu.emit())
	_chipify(menu_b)
	c.add_child(menu_b)
	share_btn = _button("Share result", Vector2(380, 1098), Vector2(270, 58), 28)
	share_btn.pressed.connect(func(): share.emit())
	_chipify(share_btn)
	c.add_child(share_btn)
	return c

# the damage report: what you did on the way down, itemised on a bit of paper
func _damage_rows() -> Array:
	var rows: Array = []
	var kills: Dictionary = info.get("kills", {})
	for k in COSTS:
		var n := int(kills.get(k, 0))
		if n > 0:
			rows.append([k, n, n * int(COSTS[k])])
	rows.sort_custom(func(a, b): return a[2] > b[2])
	return rows

# the rows that FIT on a report (5): with more kinds of damage than that, the smallest are folded into one "Everything else" line, so nothing is dropped
# and the total always matches what is listed (it used to show only the top five while the total counted all seven)
func _report_rows() -> Array:
	var rows := _damage_rows()
	if rows.size() <= 5:
		return rows
	var top := rows.slice(0, 4)
	var n := 0
	var cost := 0
	for i in range(4, rows.size()):
		n += int(rows[i][1])
		cost += int(rows[i][2])
	top.append(["other", n, cost])
	return top

func _damage_total() -> int:
	var tot := 0
	var kills: Dictionary = info.get("kills", {})
	for k in COSTS:
		tot += int(kills.get(k, 0)) * int(COSTS[k])
	return tot

func _draw_over_deco() -> void:
	if info.is_empty():
		return
	var d := over_deco
	var win := bool(info.won)
	var col := Color(0.28, 0.62, 0.40) if win else Color(0.74, 0.25, 0.22)
	# the card
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.07, 0.11, 0.24, 0.96)
	cb.border_color = Color(0.55, 0.72, 0.95)
	cb.set_border_width_all(3)
	cb.set_corner_radius_all(26)
	cb.shadow_color = Color(0, 0, 0, 0.45)
	cb.shadow_size = 18
	cb.anti_aliasing = true
	d.draw_style_box(cb, Rect2(24, 84, 672, 1096))
	# the outcome
	var rb := StyleBoxFlat.new()
	rb.bg_color = col.darkened(0.35)
	rb.border_color = col.lightened(0.25)
	rb.set_border_width_all(3)
	rb.set_corner_radius_all(20)
	rb.anti_aliasing = true
	d.draw_style_box(rb, Rect2(48, 104, 624, 156))
	if bool(info.is_best):
		d.draw_set_transform(Vector2(596, 112), -0.12, Vector2.ONE)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(1.0, 0.82, 0.25)
		bsb.border_color = Color(0.55, 0.38, 0.05)
		bsb.set_border_width_all(3)
		bsb.set_corner_radius_all(14)
		bsb.anti_aliasing = true
		d.draw_style_box(bsb, Rect2(-62, -20, 124, 40))
		d.draw_string(_font, Vector2(-62, 9), "NEW BEST", HORIZONTAL_ALIGNMENT_CENTER, 124.0, 24, Color(0.3, 0.18, 0.0))
		d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# distance and score
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.11, 0.17, 0.34, 0.95)
	tsb.border_color = Color(0.40, 0.55, 0.80)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(16)
	tsb.anti_aliasing = true
	var tiles := [["DISTANCE", "%s m" % _num(int(info.m))], ["SCORE", _num(int(info.score))]]
	for i in 2:
		var x := 48.0 + i * 318.0
		d.draw_style_box(tsb, Rect2(x, 272, 306, 92))
		d.draw_string(_font, Vector2(x, 298), tiles[i][0], HORIZONTAL_ALIGNMENT_CENTER, 306.0, 20, Color(0.62, 0.76, 0.96))
		d.draw_string(_head, Vector2(x, 348), tiles[i][1], HORIZONTAL_ALIGNMENT_CENTER, 306.0, 50, Color(1, 1, 1))
	var pct := int(round(100.0 * float(info.frac)))
	d.draw_string(_font, Vector2(48, 640), "%d%% of the mountain" % pct, HORIZONTAL_ALIGNMENT_CENTER, 624.0, 26, Color(0.85, 0.92, 1.0))
	# the damage report, on paper
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.96, 0.94, 0.87)
	paper.border_color = Color(0.80, 0.75, 0.62)
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(6)
	paper.shadow_color = Color(0, 0, 0, 0.35)
	paper.shadow_size = 8
	paper.anti_aliasing = true
	var ink := Color(0.18, 0.15, 0.12)
	var faint := Color(0.55, 0.50, 0.40)
	d.draw_style_box(paper, Rect2(60, 662, 600, 306))
	d.draw_string(_head, Vector2(84, 706), "DAMAGE REPORT", HORIZONTAL_ALIGNMENT_LEFT, 400.0, 34, ink)
	d.draw_line(Vector2(84, 718), Vector2(636, 718), faint, 2.0)
	var rows := _report_rows()
	var ry := 752.0
	if rows.is_empty():
		d.draw_string(_font, Vector2(84, ry), "Nothing damaged. Suspicious.", HORIZONTAL_ALIGNMENT_LEFT, 520.0, 26, faint)
	var shown := 0
	for row in rows:
		var label: String = LABELS[row[0]]
		var lw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		d.draw_string(_font, Vector2(84, ry), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
		d.draw_dashed_line(Vector2(84 + lw + 10, ry - 7), Vector2(570, ry - 7), faint, 2.0, 5.0)
		d.draw_string(_font, Vector2(540, ry), str(row[1]), HORIZONTAL_ALIGNMENT_RIGHT, 96.0, 28, ink)
		ry += 31.0
		shown += 1
	d.draw_line(Vector2(84, 920), Vector2(636, 920), faint, 2.0)
	d.draw_string(_font, Vector2(84, 902), "Mercy shown", HORIZONTAL_ALIGNMENT_LEFT, 300.0, 24, faint)
	d.draw_string(_font, Vector2(540, 902), "0", HORIZONTAL_ALIGNMENT_RIGHT, 96.0, 24, faint)
	d.draw_string(_head, Vector2(84, 954), "Total damage", HORIZONTAL_ALIGNMENT_LEFT, 300.0, 30, ink)
	d.draw_string(_head, Vector2(400, 954), "$%s" % _num(_damage_total()), HORIZONTAL_ALIGNMENT_RIGHT, 236.0, 36, Color(0.70, 0.12, 0.10))
	# the stamp
	d.draw_set_transform(Vector2(548, 706), -0.2, Vector2.ONE)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.border_color = Color(0.78, 0.15, 0.15, 0.85)
	st.set_border_width_all(4)
	st.set_corner_radius_all(8)
	st.anti_aliasing = true
	d.draw_style_box(st, Rect2(-86, -26, 172, 52))
	d.draw_string(_head, Vector2(-86, 10), "CASE CLOSED" if win else "NO MERCY", HORIZONTAL_ALIGNMENT_CENTER, 172.0, 28, Color(0.78, 0.15, 0.15, 0.9))
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---- state ----
# on a phone the button says what will happen, in plain words
func set_phone(is_phone: bool, is_ios: bool) -> void:
	phone = is_phone
	ios = is_ios
	if is_phone:
		play_main.text = "TAP TO PLAY"
		play_main.add_theme_font_size_override("font_size", 58)
		play_main.position = Vector2(0, 8)
		play_sub.text = "" if portal_build else ("Hold your phone upright" if is_ios else "Opens full screen")
	else:
		play_main.text = "PLAY"
		play_main.add_theme_font_size_override("font_size", 72)
		play_main.position = Vector2(0, 26)
		play_sub.text = ""
	_layout_icons()
	if _help_steer != null:
		_help_steer.text = "Drag left and right to steer." if is_phone else "Steer with the mouse, A and D, or the arrow keys."

func set_stats(d: Dictionary) -> void:

	s = d
	var st := String(d.state)
	if not title_ui.visible == (st == "title"):
		title_ui.visible = st == "title"
		if st != "title":
			help_ui.visible = false
	pause_ui.visible = st == "paused"
	pause_btn.visible = st == "run"
	if st != "over":
		over_ui.visible = false

func set_toggles(sfx: bool, music: bool) -> void:
	sfx_on = sfx
	music_on = music
	for b in sfx_btns:
		b.text = "Sound: " + ("On" if sfx else "Off")
	for b in music_btns:
		b.text = "Music: " + ("On" if music else "Off")
	for ib in icon_btns:
		ib.queue_redraw()

# the damage report as a picture people can post: 1080 x 1350, drawn once off-screen and handed back as a PNG
func request_share() -> void:
	if info.is_empty():
		return
	share_btn.text = "Making image"
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1350)
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var card := Control.new()
	card.size = Vector2(1080, 1350)
	card.draw.connect(func(): _draw_share(card))
	var mp := Control.new()
	mp.position = Vector2(90, 560)
	mp.size = Vector2(900, 300)
	mp.draw.connect(func(): _draw_map(mp, info))
	card.add_child(mp)
	vp.add_child(card)
	add_child(vp)
	await get_tree().process_frame
	await get_tree().process_frame
	var img := vp.get_texture().get_image()
	vp.queue_free()
	share_btn.text = "Share result"
	if img != null:
		share_png.emit(img.save_png_to_buffer())

func _draw_share(c: Control) -> void:
	var win := bool(info.won)
	var col := Color(0.28, 0.62, 0.40) if win else Color(0.74, 0.25, 0.22)
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1080, 0), Vector2(1080, 1350), Vector2(0, 1350)]), PackedColorArray([Color(0.05, 0.09, 0.22), Color(0.05, 0.09, 0.22), Color(0.17, 0.27, 0.54), Color(0.17, 0.27, 0.54)]))
	c.draw_string_outline(_head, Vector2(0, 150), "SNOW MERCY", HORIZONTAL_ALIGNMENT_CENTER, 1080.0, 128, 12, Color(0.08, 0.14, 0.34, 0.9))
	c.draw_string(_head, Vector2(0, 150), "SNOW MERCY", HORIZONTAL_ALIGNMENT_CENTER, 1080.0, 128, Color(1, 1, 1))
	c.draw_string(_head, Vector2(0, 214), "Snowball of Destruction", HORIZONTAL_ALIGNMENT_CENTER, 1080.0, 50, Color(1.0, 0.9, 0.55))
	var rb := StyleBoxFlat.new()
	rb.bg_color = col.darkened(0.35)
	rb.border_color = col.lightened(0.25)
	rb.set_border_width_all(4)
	rb.set_corner_radius_all(26)
	rb.anti_aliasing = true
	c.draw_style_box(rb, Rect2(90, 250, 900, 130))
	var oc: Array = OUTCOMES.get(String(info.reason), [String(info.reason).to_upper(), ""])
	c.draw_string(_head, Vector2(90, 348), oc[0], HORIZONTAL_ALIGNMENT_CENTER, 900.0, 100, Color(1, 1, 1))
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.11, 0.17, 0.34, 0.95)
	tsb.border_color = Color(0.40, 0.55, 0.80)
	tsb.set_border_width_all(3)
	tsb.set_corner_radius_all(22)
	tsb.anti_aliasing = true
	var tiles := [["DISTANCE", "%s m" % _num(int(info.m))], ["SCORE", _num(int(info.score))]]
	for i in 2:
		var x := 90.0 + i * 460.0
		c.draw_style_box(tsb, Rect2(x, 400, 440, 130))
		c.draw_string(_font, Vector2(x, 438), tiles[i][0], HORIZONTAL_ALIGNMENT_CENTER, 440.0, 28, Color(0.62, 0.76, 0.96))
		c.draw_string(_head, Vector2(x, 508), tiles[i][1], HORIZONTAL_ALIGNMENT_CENTER, 440.0, 70, Color(1, 1, 1))
	c.draw_string(_font, Vector2(90, 888), "%d%% of the mountain" % int(round(100.0 * float(info.frac))), HORIZONTAL_ALIGNMENT_CENTER, 900.0, 34, Color(0.85, 0.92, 1.0))
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.96, 0.94, 0.87)
	paper.border_color = Color(0.80, 0.75, 0.62)
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(10)
	paper.anti_aliasing = true
	var ink := Color(0.18, 0.15, 0.12)
	var faint := Color(0.55, 0.50, 0.40)
	c.draw_style_box(paper, Rect2(90, 920, 900, 360))
	c.draw_string(_head, Vector2(126, 982), "DAMAGE REPORT", HORIZONTAL_ALIGNMENT_LEFT, 600.0, 46, ink)
	c.draw_line(Vector2(126, 1000), Vector2(954, 1000), faint, 3.0)
	var rows := _report_rows()
	var ry := 1036.0
	if rows.is_empty():
		c.draw_string(_font, Vector2(126, ry), "Nothing damaged. Suspicious.", HORIZONTAL_ALIGNMENT_LEFT, 780.0, 34, faint)
	var shown := 0
	for row in rows:
		var label: String = LABELS[row[0]]
		var lw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		c.draw_string(_font, Vector2(126, ry), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, ink)
		c.draw_dashed_line(Vector2(126 + lw + 14, ry - 9), Vector2(860, ry - 9), faint, 3.0, 7.0)
		c.draw_string(_font, Vector2(810, ry), str(row[1]), HORIZONTAL_ALIGNMENT_RIGHT, 144.0, 36, ink)
		ry += 34.0
		shown += 1
	c.draw_line(Vector2(126, 1226), Vector2(954, 1226), faint, 3.0)
	c.draw_string(_font, Vector2(126, 1208), "Mercy shown", HORIZONTAL_ALIGNMENT_LEFT, 400.0, 28, faint)
	c.draw_string(_font, Vector2(810, 1208), "0", HORIZONTAL_ALIGNMENT_RIGHT, 144.0, 28, faint)
	c.draw_string(_head, Vector2(126, 1266), "Total damage", HORIZONTAL_ALIGNMENT_LEFT, 460.0, 42, ink)
	c.draw_string(_head, Vector2(520, 1266), "$%s" % _num(_damage_total()), HORIZONTAL_ALIGNMENT_RIGHT, 434.0, 50, Color(0.70, 0.12, 0.10))
	c.draw_set_transform(Vector2(830, 952), -0.2, Vector2.ONE)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.border_color = Color(0.78, 0.15, 0.15, 0.85)
	st.set_border_width_all(5)
	st.set_corner_radius_all(10)
	st.anti_aliasing = true
	c.draw_style_box(st, Rect2(-120, -34, 240, 68))
	c.draw_string(_head, Vector2(-120, 12), "CASE CLOSED" if win else "NO MERCY", HORIZONTAL_ALIGNMENT_CENTER, 240.0, 34, Color(0.78, 0.15, 0.15, 0.9))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	c.draw_string(_font, Vector2(0, 1326), "Can you do worse?", HORIZONTAL_ALIGNMENT_CENTER, 1080.0, 36, Color(0.85, 0.92, 1.0))

func show_over(d: Dictionary) -> void:

	info = d
	over_ui.visible = true
	var oc: Array = OUTCOMES.get(String(d.reason), [String(d.reason).to_upper(), ""])
	over_title.text = oc[0]
	over_sub.text = oc[1]
	map_over.queue_redraw()
	over_deco.queue_redraw()

func _title_info() -> Dictionary:
	return {"frac": float(s.best_frac), "best_frac": 0.0, "events": [], "r": 30.0, "won": true}

func _process(delta: float) -> void:
	_t += delta
	gfx.queue_redraw()
	if title_ui.visible:
		map_title.queue_redraw()

func _txt(font: Font, str_: String, pos: Vector2, size: int, col: Color, w: float = -1.0) -> void:
	var al := HORIZONTAL_ALIGNMENT_CENTER if w > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	gfx.draw_string_outline(font, pos, str_, al, w, size, 6, Color(0.08, 0.14, 0.34, 0.85))
	gfx.draw_string(font, pos, str_, al, w, size, col)

# ---- the mountain: the same profile every run, so a run is a line down a place you come to know ----
static func ridge(u: float) -> float:
	var h := lerpf(0.10, 0.80, pow(u, 1.12))
	h += 0.055 * sin(u * 21.0 + 1.0) + 0.035 * sin(u * 47.0 + 2.0) + 0.02 * sin(u * 91.0)
	h -= 0.12 * exp(-pow((u - 0.06) * 14.0, 2.0))
	return clampf(h, 0.04, 0.9)

static func biome(u: float) -> Color:
	var dm := u * 4000.0
	var night := smoothstep(1200.0, 2200.0, dm)
	var dusk := smoothstep(400.0, 1200.0, dm) * (1.0 - night)
	var c := Color(0.78, 0.86, 0.98).lerp(Color(0.80, 0.62, 0.84), dusk).lerp(Color(0.26, 0.36, 0.62), night)
	return c.lerp(Color(0.62, 0.68, 0.76), smoothstep(2400.0, 3600.0, dm) * 0.7)

func _draw_map(m: Control, inf: Dictionary) -> void:
	var w := m.size.x
	var h := m.size.y
	# v0.5.3: the end card's map is a rounded plate with its own legend band underneath, so the key can never sit on the terrain or be cut by its edge,
	# and the start flag has room above the ridge instead of being clipped by the top of the box
	var legend_h := 38.0 if m == map_over else 0.0
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.09, 0.13, 0.27)
	plate.set_corner_radius_all(14)
	plate.border_color = Color(0.36, 0.50, 0.80, 0.85)
	plate.set_border_width_all(2)
	m.draw_style_box(plate, Rect2(0, 0, w, h))
	var th := h - legend_h
	var x_pad := 22.0
	var span := w - x_pad * 2.0
	var top_pad := 50.0 if legend_h > 0.0 else 20.0
	var body_h := th - top_pad - 16.0 if legend_h > 0.0 else h - 60.0
	var n := 120
	var pts: Array = []
	for i in n + 1:
		var u := float(i) / n
		pts.append(Vector2(x_pad + span * u, top_pad + body_h * ridge(u)))
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		# each column overlaps the next by a pixel: on a big monitor the window scale is not a whole number and the shared edges showed as faint vertical lines (the "fuzzy" look)
		m.draw_colored_polygon(PackedVector2Array([a, b + Vector2(1.0, 0.0), Vector2(b.x + 1.0, th - 6.0), Vector2(a.x, th - 6.0)]), biome((float(i) + 0.5) / n).darkened(0.05))
	m.draw_polyline(PackedVector2Array(pts), Color(0.97, 0.98, 1.0), 4.0, true)
	for i in 22:
		var u2 := 0.04 + 0.92 * float(i) / 22.0
		var base: Vector2 = pts[int(u2 * n)] + Vector2(0, 30.0 + 22.0 * fmod(i * 0.37, 1.0))
		base.y = minf(base.y, th - 9.0)   # keep every tree inside the terrain, above the legend band
		m.draw_colored_polygon(PackedVector2Array([base + Vector2(-8, 0), base + Vector2(8, 0), base + Vector2(0, -20)]), Color(0.10, 0.25, 0.26, 0.8))
	var top_p: Vector2 = pts[0]
	m.draw_line(top_p, top_p + Vector2(0, -30), Color(0.9, 0.9, 1.0), 3.0)
	m.draw_colored_polygon(PackedVector2Array([top_p + Vector2(0, -30), top_p + Vector2(18, -24), top_p + Vector2(0, -18)]), Color(0.94, 0.34, 0.30))
	var end_p: Vector2 = pts[n]
	for k in 3:
		var hx := end_p.x - 44.0 + k * 22.0
		m.draw_rect(Rect2(hx - 8, end_p.y - 14, 16, 14), Color(0.55, 0.36, 0.24))
		m.draw_colored_polygon(PackedVector2Array([Vector2(hx - 11, end_p.y - 14), Vector2(hx + 11, end_p.y - 14), Vector2(hx, end_p.y - 26)]), Color(0.9, 0.92, 1.0))
	if inf.is_empty():
		return
	var frac := float(inf.frac)
	var bf := float(inf.best_frac)
	if bf > frac + 0.002:
		var bp: Vector2 = pts[int(bf * n)]
		m.draw_line(bp, bp + Vector2(0, -34), Color(1.0, 0.86, 0.3), 3.0)
		m.draw_colored_polygon(PackedVector2Array([bp + Vector2(0, -34), bp + Vector2(22, -27), bp + Vector2(0, -20)]), Color(1.0, 0.86, 0.3))
		m.draw_string(_font, bp + Vector2(-30, -42), "BEST", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 20, Color(1.0, 0.9, 0.5))
	if frac > 0.002:
		var path := PackedVector2Array()
		var steps := int(maxf(2.0, frac * n))
		for i in steps + 1:
			var uu := frac * float(i) / steps
			path.append(pts[int(uu * n)].lerp(pts[mini(int(uu * n) + 1, n)], fmod(uu * n, 1.0)) + Vector2(0, -3))
		m.draw_polyline(path, Color(0.2, 0.1, 0.05), 11.0, true)
		m.draw_polyline(path, Color(1.0, 0.82, 0.28), 7.0, true)
	for ev in inf.events:
		var uf := float(ev.f)
		var ep: Vector2 = pts[int(uf * n)].lerp(pts[mini(int(uf * n) + 1, n)], fmod(uf * n, 1.0)) + Vector2(0, -3)
		match String(ev.k):
			"crash":
				m.draw_circle(ep, 7.0, Color(0.12, 0.05, 0.05))
				m.draw_circle(ep, 5.0, Color(1.0, 0.3, 0.25))
			"ramp":
				m.draw_colored_polygon(PackedVector2Array([ep + Vector2(-6, 5), ep + Vector2(6, 5), ep + Vector2(0, -7)]), Color(0.5, 0.9, 1.0))
			"gnome":
				m.draw_circle(ep, 5.0, Color(1.0, 0.85, 0.2))
			"gate":
				m.draw_rect(Rect2(ep.x - 3, ep.y - 9, 6, 12), Color(0.35, 0.9, 0.5))
			"smash":
				m.draw_circle(ep, 3.5, Color(1, 1, 1))
	if frac > 0.002:
		var ip: Vector2 = pts[int(frac * n)].lerp(pts[mini(int(frac * n) + 1, n)], fmod(frac * n, 1.0)) + Vector2(0, -3)
		var rad := clampf(7.0 + float(inf.r) * 0.18, 8.0, 24.0)
		m.draw_circle(ip + Vector2(2, 3), rad, Color(0, 0, 0, 0.35))
		m.draw_circle(ip, rad, Color(0.95, 0.98, 1.0))
		m.draw_arc(ip, rad, 0, TAU, 24, Color(0.4, 0.55, 0.8), 3.0, true)
		if not bool(inf.won):
			m.draw_line(ip + Vector2(-9, -9), ip + Vector2(9, 9), Color(1.0, 0.25, 0.2), 5.0)
			m.draw_line(ip + Vector2(9, -9), ip + Vector2(-9, 9), Color(1.0, 0.25, 0.2), 5.0)
	if m == map_over:
		# the key lives in its own band under the terrain, laid out from the real text widths and centred
		m.draw_line(Vector2(14, th), Vector2(w - 14, th), Color(0.36, 0.50, 0.80, 0.45), 1.5)
		var items := [["wedged", "dot", Color(1.0, 0.3, 0.25)], ["gnome", "dot", Color(1.0, 0.85, 0.2)], ["jump", "tri", Color(0.5, 0.9, 1.0)], ["gate", "bar", Color(0.35, 0.9, 0.5)]]
		var widths: Array = []
		var total := 0.0
		for it in items:
			var tw := _font.get_string_size(String(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			widths.append(tw)
			total += 14.0 + 8.0 + tw
		total += 28.0 * float(items.size() - 1)
		var lx := (w - total) * 0.5
		var ly := th + legend_h * 0.5
		for k in items.size():
			var it2: Array = items[k]
			var col: Color = it2[2]
			var cx := lx + 7.0
			match String(it2[1]):
				"dot": m.draw_circle(Vector2(cx, ly), 6.0, col)
				"tri": m.draw_colored_polygon(PackedVector2Array([Vector2(cx - 7, ly + 6), Vector2(cx + 7, ly + 6), Vector2(cx, ly - 7)]), col)
				"bar": m.draw_rect(Rect2(cx - 3.5, ly - 8, 7, 15), col)
			m.draw_string(_font, Vector2(lx + 22.0, ly + 7.0), String(it2[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.88, 0.93, 1.0))
			lx += 22.0 + float(widths[k]) + 28.0

func _menu_person(xx: float, yy: float, side: float, i: int, jacket: Color) -> void:
	for k in 4:
		var f := float(k) / 3.0
		gfx.draw_circle(Vector2(xx - side * (12.0 + k * 16.0), yy - 3.0 - k * 4.0 - 2.0 * sin(_t * 12.0 + i + k)), 4.0 + 3.5 * f, Color(0.92, 0.97, 1.0, 0.55 - 0.45 * f))
	Art.person(gfx, Vector2(xx, yy), _t * 1.6 + i, jacket, side > 0.0, i % 4 == 3, 2.3, true)

func _draw_rotate_hint() -> void:
	# a phone turning from sideways to upright, so nobody has to read anything to understand it
	var c := Vector2(360, 600)
	var cyc := fmod(_t, 3.6)
	var u := clampf((cyc - 0.9) / 1.3, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var ang := lerpf(PI * 0.5, 0.0, u)
	gfx.draw_circle(c, 150.0, Color(0.02, 0.05, 0.14, 0.66))
	gfx.draw_set_transform(c, ang, Vector2.ONE)
	var body := StyleBoxFlat.new()
	body.bg_color = Color(0.93, 0.96, 1.0)
	body.set_corner_radius_all(16)
	body.anti_aliasing = true
	gfx.draw_style_box(body, Rect2(-46, -80, 92, 160))
	var scr := StyleBoxFlat.new()
	scr.bg_color = Color(0.12, 0.2, 0.45)
	scr.set_corner_radius_all(8)
	scr.anti_aliasing = true
	gfx.draw_style_box(scr, Rect2(-38, -68, 76, 136))
	gfx.draw_circle(Vector2(0, 10), 16.0, Color(0.9, 0.95, 1.0))
	gfx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	gfx.draw_arc(c, 120.0, -PI * 0.15, PI * 0.35, 20, Color(1.0, 0.9, 0.55), 8.0, true)
	var tip := c + Vector2.from_angle(PI * 0.35) * 120.0
	gfx.draw_colored_polygon(PackedVector2Array([tip + Vector2(-16, -8), tip + Vector2(14, 8), tip + Vector2(-8, 22)]), Color(1.0, 0.9, 0.55))
	_txt(_head, "Turn your phone upright", Vector2(0, 800), 46, Color(1, 1, 1), 720.0)

func _draw_gfx() -> void:

	var st := String(s.state)
	if st == "title":
		var pulse := 0.5 + 0.5 * sin(_t * 2.4)
		var nav := Color(0.02, 0.05, 0.14)
		# soft shade top and bottom so the logo and the buttons read over the moving mountain
		gfx.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(720, 0), Vector2(720, 520), Vector2(0, 520)]), PackedColorArray([Color(nav, 0.82), Color(nav, 0.82), Color(nav, 0.0), Color(nav, 0.0)]))
		gfx.draw_polygon(PackedVector2Array([Vector2(0, 760), Vector2(720, 760), Vector2(720, 1290), Vector2(0, 1290)]), PackedColorArray([Color(nav, 0.0), Color(nav, 0.0), Color(nav, 0.9), Color(nav, 0.9)]))
		var tfs := 150
		var tw := _head.get_string_size("SNOW MERCY", HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x
		if tw > 640.0:
			tfs = int(float(tfs) * 640.0 / tw)
		gfx.draw_string_outline(_head, Vector2(0, 218), "SNOW MERCY", HORIZONTAL_ALIGNMENT_CENTER, 720.0, tfs, 14, Color(0.55, 0.82, 1.0, 0.22))
		_txt(_head, "SNOW MERCY", Vector2(0, 218), tfs, Color(1, 1, 1), 720.0)
		# the slogan, with room around it
		_txt(_head, "Snowball of Destruction", Vector2(0, 292), 48, Color(1.0, 0.9, 0.55), 720.0)
		if int(s.best) > 0:
			_txt(_font, "Best %s      Furthest %s m" % [_num(int(s.best)), _num(int(s.best_m))], Vector2(0, 1108), 30, Color(1.0, 0.9, 0.55), 720.0)
		# what to do, right above the button: the controls, or (phone held sideways) how to turn it
		var sideways := bool(s.get("land", false))
		if sideways:
			_draw_rotate_hint()
		# two short lines at a readable size (the one long line was ~17 px on a phone): the controls, then the goal
		var l1 := "Turn your phone upright" if sideways else "Drag to steer. Eat people to grow."
		var l2 := "then tap PLAY" if sideways else "Outrun the avalanche."
		var hcol := Color(1.0, 0.9, 0.55) if sideways else Color(0.96, 0.98, 1.0)
		var hfs := 34
		var hw := maxf(_font.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1, hfs).x, _font.get_string_size(l2, HORIZONTAL_ALIGNMENT_LEFT, -1, hfs).x)
		if hw > 600.0:
			hfs = int(float(hfs) * 600.0 / hw)
			hw = 600.0
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(0.02, 0.05, 0.14, 0.62)
		pill.set_corner_radius_all(30)
		pill.anti_aliasing = true
		gfx.draw_style_box(pill, Rect2(360.0 - hw * 0.5 - 30.0, 796.0, hw + 60.0, 116.0))
		_txt(_font, l1, Vector2(0, 842), hfs, hcol, 720.0)
		_txt(_font, l2, Vector2(0, 888), hfs, hcol, 720.0)
		gfx.draw_string(_font, Vector2(0, 1276), "v" + BUILD,
 HORIZONTAL_ALIGNMENT_CENTER, 720.0, 18, Color(1, 1, 1, 0.4))
		gfx.draw_rect(Rect2(140, 948, 440, 116), Color(1.0, 0.7, 0.3, 0.05 + 0.08 * pulse))
		return
	if st == "countdown":
		var c := float(s.count)
		var n: int = ceili(c)
		var frac: float = c - floorf(c)
		var label := "GO!" if n <= 0 else str(n)
		var sc: float = 1.0 + 0.6 * frac
		var fs: int = int((170.0 if n > 0 else 190.0) * sc)
		_txt(_head, label, Vector2(0, 640 + fs * 0.3), fs, Color(1, 1, 1, 0.4 + 0.6 * (1.0 - frac) if n > 0 else 1.0), 720.0)
		return
	if st == "run":
		var sp := float(s.sp)
		var f := clampf((sp - 520.0) / 700.0, 0.0, 1.0)
		if f > 0.02:
			for ln: Array in _lines:
				var x: float = 6.0 + float(ln[0]) * 708.0
				if x > 120.0 and x < 600.0:
					continue
				var y: float = fmod(float(ln[1]) * 1280.0 + _t * (700.0 + 900.0 * f) * (0.6 + float(ln[2])), 1500.0) - 100.0
				var ln_len: float = (30.0 + 90.0 * f) * (0.5 + float(ln[2]))
				gfx.draw_line(Vector2(x, y), Vector2(x, y + ln_len), Color(1, 1, 1, 0.16 * f + 0.04), 3.0)
	if st == "run" or st == "paused":
		_txt(_head, "%d m" % int(s.m), Vector2(0, 92), 84, Color(1, 1, 1), 720.0)
		_txt(_font, "+%d" % int(s.bonus), Vector2(0, 138), 38, Color(1.0, 0.86, 0.3), 720.0)
		var fr := clampf((float(s.r) - 18.0) / (float(s.r_cap) - 18.0), 0.0, 1.0)
		var c2 := Vector2(70, 100)
		gfx.draw_circle(c2, 40.0, Color(0.05, 0.1, 0.25, 0.55))
		gfx.draw_arc(c2, 36.0, -PI * 0.5, -PI * 0.5 + TAU * fr, 40, Color(0.55, 0.85, 1.0).lerp(Color(1.0, 0.8, 0.3), fr), 7.0, true)
		gfx.draw_circle(c2, 9.0 + 20.0 * fr, Color(0.95, 0.98, 1.0))
		var bx0 := 160.0
		var bw := 400.0
		var by := 164.0
		gfx.draw_rect(Rect2(bx0, by, bw, 10), Color(0.05, 0.1, 0.25, 0.6))
		gfx.draw_rect(Rect2(bx0, by, bw * float(s.frac), 10), Color(1.0, 0.85, 0.3))
		if float(s.best_frac) > 0.01:
			gfx.draw_rect(Rect2(bx0 + bw * float(s.best_frac) - 2.0, by - 6.0, 4.0, 22.0), Color(1, 1, 1, 0.8))
		gfx.draw_circle(Vector2(bx0 + bw * float(s.frac), by + 5.0), 9.0, Color(0.97, 0.99, 1.0))
		gfx.draw_colored_polygon(PackedVector2Array([Vector2(bx0 + bw + 6.0, by + 14.0), Vector2(bx0 + bw + 22.0, by + 14.0), Vector2(bx0 + bw + 14.0, by - 6.0)]), Color(0.9, 0.92, 1.0))
		if int(s.combo) > 2:
			_txt(_head, "x%d combo" % int(s.combo), Vector2(0, 232), 44, Color(1.0, 0.9, 0.4), 720.0)
		if float(s.boost) > 0.0:
			_txt(_head, "BOOST", Vector2(0, 280), 50, Color(1.0, 0.85, 0.3, 0.7 + 0.3 * sin(_t * 18.0)), 720.0)
		var gap := float(s.gap)
		if gap < 900.0 and st == "run":
			var danger := clampf(1.0 - gap / 900.0, 0.0, 1.0)
			var a := 0.55 + 0.45 * sin(_t * (8.0 + 14.0 * danger))
			gfx.draw_rect(Rect2(160, 1226, 400, 14), Color(0.05, 0.1, 0.25, 0.6))
			gfx.draw_rect(Rect2(160, 1226, 400.0 * danger, 14), Color(1.0, 0.4, 0.3))
		var wv := float(s.wind)
		if absf(wv) > 0.03:
			var base := Vector2(560, 84)
			gfx.draw_line(base, base + Vector2(0, -50), Color(0.85, 0.9, 1.0), 4.0)
			var dir := signf(wv)
			var wl := 16.0 + 50.0 * minf(absf(wv) * 1.6, 1.0)
			var pts := PackedVector2Array()
			for k in 9:
				var u := float(k) / 8.0
				pts.append(base + Vector2(0, -50) + Vector2(dir * wl * u, 6.0 * sin(_t * 6.0 - u * 5.0) * u))
			for k in range(8, -1, -1):
				var u2 := float(k) / 8.0
				pts.append(base + Vector2(0, -50) + Vector2(dir * wl * u2 * 0.96, 18.0 * (1.0 - u2 * 0.55) + 6.0 * sin(_t * 6.0 - u2 * 5.0 + 0.5) * u2))
			gfx.draw_colored_polygon(pts, Color(0.94, 0.34, 0.30))
