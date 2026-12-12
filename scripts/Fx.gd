extends RefCounted
# Shared effect helpers: a soft round particle texture, snow puffs, the baked noise the snow shader reads.
static var _soft: Texture2D
static var _noise: Texture2D
static var _live := 0
const MAX_LIVE := 14

static func soft() -> Texture2D:
	if _soft == null:
		var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var d := Vector2(x - 23.5, y - 23.5).length() / 24.0
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = a * a * (3.0 - 2.0 * a)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_soft = ImageTexture.create_from_image(img)
	return _soft

# the same two-channel seamless noise VEIL's MapLife bakes for its snow (gusts + haze banks)
static func noise() -> Texture2D:
	if _noise == null:
		var n1 := FastNoiseLite.new()
		n1.seed = 7
		n1.frequency = 0.02
		n1.fractal_type = FastNoiseLite.FRACTAL_FBM
		var n2 := FastNoiseLite.new()
		n2.seed = 21
		n2.frequency = 0.03
		n2.fractal_type = FastNoiseLite.FRACTAL_FBM
		var i1 := n1.get_seamless_image(256, 256)
		var i2 := n2.get_seamless_image(256, 256)
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				img.set_pixel(x, y, Color(i1.get_pixel(x, y).r, i2.get_pixel(x, y).r, 0.0))
		_noise = ImageTexture.create_from_image(img)
	return _noise

static func _live_dec() -> void:
	_live = maxi(0, _live - 1)

static func puff(parent: Node, pos: Vector2, col: Color, n: int = 12, speed: float = 220.0, size: float = 1.0, spread: float = 180.0, dir: Vector2 = Vector2(0, -1), life: float = 0.7) -> void:
	# a pile of kills in one second used to spawn dozens of particle nodes; past MAX_LIVE bursts they thin out, then skip
	if _live >= MAX_LIVE * 2:
		return
	if _live >= MAX_LIVE:
		n = maxi(4, n / 3)
	var p := CPUParticles2D.new()
	p.texture = soft()
	p.one_shot = true
	p.emitting = true
	p.amount = n
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 520)
	p.damping_min = 80.0
	p.damping_max = 160.0
	p.scale_amount_min = 0.12 * size
	p.scale_amount_max = 0.42 * size
	var g := Gradient.new()
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	p.color_ramp = g
	p.z_index = 15
	p.global_position = pos
	parent.add_child(p)
	_live += 1
	p.tree_exited.connect(_live_dec)
	parent.get_tree().create_timer(life + 0.5).timeout.connect(p.queue_free)
