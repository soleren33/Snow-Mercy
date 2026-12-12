extends SceneTree
# godot --path . -s tools/make_covers.gd -- src=<dir with f0315.jpg and f0360.jpg> out=<dir> : the three CrazyGames cover images (1920x1080, 800x1200, 800x800)
# from two frames of a recorded autopilot run (tools/record_gameplay.gd). WINDOWED (a headless renderer has no image).
const NAVY := Color(0.04, 0.08, 0.20)
const SKY := Color(0.22, 0.36, 0.66)
var src := ""
var out := ""
var head: FontVariation

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("src="): src = a.substr(4)
		elif a.begins_with("out="): out = a.substr(4)
	head = FontVariation.new()
	head.base_font = load("res://assets/fonts/Grenze-VariableFont_wght.ttf")
	head.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 800}
	var a := Image.load_from_file(src + "/f0315.jpg")
	var b := Image.load_from_file(src + "/f0360.jpg")
	await _make(Vector2i(1920, 1080), a, b, "landscape")
	await _make(Vector2i(800, 1200), a, b, "portrait")
	await _make(Vector2i(800, 800), a, b, "square")
	quit()

func _make(size: Vector2i, a: Image, b: Image, kind: String) -> void:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Control.new()
	c.size = Vector2(size)
	var ta := ImageTexture.create_from_image(a)
	var tb := ImageTexture.create_from_image(b)
	var small := a.duplicate()
	small.resize(40, 72, Image.INTERPOLATE_BILINEAR)   # drawn large and filtered: a soft blur of the same picture
	var tblur := ImageTexture.create_from_image(small)
	c.draw.connect(func(): _draw_cover(c, size, ta, tb, tblur, kind))
	vp.add_child(c)
	root.add_child(vp)
	for i in 4: await process_frame
	vp.get_texture().get_image().save_png(out + "/cover_" + kind + "_" + str(size.x) + "x" + str(size.y) + ".png")
	vp.queue_free()

func _cover_tex(c: Control, tex: Texture2D, rect: Rect2, src_y: float) -> void:
	# draw so the picture COVERS the rect; src_y is where in the picture (in its own pixels) the visible window starts
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var s := maxf(rect.size.x / tw, rect.size.y / th)
	var vis := Vector2(rect.size.x / s, rect.size.y / s)
	var sx := (tw - vis.x) * 0.5
	var sy := clampf(src_y, 0.0, maxf(th - vis.y, 0.0))
	c.draw_texture_rect_region(tex, rect, Rect2(sx, sy, vis.x, vis.y))

func _fit(text: String, px: int, max_w: float) -> int:
	while px > 12 and head.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + float(px) * 0.3 > max_w:
		px -= 2
	return px

func _logo(c: Control, center: Vector2, px: int, sub_px: int, width: float) -> void:
	var outline := Color(0.05, 0.10, 0.26, 0.95)
	px = _fit("SNOW MERCY", px, width)
	sub_px = mini(sub_px, _fit("Snowball of Destruction", sub_px, width))
	var tw := head.get_string_size("SNOW MERCY", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x0 := center.x - tw * 0.5
	var sh := Vector2(0, maxf(px / 14.0, 3.0))
	c.draw_string(head, Vector2(x0, center.y) + sh * 2.0, "SNOW MERCY", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0.02, 0.1, 0.35))
	c.draw_string_outline(head, Vector2(x0, center.y), "SNOW MERCY", HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(px / 8, 4), outline)
	c.draw_string(head, Vector2(x0, center.y), "SNOW MERCY", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1))
	var sw := head.get_string_size("Snowball of Destruction", HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px).x
	var sx := center.x - sw * 0.5
	c.draw_string_outline(head, Vector2(sx, center.y + sub_px * 1.45), "Snowball of Destruction", HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px, maxi(sub_px / 7, 3), outline)
	c.draw_string(head, Vector2(sx, center.y + sub_px * 1.45), "Snowball of Destruction", HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px, Color(1.0, 0.9, 0.55))

func _fade(c: Control, rect: Rect2, top_a: float, bottom_a: float) -> void:
	var t := Color(0.03, 0.06, 0.16, top_a)
	var b := Color(0.03, 0.06, 0.16, bottom_a)
	c.draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), PackedColorArray([t, t, b, b]))

func _frame(c: Control, tex: Texture2D, r: Rect2, rot: float) -> void:
	# a phone-like framed picture, optionally tilted about its centre
	c.draw_set_transform(r.get_center(), rot, Vector2.ONE)
	var local := Rect2(-r.size * 0.5, r.size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(0.78, 0.9, 1.0, 0.95)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(30)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 30
	sb.anti_aliasing = true
	c.draw_style_box(sb, local.grow(6))
	_cover_tex(c, tex, local, 0.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_cover(c: Control, size: Vector2i, ta: Texture2D, tb: Texture2D, tblur: Texture2D, kind: String) -> void:
	var w := float(size.x)
	var h := float(size.y)
	match kind:
		"portrait":
			_cover_tex(c, ta, Rect2(0, 0, w, h), 255.0)
			_fade(c, Rect2(0, h - 360, w, 360), 0.0, 0.9)
			_logo(c, Vector2(w * 0.5, h - 150), 150, 44, w - 70)
		"square":
			_cover_tex(c, ta, Rect2(0, 0, w, h), 285.0)
			_fade(c, Rect2(0, h - 290, w, 290), 0.0, 0.9)
			_logo(c, Vector2(w * 0.5, h - 118), 130, 38, w - 70)
		"landscape":
			# the portrait game cannot fill 16:9: a soft blur of the same frame behind, two framed frames on the right, the name on the left
			c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([NAVY, NAVY, SKY, SKY]))
			# soft light pools behind the name and the frames
			for k in 9:
				var u := float(k) / 8.0
				c.draw_circle(Vector2(180.0 + u * 1500.0, 140.0 + 700.0 * fmod(u * 3.7, 1.0)), 90.0 + 70.0 * fmod(u * 5.3, 1.0), Color(0.75, 0.88, 1.0, 0.07))
			var fw := 540.0
			var fh := 960.0
			_frame(c, tb, Rect2(w - fw - 120.0 + 150.0, 150.0, fw * 0.86, fh * 0.86), 0.12)
			_frame(c, ta, Rect2(w - fw - 230.0, 60.0, fw, fh), -0.05)
			_logo(c, Vector2(520, 520), 190, 58, 900)
