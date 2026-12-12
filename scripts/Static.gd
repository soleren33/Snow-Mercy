extends StaticBody2D
# Fixed parts of the world: a rock column, a slab (overhang), a hill. Snowy on top; hills and slabs are what a growing snowball rolls on.
var kind := "rock"
var poly := PackedVector2Array()
var size := Vector2.ZERO

func setup_rect(k: String, center: Vector2, s: Vector2) -> void:
	kind = k
	size = s
	position = center
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = s
	cs.shape = sh
	add_child(cs)
	_mat(0.5 if k == "rock" else 0.3)
	queue_redraw()

func setup_poly(points: PackedVector2Array) -> void:
	kind = "hill"
	poly = points
	var cp := CollisionPolygon2D.new()
	cp.polygon = points
	add_child(cp)
	_mat(0.35)
	queue_redraw()

func _mat(f: float) -> void:
	var pm := PhysicsMaterial.new()
	pm.friction = f
	pm.bounce = 0.05
	physics_material_override = pm

func _draw() -> void:
	if kind == "hill":
		draw_colored_polygon(poly, Color(0.90, 0.94, 1.0))
		draw_polyline(poly, Color(0.55, 0.68, 0.88), 3.0)
		var hi := PackedVector2Array()
		for p in poly:
			if p.y < -2.0 or hi.size() > 0:
				hi.append(p + Vector2(0, 5))
		return
	var r := Rect2(-size / 2.0, size)
	var base := Color(0.40, 0.44, 0.54) if kind == "rock" else Color(0.55, 0.78, 0.94)
	draw_rect(r, base)
	draw_rect(Rect2(r.position + Vector2(size.x * 0.55, 0), Vector2(size.x * 0.45, size.y)), base.darkened(0.16))
	draw_rect(r, base.darkened(0.35), false, 3.0)
	# snow lying on top
	var top := r.position.y
	var cap := PackedVector2Array([Vector2(r.position.x - 6, top + 6)])
	var n := int(size.x / 18.0) + 2
	for k in n + 1:
		var x := r.position.x - 6 + (size.x + 12) * k / float(n)
		cap.append(Vector2(x, top - 7 - 5.0 * absf(sin(k * 1.9))))
	cap.append(Vector2(r.position.x + size.x + 6, top + 6))
	draw_colored_polygon(cap, Color(0.96, 0.98, 1.0))
	draw_polyline(cap, Color(0.65, 0.76, 0.92), 2.0)
