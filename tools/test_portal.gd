extends SceneTree
# godot --headless --path . -s tools/test_portal.gd : exercises Portal.gd against a MOCK of the CrazyGames autoload (the real addon is not in the project yet)
class MockGame extends RefCounted:
	var log: Array = []
	func gameplay_start(): log.append("start")
	func gameplay_stop(): log.append("stop")
	func get_game_settings(): return {"muteAudio": true}
class MockAd extends RefCounted:
	var asked := 0
	func request_ad_async(kind: String):
		asked += 1
		await Engine.get_main_loop().create_timer(0.2).timeout
		return "finished"
class MockCG extends Node:
	var Game := MockGame.new()
	var Ad := MockAd.new()
	func is_initialised_async():
		await Engine.get_main_loop().create_timer(0.1).timeout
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
	var cg := MockCG.new()
	cg.name = "CrazyGames"
	root.add_child(cg)
	var p: Node = load("res://scripts/Portal.gd").new()
	root.add_child(p)
	_ok(p.active and not p.ready_sdk, "SDK found, not ready yet")
	p.gameplay_start()
	_ok(cg.Game.log.is_empty(), "no calls before the SDK is initialised")
	await create_timer(0.3).timeout
	_ok(p.ready_sdk, "ready after is_initialised_async")
	p.gameplay_start(); p.gameplay_start()
	_ok(cg.Game.log == ["start"], "start fires once")
	p.gameplay_stop(); p.gameplay_stop()
	_ok(cg.Game.log == ["start", "stop"], "stop fires once")
	var events: Array = []
	p.ad_started.connect(func(): events.append("s"))
	p.ad_finished.connect(func(): events.append("f"))
	await p.midgame_break()
	_ok(events == ["s", "f"] and cg.Ad.asked == 1 and not p.in_ad, "midgame ad: started, finished, once")
	_ok(p.portal_mute(), "portal mute read from get_game_settings")
	# with no SDK at all: everything is a no-op
	var q: Node = load("res://scripts/Portal.gd").new()
	cg.name = "Other"
	root.add_child(q)
	await create_timer(0.1).timeout
	_ok(not q.active, "no SDK: inactive")
	q.gameplay_start(); await q.midgame_break()
	_ok(true, "no SDK: calls are harmless")
	quit()
