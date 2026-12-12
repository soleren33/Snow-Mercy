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

const AD_TIMEOUT := 75.0
static var allow_override := false   # the tests set this: they run with a MOCK of the SDK on the desktop, where the feature tag does not exist

var cg = null            # the CrazyGames autoload, untyped: its members only exist at runtime
var bridge = null        # the CrazyGamesBridge autoload
var active := false
var ready_sdk := false
var in_ad := false
var _ad_started_seen := false
var _playing := false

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

func midgame_break() -> void:
	if not ready_sdk or in_ad:
		return
	in_ad = true
	_ad_started_seen = false
	var cb = bridge.get("callbacks") if bridge != null else null
	if cb != null and bridge.has_method("request_ad"):
		# the real SDK: the muting and the hold begin when the ad actually STARTS (not when it is requested), and any error ends the wait at once
		cb.ad_started.connect(_on_started)
		cb.ad_finished.connect(_on_end)
		cb.ad_error.connect(_on_error)
		var tm := get_tree().create_timer(AD_TIMEOUT)
		tm.timeout.connect(_on_end)
		bridge.request_ad("midgame")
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
		var tm2 := get_tree().create_timer(AD_TIMEOUT)
		tm2.timeout.connect(_on_end)
		_run_mock(ad)
		await _ad_over
	_finish()

func _run_mock(ad) -> void:
	await ad.request_ad_async("midgame")
	_on_end()

func _on_started(_a = null) -> void:
	if not in_ad or _ad_started_seen:
		return   # the SDK also reports a "started" right after an error: ignore it once the break is over
	_ad_started_seen = true
	ad_started.emit()

func _on_error(_e = null) -> void:
	_on_end()

func _on_end(_a = null) -> void:
	if in_ad:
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
