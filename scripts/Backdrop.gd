extends CanvasLayer
# Sky, mountains, snow field (one shader) plus the pines and the far cabin. Themed per level.
const Fx := preload("res://scripts/Fx.gd")
const GROUND_Y := 1120.0
const THEMES := [
	{"name": "dusk", "top": Color(0.16, 0.20, 0.40), "mid": Color(0.40, 0.38, 0.62), "hor": Color(0.82, 0.62, 0.70), "lit": Color(0.92, 0.88, 0.96), "shade": Color(0.50, 0.56, 0.78), "stars": 0.35, "moon": 0.25, "aurora": 0.0, "haze": 0.4, "night": 0.0, "tree": Color(0.16, 0.20, 0.34)},
	{"name": "night", "top": Color(0.03, 0.05, 0.14), "mid": Color(0.07, 0.11, 0.26), "hor": Color(0.20, 0.28, 0.48), "lit": Color(0.56, 0.67, 0.90), "shade": Color(0.20, 0.28, 0.52), "stars": 1.0, "moon": 1.0, "aurora": 0.0, "haze": 0.3, "night": 1.0, "tree": Color(0.05, 0.08, 0.17)},
	{"name": "aurora", "top": Color(0.02, 0.05, 0.13), "mid": Color(0.05, 0.12, 0.25), "hor": Color(0.14, 0.30, 0.42), "lit": Color(0.52, 0.72, 0.86), "shade": Color(0.16, 0.30, 0.50), "stars": 1.0, "moon": 0.5, "aurora": 1.0, "haze": 0.3, "night": 1.0, "tree": Color(0.04, 0.09, 0.16)},
	{"name": "blizzard", "top": Color(0.55, 0.61, 0.69), "mid": Color(0.68, 0.74, 0.80), "hor": Color(0.84, 0.88, 0.92), "lit": Color(0.95, 0.97, 1.0), "shade": Color(0.70, 0.77, 0.88), "stars": 0.0, "moon": 0.0, "aurora": 0.0, "haze": 0.85, "night": 0.0, "tree": Color(0.40, 0.46, 0.58)},
]
var rect: ColorRect
var mat: ShaderMaterial
var trees: Node2D
var _theme := 1
var shift := 0.0
var mound := true

func _ready() -> void:
	layer = -10
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/world.gdshader")
	rect.material = mat
	add_child(rect)
	trees = Node2D.new()
	trees.draw.connect(_draw_scenery)
	add_child(trees)
	get_viewport().size_changed.connect(_resize)
	_resize()
	set_theme(1)

func _resize() -> void:
	var vs := get_viewport().get_visible_rect().size
	shift = maxf(0.0, (vs.y - 1280.0) * 0.5)
	mat.set_shader_parameter("rect_px", vs)
	mat.set_shader_parameter("ground_px", GROUND_Y + shift)
	trees.position = Vector2(0, shift)

func set_theme(i: int) -> void:
	_theme = i
	var t: Dictionary = THEMES[i]
	mat.set_shader_parameter("sky_top", t.top)
	mat.set_shader_parameter("sky_mid", t.mid)
	mat.set_shader_parameter("sky_hor", t.hor)
	mat.set_shader_parameter("snow_lit", t.lit)
	mat.set_shader_parameter("snow_shade", t.shade)
	mat.set_shader_parameter("stars", t.stars)
	mat.set_shader_parameter("moon", t.moon)
	mat.set_shader_parameter("aurora", t.aurora)
	mat.set_shader_parameter("haze", t.haze)
	mat.set_shader_parameter("night", t.night)
	mat.set_shader_parameter("moon_px", Vector2(560.0, 230.0 + shift * 0.4))
	trees.queue_redraw()

func _pine(x: float, base: float, h: float, col: Color, snow: Color) -> void:
	var w := h * 0.46
	for k in 4:
		var u := float(k) / 4.0
		var y0 := base - h * (0.12 + u * 0.78)
		var tw := w * (1.0 - u * 0.62)
		var th := h * 0.30
		trees.draw_colored_polygon(PackedVector2Array([Vector2(x - tw, y0), Vector2(x + tw, y0), Vector2(x, y0 - th)]), col)
		trees.draw_colored_polygon(PackedVector2Array([Vector2(x - tw * 0.7, y0 - th * 0.35), Vector2(x - tw * 0.05, y0 - th * 0.92), Vector2(x - tw * 0.02, y0 - th * 0.92), Vector2(x + tw * 0.35, y0 - th * 0.55)]), snow)
	trees.draw_rect(Rect2(x - 2.5, base - 4.0, 5.0, 8.0), col.darkened(0.3))

func _draw_scenery() -> void:
	var t: Dictionary = THEMES[_theme]
	var tc: Color = t.tree
	var sn: Color = Color(t.lit).lerp(Color.WHITE, 0.25)
	sn.a = 0.55
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var base := GROUND_Y + 6.0
	# far row: small, hazy
	for i in 22:
		var x := rng.randf_range(-10, 730)
		_pine(x, base - 6.0, rng.randf_range(60, 100), tc.lerp(t.hor, 0.45), sn)
	# near row: only at the edges so the fort stays clear
	for i in 9:
		var x := rng.randf_range(-20, 330) if i < 5 else rng.randf_range(690, 760)
		_pine(x, base + 6.0, rng.randf_range(120, 200), tc, sn)
	# a far cabin with a lit window
	var cx := 640.0
	var cy := base - 4.0
	trees.draw_rect(Rect2(cx, cy - 34, 52, 34), tc.lerp(t.hor, 0.2))
	trees.draw_colored_polygon(PackedVector2Array([Vector2(cx - 6, cy - 34), Vector2(cx + 58, cy - 34), Vector2(cx + 26, cy - 58)]), Color(0.86, 0.90, 0.98, 0.9))
	if float(t.night) > 0.5 or _theme == 0:
		trees.draw_rect(Rect2(cx + 18, cy - 24, 14, 12), Color(1.0, 0.78, 0.38))
		trees.draw_circle(Vector2(cx + 25, cy - 18), 34.0, Color(1.0, 0.7, 0.3, 0.10))
	# the snow mound the thrower stands on
	if mound:
		trees.draw_colored_polygon(PackedVector2Array([Vector2(20, GROUND_Y + 4), Vector2(54, 1066), Vector2(110, 1054), Vector2(180, 1062), Vector2(214, GROUND_Y + 4)]), Color(t.lit).lerp(t.shade, 0.15))
		trees.draw_polyline(PackedVector2Array([Vector2(54, 1066), Vector2(110, 1054), Vector2(180, 1062)]), Color(1, 1, 1, 0.55), 3.0)
