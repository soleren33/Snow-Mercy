extends SceneTree
# godot --path . -s tools/test_portal_run.gd : the REAL Run scene with a MOCK CrazyGames autoload (not the real addon). Checks the hooks fire in the right places.
class MockGame extends RefCounted:
	var log: Array = []
	func gameplay_start(): log.append("start")
	func gameplay_stop(): log.append("stop")
	var mute := false
	func get_game_settings(): return {"muteAudio": mute}
class MockAd extends RefCounted:
	var asked: Array = []
	func request_ad_async(kind: String):
		asked.append(kind)
		await Engine.get_main_loop().create_timer(0.4).timeout
		return "finished"
class MockData extends RefCounted:
	var store := {}
	func data_set_item(k: String, v: String): store[k] = v
	func data_get_item(k: String) -> String: return store.get(k, "")
class MockCG extends Node:
	var Data := MockData.new()
	var Game := MockGame.new()
	var muted := false
	var Ad := MockAd.new()
	func is_initialised_async():
		await Engine.get_main_loop().create_timer(0.05).timeout
func _initialize() -> void:
	call_deferred("_run")
func _ok(c: bool, m: String) -> void:
	print(("PASS  " if c else "FAIL  ") + m)
func _run() -> void:
	load("res://scripts/Portal.gd").allow_override = true
	# the real addon autoloads exist in this project now: move them aside so the MOCK is the one the shim finds
	for nm in ["CrazyGames", "CrazyGamesBridge"]:
		var real = root.get_node_or_null(nm)
		if real: real.name = nm + "Real"
	var cg := MockCG.new(); cg.name = "CrazyGames"; root.add_child(cg)
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30: await process_frame
	await create_timer(0.3).timeout
	_ok(run.portal.active and run.portal.ready_sdk, "Run found the SDK and it initialised")
	_ok(run.analytics._ready_js == false and run.analytics.get_child_count() == 0, "Google Analytics not loaded on the portal")
	run.restart()
	for i in 200: await process_frame
	run._start()
	_ok(cg.Game.log == ["start"], "gameplay_start on run start")
	run.toggle_pause()
	_ok(cg.Game.log == ["start", "stop"], "gameplay_stop on pause")
	run.toggle_pause()
	_ok(cg.Game.log == ["start", "stop", "start"], "gameplay_start on resume")
	run._over("test")
	_ok(cg.Game.log == ["start", "stop", "start", "stop"], "gameplay_stop on game over")
	_ok(cg.Ad.asked.is_empty(), "no ad yet: not during play, not on the end card")
	run._go_play()   # PLAY AGAIN
	await create_timer(0.15).timeout
	_ok(cg.Ad.asked == ["midgame"] and run.portal.in_ad, "midgame ad requested on PLAY AGAIN and the game is held")
	_ok(run.sfx.muted and not run.music.enabled, "sound muted while the ad plays")
	await create_timer(0.7).timeout
	_ok(not run.portal.in_ad and not run.sfx.muted and run.music.enabled, "sound back after the ad")
	await create_timer(1.5).timeout
	_ok(run.state == "countdown" or run.state == "run", "a new run starts after the ad (state " + run.state + ")")
	# the portal mute switch
	cg.Game.mute = true
	await create_timer(1.4).timeout
	_ok(run.sfx.muted and not run.music.enabled, "portal mute: the game goes silent within a second")
	cg.Game.mute = false
	await create_timer(1.4).timeout
	_ok(not run.sfx.muted and run.music.enabled, "portal unmute: the sound comes back")
	# progress through the Data module
	var saved: String = Marshalls.base64_to_utf8(cg.Data.store.get("run", ""))
	_ok(saved.contains("\"best\""), "progress is saved through the Data module")
	quit()
