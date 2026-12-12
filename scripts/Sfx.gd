extends Node
# Snow Mercy's sounds: crunch, thud, whoosh, ouch, ding, pop, scream, fall.
# v0.5.2: they are BAKED once into assets/audio/sfx/*.wav (tools/bake_sfx.gd renders _make() below to files) and simply loaded. They used to be synthesized in
# GDScript at run time (the "fall" alone is ~260k math calls): on the single-threaded web build that stalled a frame, the music starved and crackled, worst
# when a sound was first needed in the middle of a run (a hit, a fall). _make() stays as the recipe the baker uses and as a last-resort fallback.
const RATE := 22050
var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _i := 0

const NAMES := ["thud", "crunch", "whoosh", "ouch", "ding", "pop", "scream", "fall"]

func _ready() -> void:
	set_process(false)
	for nm in NAMES:
		var st = load("res://assets/audio/sfx/%s.wav" % nm)
		if st != null:
			_cache[nm] = st
	for k in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

var muted := false
var hush := false

func play(sound: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if muted or hush:
		return
	if not _cache.has(sound):
		return   # never synthesize in the middle of a run: a missing sound is silent rather than a hitch
	var p := _players[_i]
	_i = (_i + 1) % _players.size()
	p.stream = _cache[sound]
	p.volume_db = vol_db - 9.0
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.play()

func _make(sound: String) -> AudioStreamWAV:
	var n := 0
	var f: Callable
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sound)
	match sound:
		"thud":
			n = int(RATE * 0.32)
			f = func(t: float) -> float:
				var e := exp(-t * 14.0)
				return (sin(TAU * (46.0 + 70.0 * exp(-t * 18.0)) * t) * 0.9 + rng.randf_range(-1, 1) * 0.12 * exp(-t * 40.0)) * e
		"crunch":
			n = int(RATE * 0.26)
			f = func(t: float) -> float:
				var x := rng.randf_range(-1, 1)
				lp += (x - lp) * 0.55
				var crack := 1.0 if rng.randf() < 0.012 else 0.0
				return (lp * 0.8 + crack * rng.randf_range(-1, 1)) * exp(-t * 15.0)
		"whoosh":
			n = int(RATE * 0.38)
			f = func(t: float) -> float:
				var x := rng.randf_range(-1, 1)
				var a := clampf(0.08 + t * 1.2, 0.08, 0.5)
				lp += (x - lp) * a
				return lp * sin(PI * clampf(t / 0.38, 0.0, 1.0)) * 0.9
		"ouch":
			n = int(RATE * 0.30)
			f = func(t: float) -> float:
				var fr := 520.0 - 260.0 * t / 0.3
				return sin(TAU * fr * t) * 0.5 * exp(-t * 6.0) * (0.7 + 0.3 * sin(TAU * 28.0 * t))
		"ding":
			n = int(RATE * 0.9)
			f = func(t: float) -> float:
				return (sin(TAU * 880.0 * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.35 + sin(TAU * 1760.0 * t) * 0.15) * exp(-t * 4.0)
		"pop":
			n = int(RATE * 0.12)
			f = func(t: float) -> float:
				return sin(TAU * (700.0 - 3000.0 * t) * t) * exp(-t * 30.0) * 0.7
		"scream", "fall":
			var dur := 0.42 if sound == "scream" else 1.0
			var f_hi := 560.0 if sound == "scream" else 760.0
			var f_lo := 380.0 if sound == "scream" else 150.0
			n = int(RATE * dur)
			f = func(t: float) -> float:
				var u := t / dur
				var f0 := lerpf(f_hi, f_lo, u) + 12.0 * sin(TAU * 7.0 * t)
				var ph := TAU * (f_hi * t - (f_hi - f_lo) * t * u * 0.5) - 1.7 * cos(TAU * 7.0 * t)
				var sm := 0.0
				for k in range(1, 13):
					var fk := f0 * k
					if fk > 4200.0:
						break
					var amp := exp(-pow((fk - 820.0) / 300.0, 2.0)) + 0.75 * exp(-pow((fk - 1300.0) / 350.0, 2.0)) + 0.25 * exp(-pow((fk - 2700.0) / 600.0, 2.0))
					sm += amp / sqrt(float(k)) * sin(k * ph)
				var env := minf(1.0, t / 0.03) * exp(-pow(u, 2.0) * 2.2)
				return clampf(sm * 0.22 * env + rng.randf_range(-1.0, 1.0) * 0.02 * env, -1.0, 1.0)
		_:
			n = 100
			f = func(_t: float) -> float: return 0.0
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := clampf(float(f.call(float(i) / RATE)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
