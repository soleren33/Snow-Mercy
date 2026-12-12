extends Node2D
# Gnome Toss (working title: Snow Mercy): pull back, let go, knock every gnome off his perch. A hard throw is a hammer; a lob that lands on snow rolls and GROWS.
const Block := preload("res://scripts/Block.gd")
const GnomeScript := preload("res://scripts/Gnome.gd")
const SnowballScript := preload("res://scripts/Snowball.gd")
const StaticScript := preload("res://scripts/Static.gd")
const IcicleScript := preload("res://scripts/Icicle.gd")
const Levels := preload("res://scripts/Levels.gd")
const Fx := preload("res://scripts/Fx.gd")
const SfxScript := preload("res://scripts/Sfx.gd")
const ThrowerScript := preload("res://scripts/Thrower.gd")
const BubbleScript := preload("res://scripts/Bubble.gd")
const BackdropScript := preload("res://scripts/Backdrop.gd")
const HudScript := preload("res://scripts/Hud.gd")
const MusicScript := preload("res://scripts/Music.gd")

const W := 720.0
const H := 1280.0
const GROUND_Y := 1120.0
const FEET := Vector2(110, 1060)
const REST_HAND := Vector2(20, -62)
const THROWER := Vector2(130, 998)
const MAX_DRAG := 190.0
const POWER := 6.4
const SAVE_PATH := "user://frosty.json"
const TAUNT_START := ["Come get me!", "Is that all you've got?", "Nice mittens, kid.", "Ha! Try me."]
const YELPS := ["OOF!", "HEY!", "NOOO!", "MY HAT!", "OUCH!"]

var level_i := 0
var balls_left := 0
var balls_used := 0
var par := 3
var wind := 0.0
var state := "aim"           # aim, flying, settle, won, lost
var dragging := false
var drag_pos := THROWER
var ball: RigidBody2D = null
var ball_t := 0.0
var ball_speed := 0.0
var gnomes: Array = []
var gnomes_down := 0
var world: Node2D
var aim: Node2D
var thrower: Node2D
var backdrop: CanvasLayer
var hud: CanvasLayer
var camera: Camera2D
var sfx: Node
var music: Node
var snow_back: ColorRect
var snow_front: ColorRect
var vig: ColorRect
var stars := {}
var font: Font
var _shake := 0.0
var _gust_t := 0.0
var gust := 1.0
var _settle_t := 0.0
var _last_puff := 0.0
var _slowmo := false
var _bubble: Node2D = null
var _ended := false

