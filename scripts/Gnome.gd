extends RigidBody2D
# A grumpy garden gnome. Top-heavy, wobbly, with a big face that reacts to what is physically happening to him:
# smug while he stands, alert as a snowball closes in, pain on a hit, a scream when he tips or falls, dizzy once he is down.
signal pain(big: bool)
signal downed

const W := 720.0
const H := 1280.0
const HATS := [Color(0.80, 0.16, 0.20), Color(0.20, 0.45, 0.80), Color(0.25, 0.64, 0.36), Color(0.88, 0.58, 0.14)]
const COATS := [Color(0.20, 0.42, 0.72), Color(0.78, 0.30, 0.22), Color(0.50, 0.30, 0.65), Color(0.20, 0.50, 0.50)]

var variant := 0
var down := false
var alert := false
var perch_y := 0.0
var wind := 0.0
var hat_on := true
var expr := 0
var squash := 0.0
var _t := 0.0
var _pain_t := 0.0
var _flat_t := 0.0
var _inv := 0.0
var _blink := 0.0
var _next_blink := 2.0
var _wait := 0.0

func _init() -> void:
	var body := RectangleShape2D.new()
	body.size = Vector2(46, 56)
	var cb := CollisionShape2D.new()
	cb.shape = body
	cb.position = Vector2(0, -28)
	add_child(cb)
	var head := CircleShape2D.new()
	head.radius = 23.0
	var ch := CollisionShape2D.new()
	ch.shape = head
	ch.position = Vector2(0, -76)
	add_child(ch)
	var hat := ConvexPolygonShape2D.new()
	hat.points = PackedVector2Array([Vector2(-23, -92), Vector2(23, -92), Vector2(4, -148)])
	var chat := CollisionShape2D.new()
	chat.shape = hat
	add_child(chat)
	mass = 3.2
	var pm := PhysicsMaterial.new()
	pm.friction = 1.1
	pm.bounce = 0.1
	physics_material_override = pm
	contact_monitor = true
	max_contacts_reported = 8
	linear_damp = 0.12
	angular_damp = 1.2
	can_sleep = true
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	z_index = 3
	_t = randf() * 10.0
	_next_blink = randf_range(1.0, 3.5)

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _inv > 0.0 or down:
		return
	var worst := 0.0
	for i in state.get_contact_count():
		worst = maxf(worst, state.get_contact_impulse(i).length())
	if worst > 380.0:
		_inv = 0.3
		call_deferred("_hurt", worst > 1500.0)

func _hurt(big: bool) -> void:
	_pain_t = 0.7
	squash = 1.0
	pain.emit(big)

func _physics_process(delta: float) -> void:
	if down:
		return
	_wait += delta
	var a := wrapf(rotation, -PI, PI)
	_flat_t = _flat_t + delta if absf(a) > 1.2 else 0.0
	var fell := position.y > perch_y + 95.0
	if _wait > 0.6 and (_flat_t > 0.6 or (fell and linear_velocity.length() < 70.0) or position.x < -60.0 or position.x > W + 60.0 or position.y > H + 100.0):
		_go_down()

func _go_down() -> void:
	down = true
	expr = 4
	_lose_hat()
	downed.emit()

func _lose_hat() -> void:
	if not hat_on:
		return
	hat_on = false
	var h := RigidBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := ConvexPolygonShape2D.new()
	sh.points = PackedVector2Array([Vector2(-23, 20), Vector2(23, 20), Vector2(4, -36)])
	cs.shape = sh
	h.add_child(cs)
	h.mass = 0.4
	h.global_position = global_transform * Vector2(0, -112)
	h.rotation = rotation
	var col: Color = HATS[variant % HATS.size()]
	var d := Node2D.new()
	d.draw.connect(func():
		d.draw_colored_polygon(PackedVector2Array([Vector2(-23, 20), Vector2(23, 20), Vector2(4, -36)]), col)
		d.draw_rect(Rect2(-27, 16, 54, 9), Color(0.97, 0.97, 1.0))
		d.draw_circle(Vector2(4, -36), 6.0, Color(0.97, 0.97, 1.0)))
	h.add_child(d)
	get_parent().add_child(h)
	h.apply_impulse(Vector2(randf_range(-200, 200), -520))
	h.angular_velocity = randf_range(-10, 10)

func _process(delta: float) -> void:
	_t += delta
	_inv = maxf(0.0, _inv - delta)
	_pain_t = maxf(0.0, _pain_t - delta)
	squash = maxf(0.0, squash - delta * 3.0)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 0.13
		_next_blink = randf_range(1.5, 4.0)
	_blink = maxf(0.0, _blink - delta)
	if down:
		expr = 4
	elif _pain_t > 0.0:
		expr = 2
	elif absf(wrapf(rotation, -PI, PI)) > 0.4 or (position.y > perch_y + 30.0 and linear_velocity.y > 200.0):
		expr = 3
	elif alert:
		expr = 1
	else:
		expr = 0
	queue_redraw()

