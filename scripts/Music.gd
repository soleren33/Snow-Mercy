extends Node
# "Snowball Serenade" as four layered tracks (mixed from the ten stems, so a browser only decodes four streams instead of ten):
# calm = strings, keys, woodwinds; beat = guitar + percussion; pulse = bass + drums; lift = synth + backing + lead vocals.
# The run's intensity brings them in. The four layers are ONE AudioStreamSynchronized on ONE player: they start together and stay
# sample-locked, and a layer joining or leaving is only a volume change. (The old version stopped silent layers and restarted them with
# play(pos), where pos was read from the calm track's playback position. That position is coarse, so a late layer came in a few hundred ms
# off and sounded like an echo or a doubled loop, and every seek was a decode hitch on the single-threaded web build.)
# Every stream loops NATIVELY. The wind beds (from VEIL) rise with the wind.
const DIR := "res://assets/audio/music/snowball_serenade/"
const TIERS := ["calm", "beat", "pulse", "lift"]
const ENTER := {"calm": -1, "beat": 1, "pulse": 2, "lift": 3}
const BASE_DB := -17.0

var enabled := true
var _sync: AudioStreamSynchronized
var _mp: AudioStreamPlayer
var _idx := {}
var _vol := {}
var _target := {}
var _wind_early: AudioStreamPlayer
var _wind_late: AudioStreamPlayer
var _w_early := -80.0
var _w_late := -80.0
var _mood := 0
var _boost := false
var _duck := 0.0

func _ready() -> void:
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = TIERS.size()
	for i in TIERS.size():
		var s: String = TIERS[i]
		var st = load(DIR + "tier_" + s + ".ogg")
		if st == null:
			continue
		if st is AudioStreamOggVorbis:
			st.loop = true
		_sync.set_sync_stream(i, st)
		_sync.set_sync_stream_volume(i, -80.0)
		_idx[s] = i
		_vol[s] = -80.0
		_target[s] = -80.0
	_mp = AudioStreamPlayer.new()
	_mp.stream = _sync
	add_child(_mp)
	_wind_early = _mk_wind("res://assets/audio/ambience/wind_early.ogg")
	_wind_late = _mk_wind("res://assets/audio/ambience/wind_late.ogg")
	set_mood(0)

func _mk_wind(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var st = load(path)
	if st is AudioStreamOggVorbis:
		st.loop = true
	p.stream = st
	p.volume_db = -80.0
	add_child(p)
	return p

func set_mood(m: int) -> void:
	_mood = m
	for s in _idx:
		var e: int = ENTER[s]
		_target[s] = BASE_DB if (e < 0 or m >= e) else -80.0

func win_swell() -> void:
	_boost = true
	for s in _idx:
		_target[s] = BASE_DB + 1.0

# lower everything while a menu or the pause card is up
func duck(on: bool) -> void:
	_duck = -9.0 if on else 0.0

func new_level(wind: float, blizzard: float) -> void:
	_boost = false
	set_mood(0)
	var w := absf(wind)
	_w_early = -42.0 + 14.0 * w if blizzard < 0.3 else -80.0
	_w_late = -24.0 if blizzard >= 0.3 else -80.0

func _fade(p: AudioStreamPlayer, target_db: float, delta: float) -> void:
	p.volume_db = move_toward(p.volume_db, target_db, delta * 20.0)
	if target_db > -70.0 and not p.playing:
		p.play()
	elif target_db <= -70.0 and p.volume_db <= -70.0 and p.playing:
		p.stop()

func _process(delta: float) -> void:
	var loud := false
	for t in _idx:
		var tgt: float = (_target[t] + _duck) if enabled else -80.0
		_vol[t] = move_toward(_vol[t], tgt, delta * 20.0)
		_sync.set_sync_stream_volume(_idx[t], _vol[t])
		if _vol[t] > -70.0 or tgt > -70.0:
			loud = true
	# all four layers start in the same frame, so they are in step whenever the player (re)starts
	if loud and not _mp.playing:
		_mp.play()
	elif not loud and _mp.playing:
		_mp.stop()
	_fade(_wind_early, (_w_early + _duck) if enabled else -80.0, delta)
	_fade(_wind_late, (_w_late + _duck) if enabled else -80.0, delta)
