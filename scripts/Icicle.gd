extends RigidBody2D
# A hanging icicle: frozen in place until anything touches it, then it drops.
signal dropped
var length := 90.0
var _armed := true

func setup(len_px: float) -> void:
	length = len_px
	var cs := CollisionShape2D.new()
	var sh := ConvexPolygonShape2D.new()
	sh.points = PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(0, length)])
	cs.shape = sh
	add_child(cs)
	mass = 4.0
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	freeze = true
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_touched)
	queue_redraw()

func _touched(body: Node) -> void:
	if _armed and body is RigidBody2D:
		release()

func release() -> void:
	if not _armed:
		return
	_armed = false
	freeze = false
	sleeping = false
	dropped.emit()

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(0, length)]), Color(0.70, 0.90, 1.0, 0.95))
	draw_colored_polygon(PackedVector2Array([Vector2(-11, 0), Vector2(-2, 0), Vector2(0, length)]), Color(1, 1, 1, 0.45))
	draw_polyline(PackedVector2Array([Vector2(-11, 0), Vector2(0, length), Vector2(11, 0)]), Color(0.35, 0.62, 0.86), 2.0)