func _ready() -> void:
	font = FontVariation.new()
	font.base_font = load("res://assets/fonts/Alegreya-VariableFont_wght.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 700}
	_load()
	_build_static()
	start_level(level_i)

func _build_static() -> void:
	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	sfx = SfxScript.new()
	add_child(sfx)
	music = MusicScript.new()
	add_child(music)
	backdrop = BackdropScript.new()
	add_child(backdrop)
	snow_back = _snow_layer(-6)
	var ground := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(W * 3, 400)
	cs.shape = rs
	ground.position = Vector2(W * 0.5, GROUND_Y + 200)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	ground.physics_material_override = pm
	ground.add_child(cs)
	add_child(ground)
	thrower = ThrowerScript.new()
	thrower.position = FEET
	thrower.z_index = 2
	add_child(thrower)
	world = Node2D.new()
	add_child(world)
	aim = Node2D.new()
	aim.z_index = 8
	aim.draw.connect(_draw_aim)
	add_child(aim)
	snow_front = _snow_layer(5)
	var vl := CanvasLayer.new()
	vl.layer = 8
	add_child(vl)
	vig = ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://assets/shaders/vignette.gdshader")
	vig.material = vm
	vl.add_child(vig)
	hud = HudScript.new()
	add_child(hud)
	hud.retry.connect(func(): start_level(level_i))
	hud.next_level.connect(func(): start_level((level_i + 1) % Levels.count()))
	get_viewport().size_changed.connect(_on_resize)
	_on_resize()

func _snow_layer(layer_n: int) -> ColorRect:
	var cl := CanvasLayer.new()
	cl.layer = layer_n
	add_child(cl)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/snow.gdshader")
	m.set_shader_parameter("noise_tex", Fx.noise())
	r.material = m
	cl.add_child(r)
	return r

func _on_resize() -> void:
	var vs := get_viewport().get_visible_rect().size
	camera.offset = Vector2(0, -maxf(0.0, (vs.y - H) * 0.5))
	for r in [snow_back, snow_front]:
		(r.material as ShaderMaterial).set_shader_parameter("aspect_y", vs.y / vs.x)

# ---------- levels ----------
func start_level(i: int) -> void:
	level_i = i
	Engine.time_scale = 1.0
	_slowmo = false
	_ended = false
	for c in world.get_children():
		c.queue_free()
	if ball and is_instance_valid(ball):
		ball.queue_free()
	ball = null
	gnomes.clear()
	gnomes_down = 0
	var lv: Dictionary = Levels.get_level(i)
	balls_left = lv.balls
	par = lv.par
	wind = lv.wind
	balls_used = 0
	state = "aim"
	dragging = false
	drag_pos = THROWER
	thrower.hand = REST_HAND
	thrower.lean = 0.0
	backdrop.set_theme(lv.theme)
	music.new_level(wind, lv.blizzard)
	_set_snow(lv)
	hud.hide_result()
	hud.set_level(i, lv.name)
	hud.set_balls(balls_left, balls_left)
	hud.wind = wind
	for d in lv.items:
		match d.t:
			"block":
				var b: RigidBody2D = Block.new()
				b.setup(d.k, Vector2(d.w, d.h))
				b.position = Vector2(d.x, d.y)
				b.sleeping = true
				b.broke.connect(func(_b): sfx.play("crunch", -3.0); _shake = maxf(_shake, 4.0))
				world.add_child(b)
			"gnome":
				var g: RigidBody2D = GnomeScript.new()
				g.variant = d.v
				g.position = Vector2(d.x, d.y)
				g.perch_y = d.y
				g.sleeping = true
				world.add_child(g)
				g.pain.connect(func(big: bool): _on_gnome_pain(g, big))
				g.downed.connect(func(): _on_gnome_down(g))
				gnomes.append(g)
			"rock", "slab":
				var s: StaticBody2D = StaticScript.new()
				s.setup_rect(d.t, Vector2(d.x, d.y), Vector2(d.w, d.h))
				world.add_child(s)
			"hill":
				var s2: StaticBody2D = StaticScript.new()
				s2.setup_poly(d.pts)
				world.add_child(s2)
			"icicle":
				var ic: RigidBody2D = IcicleScript.new()
				ic.setup(d.len)
				ic.position = Vector2(d.x, d.y)
				ic.dropped.connect(func(): sfx.play("crunch", -4.0, 1.4); _shake = maxf(_shake, 5.0))
				world.add_child(ic)
	hud.set_gnomes(0, gnomes.size())
	for g in gnomes:
		g.wind = wind
	get_tree().create_timer(0.7).timeout.connect(func(): if state == "aim" and not gnomes.is_empty(): _say(TAUNT_START.pick_random(), gnomes.pick_random()))
	aim.queue_redraw()

func _set_snow(lv: Dictionary) -> void:
	var th: int = lv.theme
	var night := th == 1 or th == 2
	var amount: float = [0.55, 0.62, 0.72, 0.82, 1.0][clampi(level_i, 0, 4)]
	var bliz: float = lv.blizzard
	var tone := Color(0.72, 0.80, 0.95) if night else Color(0.96, 0.98, 1.0)
	var haze_tone := Color(0.30, 0.38, 0.58) if night else Color(0.86, 0.90, 0.96)
	for pair in [[snow_back, 0.65, 2.0], [snow_front, 1.0, 3.2]]:
		var m: ShaderMaterial = pair[0].material
		m.set_shader_parameter("amount", amount)
		m.set_shader_parameter("blizzard", bliz)
		m.set_shader_parameter("pace", bliz)
		m.set_shader_parameter("wind", clampf(wind * 0.8, -1.0, 1.0))
		m.set_shader_parameter("tone", tone)
		m.set_shader_parameter("haze_tone", haze_tone)
		m.set_shader_parameter("alpha_scale", pair[1])
		m.set_shader_parameter("speed", pair[2])
	(vig.material as ShaderMaterial).set_shader_parameter("tint", Color(0.02, 0.04, 0.12) if night else Color(0.20, 0.26, 0.40))
	(vig.material as ShaderMaterial).set_shader_parameter("strength", 0.5 if night else 0.28)

# ---------- input ----------
func _unhandled_input(ev: InputEvent) -> void:
	if state != "aim":
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = make_input_local(ev).position
		if ev.pressed and p.distance_to(THROWER) < 280.0:
			dragging = true
			_set_drag(p)
		elif not ev.pressed and dragging:
			dragging = false
			var pull := drag_pos - THROWER
			if pull.length() > 26.0:
				_release()
			else:
				drag_pos = THROWER
				thrower.hand = REST_HAND
				thrower.lean = 0.0
			aim.queue_redraw()
	elif ev is InputEventMouseMotion and dragging:
		_set_drag(make_input_local(ev).position)

func _set_drag(p: Vector2) -> void:
	drag_pos = THROWER + (p - THROWER).limit_length(MAX_DRAG)
	var pull := drag_pos - THROWER
	thrower.hand = REST_HAND + pull * 0.4
	thrower.lean = clampf(-pull.x * 0.0015, -0.25, 0.25)
	aim.queue_redraw()

func _release() -> void:
	var pull := drag_pos - THROWER
	var from: Vector2 = FEET + thrower.hand
	throw_ball(-pull * POWER, from)
	drag_pos = THROWER
	var tw := create_tween()
	tw.tween_property(thrower, "hand", Vector2(40, -100), 0.07)
	tw.tween_property(thrower, "hand", REST_HAND, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tl := create_tween()
	tl.tween_property(thrower, "lean", 0.12, 0.07)
	tl.tween_property(thrower, "lean", 0.0, 0.4)

func throw_ball(v: Vector2, from: Vector2 = THROWER) -> void:
	if balls_left <= 0 or state != "aim":
		return
	balls_left -= 1
	balls_used += 1
	hud.set_balls(balls_left, hud.balls_total)
	sfx.play("whoosh", -4.0, 1.0 + v.length() / 5000.0)
	var b: RigidBody2D = SnowballScript.new()
	b.position = from
	b.linear_velocity = v
	var trail := CPUParticles2D.new()
	trail.texture = Fx.soft()
	trail.amount = 22
	trail.lifetime = 0.5
	trail.local_coords = false
	trail.direction = Vector2(0, 1)
	trail.spread = 40.0
	trail.initial_velocity_min = 5.0
	trail.initial_velocity_max = 30.0
	trail.gravity = Vector2(0, 40)
	trail.scale_amount_min = 0.10
	trail.scale_amount_max = 0.26
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.65), Color(1, 1, 1, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	trail.color_ramp = g
	b.add_child(trail)
	b.body_entered.connect(func(body: Node): _ball_hit(b, body))
	b.grew.connect(func(): Fx.puff(world, b.global_position + Vector2(0, b.r * 0.7), Color(0.96, 0.98, 1.0), 4, 90.0, 0.6 + b.r / 60.0))
	world.add_child(b)
	ball = b
	ball_t = 0.0
	state = "flying"
	aim.queue_redraw()

func _ball_hit(b: RigidBody2D, body: Node) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_puff < 0.07:
		return
	_last_puff = now
	var sp := ball_speed
	Fx.puff(world, b.global_position, Color(0.96, 0.98, 1.0), 8 + int(sp / 160.0), 120.0 + sp * 0.25, 0.9)
	sfx.play("thud" if (body is StaticBody2D or (body is Block and body.kind == "stone")) else "crunch", clampf(-12.0 + sp / 160.0, -14.0, 2.0))
	_shake = maxf(_shake, clampf(sp / 260.0, 0.0, 9.0) + (4.0 if body is GnomeScript else 0.0))

# ---------- gnomes ----------
func _say(t: String, g: Node2D) -> void:
	if g == null or not is_instance_valid(g):
		return
	if _bubble and is_instance_valid(_bubble):
		_bubble.queue_free()
	var bub: Node2D = BubbleScript.new()
	_bubble = bub
	bub.position = Vector2(clampf(g.global_position.x, 190.0, 530.0), g.global_position.y - 175.0)
	bub.z_index = 30
	world.add_child(bub)
	bub.say(t, font)

func _on_gnome_pain(g: Node2D, big: bool) -> void:
	sfx.play("ouch", -4.0, 1.0 + randf() * 0.25)
	_shake = maxf(_shake, 8.0)
	Fx.puff(world, g.global_position + Vector2(0, -80), Color(0.96, 0.98, 1.0), 12, 240.0, 1.0)
	if big:
		hud.pop_face(2, YELPS.pick_random())
		if not _slowmo:
			_hit_stop(0.3, 0.12)

func _on_gnome_down(g: Node2D) -> void:
	gnomes_down += 1
	hud.set_gnomes(gnomes_down, gnomes.size())
	music.set_mood(int(round(4.0 * gnomes_down / maxf(1.0, float(gnomes.size())))))
	sfx.play("pop", 0.0, 0.9 + 0.1 * gnomes_down)
	Fx.puff(world, g.global_position + Vector2(0, -70), Color(0.96, 0.98, 1.0), 22, 380.0, 1.4)
	_shake = maxf(_shake, 12.0)
	hud.pop_face(3, ["NOOO!", "MY HAT!", "AAAH!"].pick_random())
	if not _slowmo:
		_hit_stop(0.22, 0.4)
	if gnomes_down >= gnomes.size() and not _ended:
		_end(true)

func _hit_stop(scale: float, secs: float) -> void:
	_slowmo = true
	Engine.time_scale = scale
	get_tree().create_timer(secs, true, false, true).timeout.connect(func():
		Engine.time_scale = 1.0
		_slowmo = false)

# ---------- loop ----------
func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 40.0)
	var vs := get_viewport().get_visible_rect().size
	var base := Vector2(0, -maxf(0.0, (vs.y - H) * 0.5))
	camera.offset = base + (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.05 else Vector2.ZERO)

func _physics_process(delta: float) -> void:
	_gust_t += delta
	gust = 0.85 + 0.55 * sin(_gust_t * 0.7) * sin(_gust_t * 0.31 + 1.0) + 0.3 * sin(_gust_t * 1.9)
	if wind != 0.0:
		for r in [snow_back, snow_front]:
			(r.material as ShaderMaterial).set_shader_parameter("wind", clampf(wind * gust * 0.9, -1.0, 1.0))
		hud.wind = wind * gust
		for g in gnomes:
			if is_instance_valid(g):
				g.wind = wind * gust
	var bp := Vector2(-9999, -9999)
	if ball and is_instance_valid(ball):
		bp = ball.position
		ball_speed = ball.linear_velocity.length()
		if wind != 0.0:
			ball.apply_central_force(Vector2(wind * gust * 900.0, 0))
	for g in gnomes:
		if is_instance_valid(g):
			g.alert = bp.distance_to(g.position + Vector2(0, -70)) < 340.0
	if state == "won" or state == "lost":
		return
	if state == "flying":
		ball_t += delta
		var gone := ball == null or not is_instance_valid(ball) or ball.position.x > W + 150 or ball.position.y > H + 150 or ball.position.x < -150
		var still := ball != null and is_instance_valid(ball) and ball.linear_velocity.length() < 30.0 and ball_t > 0.8
		if gone or still or ball_t > 8.0:
			if ball and is_instance_valid(ball):
				Fx.puff(world, ball.global_position, Color(0.96, 0.98, 1.0), 6, 100.0, 0.7)
				ball.queue_free()
			ball = null
			state = "settle"
			_settle_t = 0.0
	elif state == "settle":
		_settle_t += delta
		if _settle_t > 1.4 and not _ended:
			if balls_left > 0:
				state = "aim"
				aim.queue_redraw()
			else:
				_end(false)

func _end(win: bool) -> void:
	if _ended:
		return
	_ended = true
	state = "won" if win else "lost"
	if win:
		music.win_swell()
	get_tree().create_timer(1.3 if win else 0.9, true, false, true).timeout.connect(func():
		var s := 0
		var sub := ""
		if win:
			s = 3 if balls_used <= par else (2 if balls_used <= par + 1 else 1)
			stars[level_i] = maxi(int(stars.get(level_i, 0)), s)
			_save()
			sfx.play("ding", -2.0)
			sub = "%d snowball%s" % [balls_used, "" if balls_used == 1 else "s"]
		else:
			sub = "%d of %d gnomes down." % [gnomes_down, gnomes.size()]
		hud.show_result(win, s, sub))

# ---------- drawing ----------
func _draw_aim() -> void:
	if state == "won" or state == "lost":
		return
	var hand: Vector2 = FEET + thrower.hand
	if dragging:
		var pull := drag_pos - THROWER
		var v := -pull * POWER
		var g := float(ProjectSettings.get_setting("physics/2d/default_gravity", 1400.0))
		var t := 0.0
		for i in 7:   # only the first moment of the flight: the rest you judge by feel, and by the wind
			t += 0.05
			var p: Vector2 = hand + v * t + Vector2(0, 0.5 * g * t * t)
			aim.draw_circle(p, 5.5 - i * 0.4, Color(1, 1, 1, 0.9 - i * 0.12))
		var pw := clampf(pull.length() / MAX_DRAG, 0.0, 1.0)
		var ring := Color(0.55, 0.85, 1.0).lerp(Color(1.0, 0.55, 0.2), pw)
		aim.draw_arc(hand, 34.0, -PI * 0.5, -PI * 0.5 + TAU * pw, 40, ring, 6.0, true)
		aim.draw_arc(hand, 34.0, 0.0, TAU, 40, Color(1, 1, 1, 0.15), 3.0, true)
	if state == "aim":
		aim.draw_circle(hand + Vector2(0, -2), 18.0, Color(0.90, 0.95, 1.0))
		aim.draw_circle(hand + Vector2(-4, -6), 11.0, Color(1, 1, 1))
		aim.draw_arc(hand + Vector2(0, -2), 18.0, 0, TAU, 24, Color(0.45, 0.58, 0.80), 2.5, true)

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"stars": stars}))

func _load() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary and j.has("stars"):
			for k in j.stars:
				stars[int(k)] = int(j.stars[k])