func _draw() -> void:
	var coat: Color = COATS[variant % COATS.size()]
	var hat: Color = HATS[variant % HATS.size()]
	var sway := sin(_t * 1.6) * 0.025 if expr == 0 else 0.0
	var sq := squash * squash
	draw_set_transform(Vector2.ZERO, sway, Vector2(1.0 + 0.12 * sq, 1.0 - 0.12 * sq))
	draw_circle(Vector2(0, -2), 28.0, Color(0.2, 0.28, 0.5, 0.22))
	# boots
	draw_circle(Vector2(-12, -4), 9.0, Color(0.14, 0.11, 0.10))
	draw_circle(Vector2(12, -4), 9.0, Color(0.14, 0.11, 0.10))
	# arms: cocky early, flailing when he panics
	var arm_up := expr == 3 or expr == 1
	for sgn: float in [-1.0, 1.0]:
		var sh := Vector2(26.0 * sgn, -48)
		var hand := sh + Vector2(10.0 * sgn, 22)
		if arm_up:
			hand = sh + Vector2(18.0 * sgn, -26 + sin(_t * 14.0 + sgn) * 7.0)
		elif expr == 0 and sgn > 0:
			hand = sh + Vector2(14.0, 10)      # hand on hip
		elif expr == 4:
			hand = sh + Vector2(8.0 * sgn, 26)
		draw_polyline(PackedVector2Array([sh, (sh + hand) * 0.5 + Vector2(6.0 * sgn, 2), hand]), coat.darkened(0.15), 12.0, true)
		draw_circle(hand, 7.0, Color(0.97, 0.80, 0.68))
	# coat + belt
	draw_colored_polygon(PackedVector2Array([Vector2(-25, -6), Vector2(25, -6), Vector2(22, -56), Vector2(-22, -56)]), coat)
	draw_colored_polygon(PackedVector2Array([Vector2(-25, -6), Vector2(-6, -6), Vector2(-6, -56), Vector2(-22, -56)]), coat.darkened(0.18))
	draw_rect(Rect2(-25, -26, 50, 7), Color(0.18, 0.12, 0.10))
	draw_rect(Rect2(-5, -27, 10, 9), Color(0.95, 0.78, 0.25))
	# head
	var hc := Vector2(0, -78)
	draw_face(self, hc, 23.0, expr, _t, _blink > 0.0)
	# hat
	if hat_on:
		var tip := Vector2(6.0 + sin(_t * 2.2) * 3.0 + wind * 8.0, -152)
		draw_colored_polygon(PackedVector2Array([Vector2(-25, -96), Vector2(25, -96), tip]), hat)
		draw_colored_polygon(PackedVector2Array([Vector2(-25, -96), Vector2(-6, -96), tip]), hat.darkened(0.2))
		draw_rect(Rect2(-29, -100, 58, 10), Color(0.97, 0.97, 1.0))
		draw_circle(tip, 6.0, Color(0.97, 0.97, 1.0))
	# dizzy stars
	if down:
		for k in 3:
			var a := _t * 4.0 + k * TAU / 3.0
			draw_circle(Vector2(cos(a) * 30.0, -110.0 + sin(a) * 8.0), 4.0, Color(1.0, 0.88, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _ell(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 18:
		var a := TAU * k / 18.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

# The face, drawn onto any CanvasItem (the gnome himself and the comic close-up share it).  e: 0 smug, 1 alert, 2 pain, 3 scream, 4 dizzy
static func draw_face(ci: CanvasItem, c: Vector2, r: float, e: int, t: float, blink: bool = false) -> void:
	var skin := Color(0.98, 0.80, 0.68)
	var ink := Color(0.12, 0.10, 0.14)
	var white := Color(0.97, 0.97, 1.0)
	ci.draw_circle(c, r, skin)
	ci.draw_circle(c + Vector2(-0.62, 0.18) * r, 0.2 * r, Color(1.0, 0.6, 0.6, 0.4))
	ci.draw_circle(c + Vector2(0.62, 0.18) * r, 0.2 * r, Color(1.0, 0.6, 0.6, 0.4))
	# beard
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.98, 0.15) * r, c + Vector2(-1.08, 0.7) * r, c + Vector2(-0.78, 1.25) * r, c + Vector2(-0.4, 1.65) * r, c + Vector2(0, 1.95) * r, c + Vector2(0.4, 1.65) * r, c + Vector2(0.78, 1.25) * r, c + Vector2(1.08, 0.7) * r, c + Vector2(0.98, 0.15) * r, c + Vector2(0.4, 0.5) * r, c + Vector2(-0.4, 0.5) * r]), white)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-0.98, 0.15) * r, c + Vector2(-1.08, 0.7) * r, c + Vector2(-0.78, 1.25) * r, c + Vector2(-0.4, 1.65) * r, c + Vector2(0, 1.95) * r, c + Vector2(0.4, 1.65) * r, c + Vector2(0.78, 1.25) * r, c + Vector2(1.08, 0.7) * r, c + Vector2(0.98, 0.15) * r]), Color(0.72, 0.78, 0.9), maxf(1.5, 0.07 * r))
	# mouth (in the beard, under the moustache)
	var mc := c + Vector2(0, 0.88) * r
	match e:
		0:
			ci.draw_arc(mc + Vector2(0, -0.08) * r, 0.30 * r, 0.25, PI - 0.25, 10, ink, maxf(1.6, 0.08 * r), true)
		1:
			ci.draw_circle(mc, 0.13 * r, ink)
		2:
			ci.draw_colored_polygon(_ell(mc, 0.26 * r, 0.20 * r), Color(0.35, 0.08, 0.12))
		3:
			ci.draw_colored_polygon(_ell(mc + Vector2(0, 0.06) * r, 0.34 * r, 0.42 * r), Color(0.30, 0.06, 0.10))
			ci.draw_colored_polygon(_ell(mc + Vector2(0, 0.30) * r, 0.2 * r, 0.12 * r), Color(0.95, 0.45, 0.5))
		4:
			ci.draw_polyline(PackedVector2Array([mc + Vector2(-0.3, 0) * r, mc + Vector2(-0.1, 0.1) * r, mc + Vector2(0.1, -0.1) * r, mc + Vector2(0.3, 0) * r]), ink, maxf(1.6, 0.08 * r))
	# moustache + nose
	ci.draw_circle(c + Vector2(-0.3, 0.5) * r, 0.32 * r, white)
	ci.draw_circle(c + Vector2(0.3, 0.5) * r, 0.32 * r, white)
	ci.draw_circle(c + Vector2(0, 0.24) * r, 0.30 * r, Color(1.0, 0.56, 0.5))
	ci.draw_circle(c + Vector2(-0.08, 0.16) * r, 0.1 * r, Color(1, 1, 1, 0.6))
	# eyes + brows
	for sgn: float in [-1.0, 1.0]:
		var ec := c + Vector2(0.42 * sgn, -0.28) * r
		var brow_y := -0.62
		match e:
			0:
				ci.draw_circle(ec, 0.2 * r, white)
				ci.draw_circle(ec + Vector2(-0.05, 0.04) * r, 0.09 * r, ink)
				ci.draw_rect(Rect2(ec.x - 0.22 * r, ec.y - 0.22 * r, 0.44 * r, 0.2 * r), skin)       # the smug half-lid
				ci.draw_line(ec + Vector2(-0.22, -0.02) * r, ec + Vector2(0.22, -0.02) * r, ink, maxf(1.4, 0.06 * r))
				brow_y = -0.66 - (0.14 if sgn < 0 else 0.0)
			1:
				ci.draw_circle(ec, 0.25 * r, white)
				ci.draw_circle(ec + Vector2(-0.05, 0) * r, 0.1 * r, ink)
				brow_y = -0.8
			2:
				ci.draw_line(ec + Vector2(-0.2 * sgn, -0.14) * r, ec + Vector2(0.2 * sgn, 0.0) * r, ink, maxf(2.0, 0.1 * r))
				ci.draw_line(ec + Vector2(-0.2 * sgn, 0.14) * r, ec + Vector2(0.2 * sgn, 0.0) * r, ink, maxf(2.0, 0.1 * r))
				brow_y = -0.55
			3:
				ci.draw_circle(ec, 0.30 * r, white)
				ci.draw_circle(ec, 0.07 * r, ink)
				brow_y = -0.92
			4:
				ci.draw_circle(ec, 0.24 * r, white)
				var a0 := t * 6.0 * sgn
				ci.draw_arc(ec, 0.15 * r, a0, a0 + 4.6, 10, ink, maxf(1.4, 0.06 * r))
		var b0 := c + Vector2(0.42 * sgn, brow_y) * r
		var tilt := (0.16 * sgn if e == 2 else 0.0)
		ci.draw_line(b0 + Vector2(-0.3, tilt) * r, b0 + Vector2(0.3, -tilt) * r, Color(0.85, 0.87, 0.95), maxf(2.4, 0.12 * r))
