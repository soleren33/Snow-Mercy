extends RigidBody2D
# One piece of a fort. Snow breaks easily, ice breaks on a hard hit and is slippery, stone never breaks.
signal broke(block)

const KINDS := {
	"snow":  {"col": Color(0.93, 0.96, 1.0), "edge": Color(0.58, 0.69, 0.86), "dark": Color(0.78, 0.85, 0.95), "fric": 0.9, "bounce": 0.0, "dens": 0.8, "brk": 650.0},
	"ice":   {"col": Color(0.60, 0.83, 0.97), "edge": Color(0.28, 0.52, 0.78), "dark": Color(0.45, 0.70, 0.90), "fric": 0.06, "bounce": 0.12, "dens": 1.0, "brk": 1500.0},
	"stone": {"col": Color(0.47, 0.49, 0.56), "edge": Color(0.20, 0.22, 0.29), "dark": Color(0.36, 0.38, 0.45), "fric": 0.7, "bounce": 0.05, "dens": 2.6, "brk": 1.0e9},
}
static var _styles := {}

var kind := "snow"
var size := Vector2(80, 60)
var _brk := 1.0e9
var _dead := false
var _specks: Array = []
var _crack: Array = []

func setup(k: String, s: Vector2) -> void:
	kind = k
	size = s
	var d: Dictionary = KINDS[k]
	_brk = d.brk
	var shape := RectangleShape2D.new()
	shape.size = s
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = d.fric
	pm.bounce = d.bounce
	physics_material_override = pm
	mass = s.x * s.y * float(d.dens) / 1000.0
	contact_monitor = true
	max_contacts_reported = 6
	linear_damp = 0.15
	angular_damp = 0.6
	can_sleep = true
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in int(s.x * s.y / 260.0):
		_specks.append(Vector3(rng.randf_range(-s.x * 0.45, s.x * 0.45), rng.randf_range(-s.y * 0.42, s.y * 0.42), rng.randf_range(0.8, 2.2)))
	if k == "ice":
		var a := Vector2(rng.randf_range(-s.x * 0.3, s.x * 0.3), -s.y * 0.4)
		_crack = [a, a + Vector2(rng.randf_range(-12, 12), s.y * 0.35), a + Vector2(rng.randf_range(-18, 18), s.y * 0.72)]
	queue_redraw()

func _style() -> StyleBoxFlat:
	if not _styles.has(kind):
		var d: Dictionary = KINDS[kind]
		var sb := StyleBoxFlat.new()
		sb.bg_color = d.col
		sb.border_color = d.edge
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(8)
		sb.anti_aliasing = true
		_styles[kind] = sb
	return _styles[kind]

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _dead or _brk >= 1.0e8:
		return
	for i in state.get_contact_count():
		if state.get_contact_impulse(i).length() > _brk:
			_dead = true
			call_deferred("_shatter")
			return

func _shatter() -> void:
	var col: Color = KINDS[kind].col
	var P := preload("res://scripts/Fx.gd")
	P.puff(get_parent(), global_position, col, 18, 360.0, 1.2, 180.0, Vector2(0, -1), 0.8)
	if kind == "ice":
		P.puff(get_parent(), global_position, Color(0.85, 0.95, 1.0), 10, 420.0, 0.6, 180.0, Vector2(0, -1), 0.6)
	broke.emit(self)
	queue_free()

func _draw() -> void:
	var d: Dictionary = KINDS[kind]
	var r := Rect2(-size / 2.0, size)
	draw_style_box(_style(), r)
	# a darker belly and a lit top give it volume
	draw_rect(Rect2(r.position + Vector2(3, size.y * 0.62), Vector2(size.x - 6, size.y * 0.34)), Color(d.dark.r, d.dark.g, d.dark.b, 0.45))
	draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(size.x - 8, maxf(4.0, size.y * 0.16))), Color(1, 1, 1, 0.38))
	for s in _specks:
		draw_circle(Vector2(s.x, s.y), s.z, Color(d.edge.r, d.edge.g, d.edge.b, 0.22) if kind != "snow" else Color(0.7, 0.8, 0.95, 0.25))
	if kind == "ice":
		draw_colored_polygon(PackedVector2Array([Vector2(-size.x * 0.3, -size.y * 0.45), Vector2(-size.x * 0.12, -size.y * 0.45), Vector2(-size.x * 0.34, size.y * 0.1), Vector2(-size.x * 0.46, size.y * 0.1)]), Color(1, 1, 1, 0.25))
		if _crack.size() > 0:
			draw_polyline(PackedVector2Array(_crack), Color(1, 1, 1, 0.55), 1.6)
	if kind == "stone":
		draw_line(Vector2(-size.x * 0.4, -size.y * 0.1), Vector2(size.x * 0.1, -size.y * 0.25), Color(0.2, 0.22, 0.28, 0.5), 2.0)
	draw_rect(r.grow(-2.0), Color(1, 1, 1, 0.0), false)
