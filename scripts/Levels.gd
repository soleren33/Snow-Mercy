extends RefCounted
# Levels are data. Items: block / gnome / rock / slab / hill / icicle.  "b" = height above the ground of whatever it stands on.
const G := 1120.0

static func blk(k: String, x: float, b: float, w: float, h: float) -> Dictionary:
	return {"t": "block", "k": k, "x": x, "y": G - b - h * 0.5, "w": w, "h": h}

static func gnome(x: float, b: float, v: int = 0) -> Dictionary:
	return {"t": "gnome", "x": x, "y": G - b, "v": v}

static func rock(x: float, top: float, w: float) -> Dictionary:     # a rock column from the ground up to `top` (height above ground)
	return {"t": "rock", "x": x, "y": G - top * 0.5, "w": w, "h": top}

static func slab(x: float, b: float, w: float, h: float) -> Dictionary:
	return {"t": "slab", "x": x, "y": G - b - h * 0.5, "w": w, "h": h}

static func hill(x0: float, x1: float, peak: float) -> Dictionary:  # a smooth hill from x0 to x1, `peak` high
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var u := float(i) / n
		pts.append(Vector2(lerpf(x0, x1, u), G - peak * sin(u * PI) * (0.55 + 0.45 * sin(u * PI))))
	pts.append(Vector2(x1, G + 30))
	pts.append(Vector2(x0, G + 30))
	return {"t": "hill", "pts": pts}

static func icicle(x: float, y_top: float, len_px: float) -> Dictionary:
	return {"t": "icicle", "x": x, "y": G - y_top, "len": len_px}

static func count() -> int:
	return 5

static func get_level(i: int) -> Dictionary:
	var it: Array = []
	var balls := 5
	var par := 3
	var wind := 0.0
	var theme := 0
	var bliz := 0.0
	var name := ""
	match i:
		0:
			name = "Warm-up"
			it = [blk("snow", 560, 0, 90, 60), blk("snow", 560, 60, 90, 60), gnome(560, 120, 0)]
			balls = 4; par = 2; theme = 0
		1:
			name = "High ground"
			it = [rock(600, 380, 150), gnome(600, 380, 1), blk("snow", 450, 0, 70, 60), gnome(450, 60, 2)]
			balls = 5; par = 3; theme = 0
		2:
			name = "Roll it"
			it = [hill(200, 450, 200), blk("ice", 540, 0, 60, 70), blk("ice", 620, 0, 60, 70), blk("snow", 580, 70, 170, 30), gnome(580, 100, 3), gnome(670, 0, 1)]
			balls = 5; par = 3; wind = 0.25; theme = 1
		3:
			name = "Icicles"
			it = [rock(470, 330, 40), rock(730, 330, 40), slab(600, 330, 290, 36), gnome(600, 366, 0),
				icicle(540, 330, 100), icicle(600, 330, 120), icicle(660, 330, 100), gnome(560, 0, 2), gnome(650, 0, 3)]
			balls = 6; par = 3; wind = -0.35; theme = 2
		4:
			name = "Whiteout"
			it = [blk("stone", 360, 0, 50, 170), blk("ice", 540, 0, 60, 70), blk("ice", 620, 0, 60, 70), blk("snow", 580, 70, 190, 30), gnome(580, 100, 0), rock(690, 210, 90), gnome(690, 210, 1)]
			balls = 6; par = 3; wind = 0.6; theme = 3; bliz = 0.8
	return {"items": it, "balls": balls, "par": par, "wind": wind, "theme": theme, "blizzard": bliz, "name": name}
