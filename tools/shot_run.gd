extends SceneTree
# godot --path . -s tools/shot_run.gd -- out=file.png secs=6 [state=ready] [steer=none]
# A simple autopilot dodges what it cannot smash, so the run lasts long enough to see.
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 20:
		await process_frame
	if args.has("hq"):
		run._set_hq(args["hq"] == "1")
	var mode: String = args.get("state", "run")
	if mode == "run":
		run._start()
	elif mode == "countdown":
		run.restart()
	elif mode == "pause":
		run._start()
		for i in 60:
			await process_frame
		run.toggle_pause()
	if args.has("warp"):
		run.dist = float(args["warp"])
		run.ents.clear()
		run._next_gen = run.dist + 500.0
		run._next_edge = run.dist - 400.0
		run.av_y = run.dist - 1800.0
		if args.has("force"):
			run._make(args["force"], run.dist + 650.0, 0.4)
		run._gen_until(run.dist + 1900.0)
	var secs := float(args.get("secs", "6"))
	var t := 0.0
	while t < secs:
		await process_frame
		t += 1.0 / 60.0
		if int(round(t * 60.0)) % 600 == 0 and t > 1.0:
			print("t=", snappedf(t, 1.0), " state=", run.state, " dist=", run.meters(), "m r=", snappedf(run.r, 0.1), " sp=", int(run.sp), " bonus=", run.bonus)
		if args.get("steer", "auto") == "auto" and run.state == "run":
			var best_x := 360.0
			var best_score := -1e9
			for x in range(80, 640, 40):
				var sc := 0.0
				for e in run.ents:
					if e.y > run.dist and e.y < run.dist + 900.0 and run.KIND.has(e.k):
						if e.s > run.r:
							sc -= 1.0 / (1.0 + absf(e.x - x) / 40.0) * (1.0 + (900.0 - (e.y - run.dist)) / 200.0)
						else:
							sc += 0.25 / (1.0 + absf(e.x - x) / 60.0)
				sc -= absf(x - run.bx) * 0.002
				if sc > best_score:
					best_score = sc
					best_x = x
			for e in run.ents:
				if e.k == "cliff" and e.y > run.dist - 100.0 and e.y < run.dist + 900.0:
					best_x = e.x
			run.target_x = best_x
	if args.has("die"):
		run._over(String(args["die"]).replace("_", " "))
		for i in 300:
			await process_frame
	print("state=", run.state, " dist=", run.meters(), "m r=", snappedf(run.r, 0.1), " bonus=", run.bonus, " reason=", run.over_reason)
	root.get_viewport().get_texture().get_image().save_png(args.get("out", "res://shot.png"))
	quit()
