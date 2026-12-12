extends Node
# Game-portal hooks for CrazyGames, written against the real addon (addons/crazygames, autoloads "CrazyGames" and "CrazyGamesBridge").
# The addon only starts in the build exported with the custom feature tag "crazygames" (preset "Web CrazyGames"); everywhere else (itch.io, desktop) `active`
# stays false and every call here is a harmless no-op.
#   gameplay_start() / gameplay_stop()  a run starts or resumes / every break (pause, game over)
#   midgame_break()                     awaitable; an ad between runs. Ends on finished, on ANY error, or after AD_TIMEOUT. Never rewards anything.
#   portal_mute()                       true when the portal asked for the game to be silent
# Why this does not call CrazyGames.Ad.request_ad_async(): the addon's version waits for a second "status" event after the first one, and an ad ERROR is reported
# as a first event, so on adCooldown / unfilled / adblock it would wait forever and freeze "play again". We listen to the bridge's own signals instead.
signal ad_started
signal ad_finished
signal _ad_over
signal sdk_ready
signal mute_changed(muted: bool)
signal status(text: String)   # what the ad wait is doing, for the screen shown while the game waits

const AD_TIMEOUT := 45.0          # an ad that has STARTED may run this long (a midgame ad is about 30 s at most)
const AD_START_TIMEOUT := 3.0     # no "started" by then (ads off in Basic Launch, no fill, the SDK stayed silent): give up and let the game go on
var start_timeout := AD_START_TIMEOUT
var _break_id := 0
var _break_done := false   # set the moment the break ends, even if that happens INSIDE request_ad (the SDK can report an error synchronously)
static var allow_override := false   # the tests set this: they run with a MOCK of the SDK on the desktop, where the feature tag does not exist

var cg = null            # the CrazyGames autoload, untyped: its members only exist at runtime
var bridge = null        # the CrazyGamesBridge autoload
var active := false
var ready_sdk := false
var in_ad := false
var _ad_started_seen := false
var _playing := false
var _want_play := false
var _muted := false

func _ready() -> void:
	cg = get_node_or_null("/root/CrazyGames")
	bridge = get_node_or_null("/root/CrazyGamesBridge")
	if cg == null or not (OS.has_feature("crazygames") or allow_override):
		return
	active = true
	if cg.has_method("is_initialised_async"):
		await cg.is_initialised_async()
	ready_sdk = true
	sdk_ready.emit()
	if _want_play:
		gameplay_start()
	# the portal's mute switch can change at any time (its own sound button): look about once a second and tell the game when it changes. The first look
	# happens at once, so a player who arrives muted never hears a note.
	_muted = portal_mute()
	mute_changed.emit(_muted)
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(func():
		var m := portal_mute()
		if m != _muted:
			_muted = m
			mute_changed.emit(m))
	add_child(t)

# saved progress through the SDK's Data module (it follows a logged-in player across devices). Stored as base64 so no character in the text can break the
# JavaScript string the addon builds around it.
func save_data(key: String, text: String) -> void:
	if not ready_sdk:
		return
	var d = cg.get("Data")
	if d != null and d.has_method("data_set_item"):
		d.data_set_item(key, Marshalls.utf8_to_base64(text))

func load_data(key: String) -> String:
	if not ready_sdk:
		return ""
	var d = cg.get("Data")
	if d == null or not d.has_method("data_get_item"):
		return ""
	var raw: String = str(d.data_get_item(key))
	if raw == "" or raw == "null":
		return ""
	return Marshalls.base64_to_utf8(raw)

func gameplay_start() -> void:
	if not ready_sdk:
		_want_play = true   # the run began before the SDK was up: report it the moment it is
		return
	_want_play = true
	if _playing:
		return
	_playing = true
	_call_game("gameplay_start")

func gameplay_stop() -> void:
	_want_play = false
	if not ready_sdk or not _playing:
		return
	_playing = false
	_call_game("gameplay_stop")

func _call_game(m: String) -> void:
	var g = cg.get("Game")
	if g != null and g.has_method(m):
		g.call(m)

func midgame_break() -> void:
	if not ready_sdk or in_ad:
		return
	in_ad = true
	_ad_started_seen = false
	_break_done = false
	_break_id += 1
	var my_id := _break_id   # a timer from an EARLIER break must never end this one
	print("Portal: midgame ad requested")
	status.emit("Loading an ad...")
	var cb = bridge.get("callbacks") if bridge != null else null
	if cb != null and bridge.has_method("request_ad"):
		# the real SDK: the muting and the hold begin when the ad actually STARTS (not when it is requested), and any error ends the wait at once
		cb.ad_started.connect(_on_started)
		cb.ad_finished.connect(_on_end)
		cb.ad_error.connect(_on_error)
		get_tree().create_timer(AD_TIMEOUT).timeout.connect(func(): if my_id == _break_id and in_ad: print("Portal: ad timed out"); status.emit("Continuing"); _on_end())
		get_tree().create_timer(start_timeout).timeout.connect(func():
			if my_id == _break_id and in_ad and not _ad_started_seen:
				print("Portal: no ad started in time, continuing")
				status.emit("Continuing")
				_on_end())
		bridge.request_ad("midgame")
		if not _break_done:   # (an error reported synchronously has already ended it: awaiting a signal that already fired would wait for ever)
			await _ad_over
		cb.ad_started.disconnect(_on_started)
		cb.ad_finished.disconnect(_on_end)
		cb.ad_error.disconnect(_on_error)
	else:
		# a mock (tests) or an addon without the bridge: use the addon's own awaitable, guarded by the same timeout
		var ad = cg.get("Ad")
		if ad == null or not ad.has_method("request_ad_async"):
			in_ad = false
			return
		_on_started()
		get_tree().create_timer(AD_TIMEOUT).timeout.connect(func(): if my_id == _break_id and in_ad: _on_end())
		_run_mock(ad)
		if not _break_done:
			await _ad_over
	_finish()

# the player left (Main menu) while the wait was on: end it now
func cancel_break() -> void:
	if in_ad:
		_on_end()

func _run_mock(ad) -> void:
	await ad.request_ad_async("midgame")
	_on_end()

func _on_started(_a = null) -> void:
	if not in_ad or _ad_started_seen:
		return   # the SDK also reports a "started" right after an error: ignore it once the break is over
	print("Portal: ad started")
	status.emit("Ad playing")
	_ad_started_seen = true
	ad_started.emit()

func _on_error(e = null) -> void:
	print("Portal: ad error ", e)
	status.emit("No ad this time")
	_on_end()

func _on_end(_a = null) -> void:
	if in_ad and not _break_done:
		print("Portal: ad wait over")
		_break_done = true
		_ad_over.emit()

func _finish() -> void:
	var was_started := _ad_started_seen
	in_ad = false
	_ad_started_seen = false
	ad_finished.emit()   # always: whatever the game muted or held is released (also after an error or a timeout)

# the portal's own mute switch (a Full Launch requirement: it outranks the game's own sound toggles)
func portal_mute() -> bool:
	if not ready_sdk:
		return false
	var g = cg.get("Game")
	if g != null and g.has_method("get_game_settings"):
		var st = g.get_game_settings()
		if st is Dictionary:
			return bool(st.get("muteAudio", false))
	return false
