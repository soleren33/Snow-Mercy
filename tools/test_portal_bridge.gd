extends SceneTree
# godot --headless --path . -s tools/test_portal_bridge.gd : the shim against a mock of the addon's BRIDGE signals, including the case that would hang the addon's own
# request_ad_async: an ad ERROR (the real bridge reports it as ad_error and then, oddly, as a "started").
class MockCallbacks extends RefCounted:
	signal ad_started
	signal ad_finished
	signal ad_error(error: Dictionary)
class MockBridge extends Node:
	var callbacks := MockCallbacks.new()
	var mode := "ok"
	func request_ad(_t: String) -> void:
		if mode == "sync_error":
			callbacks.ad_error.emit({"code": "adsDisabled"})   # reported INSIDE the call, before the caller can await anything
			return
		await Engine.get_main_loop().create_timer(0.1).timeout
		match mode:
			"ok":
				callbacks.ad_started.emit()
				await Engine.get_main_loop().create_timer(0.2).timeout
				callbacks.ad_finished.emit()
			"silent":
				pass   # the SDK never answers (what the QA preview did)
			"error":
				callbacks.ad_error.emit({"code": "adCooldown"})
				callbacks.ad_started.emit()   # what the real bridge does after an error
class MockCG extends Node:
	func is_initialised_async():
		await Engine.get_main_loop().create_timer(0.05).timeout
func _initialize() -> void:
	call_deferred("_run")
func _ok(c: bool, m: String) -> void:
	print(("PASS  " if c else "FAIL  ") + m)
func _run() -> void:
	load("res://scripts/Portal.gd").allow_override = true
	for nm in ["CrazyGames", "CrazyGamesBridge"]:
		var real = root.get_node_or_null(nm)
		if real: real.name = nm + "Real"
	var cg := MockCG.new(); cg.name = "CrazyGames"; root.add_child(cg)
	var br := MockBridge.new(); br.name = "CrazyGamesBridge"; root.add_child(br)
	var p: Node = load("res://scripts/Portal.gd").new()
	root.add_child(p)
	await create_timer(0.2).timeout
	var ev: Array = []
	p.ad_started.connect(func(): ev.append("s"))
	p.ad_finished.connect(func(): ev.append("f"))
	await p.midgame_break()
	_ok(ev == ["s", "f"] and not p.in_ad, "normal ad: started then finished")
	ev.clear()
	br.mode = "error"
	var t0 := Time.get_ticks_msec()
	await p.midgame_break()
	_ok(not p.in_ad and (Time.get_ticks_msec() - t0) < 2000, "ad error (cooldown): the wait ends at once, no hang (%d ms)" % (Time.get_ticks_msec() - t0))
	_ok(ev == ["f"], "ad error: nothing was muted (no 'started'), release still fires (" + str(ev) + ")")
	ev.clear()
	await create_timer(0.3).timeout
	_ok(ev.is_empty(), "the stray 'started' after an error is ignored")
	br.mode = "ok"
	await p.midgame_break()
	_ok(ev == ["s", "f"], "a second ad after an error works")
	# the SDK stays silent: the wait ends by itself
	br.mode = "silent"
	p.start_timeout = 0.5
	ev.clear()
	var t1 := Time.get_ticks_msec()
	await p.midgame_break()
	_ok(not p.in_ad and (Time.get_ticks_msec() - t1) < 1500, "silent SDK: the wait gives up after the start timeout (%d ms)" % (Time.get_ticks_msec() - t1))
	# Main menu pressed during the wait
	p.start_timeout = 30.0
	var t2 := Time.get_ticks_msec()
	create_timer(0.3).timeout.connect(func(): p.cancel_break())
	await p.midgame_break()
	_ok(not p.in_ad and (Time.get_ticks_msec() - t2) < 1500, "cancel_break ends the wait at once (%d ms)" % (Time.get_ticks_msec() - t2))
	# a stale timer from the cancelled break must not end the next one
	br.mode = "ok"
	p.start_timeout = 0.4
	ev.clear()
	await p.midgame_break()
	_ok(ev == ["s", "f"], "the next ad is not cut short by an old timer (" + str(ev) + ")")
	# an error reported synchronously, inside request_ad itself (the case that left PLAY AGAIN waiting for a signal that had already fired)
	br.mode = "sync_error"
	p.start_timeout = 30.0
	var t3 := Time.get_ticks_msec()
	await p.midgame_break()
	_ok(not p.in_ad and (Time.get_ticks_msec() - t3) < 500, "synchronous error: no wait at all (%d ms)" % (Time.get_ticks_msec() - t3))
	quit()
