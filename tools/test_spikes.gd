extends SceneTree
# godot --path . -s tools/test_spikes.gd -- secs=40 [warp=N] [hq=1] : autoplays a run and prints every frame longer than 25 ms, plus the sound cache check
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2: args[kv[0]] = kv[1]
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30: await process_frame
	print("SFX cached: ", run.sfx._cache.size(), " of ", run.sfx.NAMES.size())
	if args.has("hq"): run._set_hq(args["hq"] == "1")
	run._start()
	if args.has("warp"):
		run.dist = float(args["warp"]); run.ents.clear(); run._next_gen = run.dist + 500.0; run._next_edge = run.dist - 400.0; run.av_y = run.dist - 1800.0; run._gen_until(run.dist + 1900.0)
	var secs := float(args.get("secs", "40"))
	var t0 := Time.get_ticks_usec()
	var last := t0
	var n := 0; var spikes := 0; var worst := 0.0
	while float(Time.get_ticks_usec() - t0) / 1e6 < secs:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := float(now - last) / 1000.0
		last = now; n += 1
		if dt > 25.0 and n > 5:
			spikes += 1; worst = maxf(worst, dt)
			print("SPIKE t=%.1fs %.0f ms state=%s r=%.0f mood=%s" % [float(now - t0) / 1e6, dt, run.state, run.r, str(run.music._mood)])
		if run.state == "run":
			var best_x := 360.0; var best_score := -1e9
			for x in range(80, 640, 40):
				var sc := 0.0
				for e in run.ents:
					if e.y > run.dist and e.y < run.dist + 900.0 and run.KIND.has(e.k):
						if e.s > run.r: sc -= 1.0 / (1.0 + absf(e.x - x) / 40.0) * (1.0 + (900.0 - (e.y - run.dist)) / 200.0)
						else: sc += 0.25 / (1.0 + absf(e.x - x) / 60.0)
				sc -= absf(x - run.bx) * 0.002
				if sc > best_score: best_score = sc; best_x = x
			run.target_x = best_x
		elif run.state == "over":
			run._go_play()
	print("SPIKES: %d of %d frames over 25 ms, worst %.0f ms" % [spikes, n, worst])
	quit()
