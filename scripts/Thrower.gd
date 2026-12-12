extends Node2D
# The kid with the snowballs. Origin = feet. `hand` is local; Main drags it back while aiming and whips it forward on release.
var hand := Vector2(20, -62)
var holding := true
var lean := 0.0
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var coat := Color(0.74, 0.22, 0.24)
	var coat_d := Color(0.52, 0.14, 0.18)
	var skin := Color(0.97, 0.80, 0.68)
	var wool := Color(0.18, 0.40, 0.62)
	draw_set_transform(Vector2.ZERO, lean, Vector2.ONE)
	# shadow
	draw_circle(Vector2(0, 2), 26.0, Color(0.2, 0.28, 0.5, 0.30))
	# legs + boots
	draw_rect(Rect2(-11, -28, 9, 26), Color(0.20, 0.22, 0.34))
	draw_rect(Rect2(3, -28, 9, 26), Color(0.20, 0.22, 0.34))
	draw_rect(Rect2(-15, -7, 15, 9), Color(0.14, 0.10, 0.10))
	draw_rect(Rect2(0, -7, 16, 9), Color(0.14, 0.10, 0.10))
	# coat
	draw_colored_polygon(PackedVector2Array([Vector2(-19, -28), Vector2(19, -28), Vector2(17, -74), Vector2(-17, -74)]), coat)
	draw_colored_polygon(PackedVector2Array([Vector2(-19, -28), Vector2(-5, -28), Vector2(-5, -74), Vector2(-17, -74)]), coat_d)
	draw_line(Vector2(0, -30), Vector2(0, -72), Color(0.95, 0.85, 0.5), 2.0)
	for k in 3:
		draw_circle(Vector2(5, -40 - k * 12), 2.2, Color(0.95, 0.85, 0.5))
	# scarf
	draw_rect(Rect2(-17, -78, 34, 10), Color(0.95, 0.80, 0.25))
	draw_rect(Rect2(-17, -74, 34, 3), Color(0.85, 0.62, 0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -70), Vector2(-24, -62 + sin(_t * 4.0) * 2.0), Vector2(-26, -50), Vector2(-16, -56)]), Color(0.95, 0.80, 0.25))
	# head
	draw_circle(Vector2(1, -92), 20.0, skin)
	draw_circle(Vector2(12, -88), 4.0, Color(1.0, 0.62, 0.60, 0.7))
	draw_circle(Vector2(9, -94), 2.4, Color(0.1, 0.1, 0.15))
	var pull := clampf((hand - Vector2(20, -62)).length() / 80.0, 0.0, 1.0)
	draw_line(Vector2(5, -86), Vector2(15, -86 - pull * 2.0 * 0.0), Color(0.55, 0.2, 0.2), 2.2)
	draw_line(Vector2(5, -100 + pull * 2.0), Vector2(14, -101 + pull * 3.0), Color(0.35, 0.2, 0.12), 2.0)   # determined brow
	# beanie + pom
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -96), Vector2(22, -96), Vector2(18, -116), Vector2(-16, -116)]), wool)
	draw_rect(Rect2(-21, -102, 44, 8), Color(0.95, 0.95, 1.0))
	for k in 4:
		draw_line(Vector2(-14 + k * 9, -96), Vector2(-12 + k * 8, -115), Color(0.95, 0.95, 1.0, 0.45), 2.0)
	draw_circle(Vector2(0, -121), 8.0, Color(0.95, 0.95, 1.0))
	# the throwing arm: shoulder -> elbow -> mitten
	var sh := Vector2(8, -68)
	var el := (sh + hand) * 0.5 + Vector2(0, 14)
	draw_polyline(PackedVector2Array([sh, el, hand]), coat, 12.0, true)
	draw_polyline(PackedVector2Array([sh, el, hand]), coat_d, 2.0, true)
	draw_circle(hand, 9.0, Color(0.18, 0.40, 0.62))
	draw_circle(hand + Vector2(-2, -2), 5.0, Color(0.26, 0.50, 0.74))
