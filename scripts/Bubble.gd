extends Node2D
# A speech bubble that pops up over Snow Mercy, holds, and fades.
var text := ""
var _font: Font
var _box: StyleBoxFlat
var _size := Vector2.ZERO

func say(t: String, font: Font) -> void:
	text = t
	_font = font
	_box = StyleBoxFlat.new()
	_box.bg_color = Color(1, 1, 1, 0.96)
	_box.border_color = Color(0.45, 0.58, 0.80)
	_box.set_border_width_all(3)
	_box.set_corner_radius_all(16)
	_box.anti_aliasing = true
	_size = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30) + Vector2(36, 22)
	scale = Vector2(0.4, 0.4)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "modulate:a", 1.0, 0.1)
	tw.tween_interval(1.5)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
	queue_redraw()

func _draw() -> void:
	if _box == null:
		return
	var r := Rect2(Vector2(-_size.x * 0.5, -_size.y - 16.0), _size)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -18), Vector2(14, -18), Vector2(8, 0)]), Color(1, 1, 1, 0.96))
	draw_polyline(PackedVector2Array([Vector2(-14, -17), Vector2(8, 0), Vector2(14, -17)]), Color(0.45, 0.58, 0.80), 3.0)
	draw_style_box(_box, r)
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -19), Vector2(11, -19), Vector2(7, -5)]), Color(1, 1, 1, 0.98))
	draw_string(_font, Vector2(r.position.x + 18, r.position.y + _size.y - 14), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.14, 0.18, 0.30))
