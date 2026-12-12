extends RigidBody2D
# The snowball. Thrown hard it is a hammer; skipped or lobbed onto snow it ROLLS and GROWS, and the bigger it gets the harder it bowls.
signal grew
const R0 := 18.0
const R_MAX := 56.0
var r := R0
var on_snow := false
var _shape: CircleShape2D
var _speckle := []
var _puff_t := 0.0

func _init() -> void:
	_shape = CircleShape2D.new()
	_shape.radius = R0
	var cs := CollisionShape2D.new()
	cs.shape = _shape
	add_child(cs)
	mass = 2.5
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	contact_monitor = true
	max_contacts_reported = 6
	linear_damp = 0.32
	var pm := PhysicsMaterial.new()
	pm.friction = 0.55
	pm.bounce = 0.12
	physics_material_override = pm
	z_index = 4
	for k in 7:
		_speckle.append(Vector2.from_angle(randf() * TAU) * randf_range(0.2, 0.75))

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var snow := false
	for i in state.get_contact_count():
		if state.get_contact_collider_object(i) is StaticBody2D and state.get_contact_local_normal(i).y < -0.3:
			snow = true
	on_snow = snow

func _physics_process(delta: float) -> void:
	linear_damp = 0.04 if on_snow else 0.32
	var sp := linear_velocity.length()
	if on_snow and sp > 90.0 and r < R_MAX:
		r = minf(R_MAX, r + delta * (6.0 + 22.0 * minf(sp / 500.0, 1.0)))
		_shape.radius = r
		mass = 2.5 * pow(r / R0, 2.0)
		_puff_t -= delta
		if _puff_t <= 0.0:
			_puff_t = 0.09
			grew.emit()
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, r, Color(0.70, 0.79, 0.92))
	draw_circle(Vector2(-r * 0.10, -r * 0.10), r * 0.90, Color(0.89, 0.94, 1.0))
	draw_circle(Vector2(-r * 0.22, -r * 0.24), r * 0.58, Color(0.99, 1.0, 1.0))
	for s in _speckle:
		draw_circle(s * r, maxf(1.6, r * 0.09), Color(0.62, 0.72, 0.9, 0.85))
	draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(0.42, 0.56, 0.80), 2.5, true)
