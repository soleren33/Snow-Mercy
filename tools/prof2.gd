extends SceneTree
# Times the real draw callbacks (wrapped) while a run plays.
var acc_field := 0.0
var acc_hud := 0.0
var acc_ball := 0.0
func _initialize() -> void:
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 40: await process_frame
	run._start()
	run.field.draw.disconnect(run._draw_field)
	run.field.draw.connect(func():
		var t0 := Time.get_ticks_usec()
		run._draw_field()
		acc_field += Time.get_ticks_usec() - t0)
	run.hud.gfx.draw.disconnect(run.hud._draw_gfx)
	run.hud.gfx.draw.connect(func():
		var t0 := Time.get_ticks_usec()
		run.hud._draw_gfx()
		acc_hud += Time.get_ticks_usec() - t0)
	var n := 0
	var t := 0.0
	while t < 6.0:
		await process_frame
		t += 1.0 / 60.0
		if run.state == "run": run.target_x = run._pilot_x()
		if t > 1.0: n += 1
		if t < 1.0:
			acc_field = 0.0; acc_hud = 0.0
	print("PROF2 per frame ms: field draw=", snappedf(acc_field / 1000.0 / n, 0.01), " hud draw=", snappedf(acc_hud / 1000.0 / n, 0.01), " ents=", run.ents.size(), " frames=", n)
	quit()
