extends SceneTree
# godot --path . --resolution 1080x1920 --fixed-fps 30 -s tools/record_gameplay.gd -- out=<dir> frames=540 [warp=300] : records a real run on autopilot as numbered JPEGs.
# The autopilot is the one in shot_run.gd (it steers round what it cannot smash). WINDOWED.
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var out := "res://frames"
	var n := 540
	var warp := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		elif a.begins_with("frames="): n = int(a.substr(7))
		elif a.begins_with("warp="): warp = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(out)
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30: await process_frame
	run.hud.portal_build = true
	run.hud.apply_portal_ui()
	run._start()
	if warp > 0.0:
		run.dist = warp
		run.ents.clear()
		run._next_gen = run.dist + 500.0
		run._next_edge = run.dist - 400.0
		run.av_y = run.dist - 1800.0
		run._gen_until(run.dist + 1900.0)
	for i in n:
		await process_frame
		if run.state == "run":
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
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(out + "/f%04d.jpg" % i, 0.93)
	print("GAMEPLAY end state=", run.state, " dist=", run.meters(), " r=", snappedf(run.r, 0.1))
	quit()
