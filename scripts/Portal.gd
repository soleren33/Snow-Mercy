extends Node
# Game-portal hooks (CrazyGames first). With no SDK in the project every call here is a harmless no-op, so the same build runs on itch.io and on a portal.
# With the CrazyGames addon enabled (it adds an autoload named "CrazyGames") the calls go to the real SDK. UNTESTED against the live SDK: the addon is not in
# this project yet. The calls follow the docs at docs.crazygames.com (SDK intro, Godot 4 tab; game and video-ads pages).
#   gameplay_start() / gameplay_stop()  when a run starts or resumes / on every break (pause, game over, title)
#   midgame_break()                     awaitable; an ad between runs (the SDK enforces its own cooldown and may answer "adCooldown" or "unfilled")
#   portal_mute()                       true when the portal asked for the game to be silent
# While an ad plays the game is held (no UI) and everything is muted: `in_ad` is true and ad_started / ad_finished fire.
signal ad_started
signal ad_finished

var cg = null            # the CrazyGames autoload, untyped on purpose: its members only exist at runtime
var active := false      # the SDK is present
var ready_sdk := false   # the SDK finished initialising
var in_ad := false
var _playing := false

func _ready() -> void:
	cg = get_node_or_null("/root/CrazyGames")
	if cg == null:
		return
	active = true
	if cg.has_method("is_initialised_async"):
		await cg.is_initialised_async()
	ready_sdk = true

func gameplay_start() -> void:
	if not ready_sdk or _playing:
		return
	_playing = true
	_call_game("gameplay_start")

func gameplay_stop() -> void:
	if not ready_sdk or not _playing:
		return
	_playing = false
	_call_game("gameplay_stop")

func _call_game(m: String) -> void:
	var g = cg.get("Game")
	if g != null and g.has_method(m):
		g.call(m)

# an ad between runs. Returns when it is over (or at once if there was none). Never rewards anything: it is only a break.
func midgame_break() -> void:
	if not ready_sdk or in_ad:
		return
	var ad = cg.get("Ad")
	if ad == null or not ad.has_method("request_ad_async"):
		return
	in_ad = true
	ad_started.emit()
	var res = await ad.request_ad_async("midgame")
	in_ad = false
	ad_finished.emit()

# the portal's own mute switch (a Full Launch requirement: it outranks the game's sound toggles)
func portal_mute() -> bool:
	if not ready_sdk:
		return false
	var g = cg.get("Game")
	if g != null and g.has_method("get_game_settings"):
		var st = g.get_game_settings()
		if st is Dictionary:
			return bool(st.get("muteAudio", false))
	return false
