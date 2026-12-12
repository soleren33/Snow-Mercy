extends SceneTree
# Per-frame cost while a run is going: script/process time and draw calls (windowed; run with --path . -s tools/perf.gd).
func _initialize() -> void:
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30: await process_frame
	run._start()
	var tp := 0.0; var tphys := 0.0; var dc := 0.0; var objs := 0.0; var n := 0; var t := 0.0
	var worst := 0.0
	while t < 8.0:
		await process_frame
		t += 1.0 / 60.0
		if run.state == "run":
			run.target_x = run._pilot_x()
		if t > 1.5:
			var p := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			tp += p; worst = maxf(worst, p)
			tphys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			objs += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			n += 1
	print("PERF frames=", n, " process ms avg=", snappedf(tp / n, 0.01), " worst=", snappedf(worst, 0.1), "  draw calls avg=", int(dc / n), "  primitives avg=", int(objs / n), "  entities=", run.ents.size())
	quit()
