extends SceneTree
# Where does a frame's script time go? Times the pieces of a running game separately.
func _initialize() -> void:
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 40: await process_frame
	run._start()
	for i in 200: await process_frame
	var n := 200
	var t0 := Time.get_ticks_usec()
	for i in n: run._pilot_x()
	var t_pilot := (Time.get_ticks_usec() - t0) / 1000.0 / n
	t0 = Time.get_ticks_usec()
	for i in n: run._step(1.0 / 60.0)
	var t_step := (Time.get_ticks_usec() - t0) / 1000.0 / n
	t0 = Time.get_ticks_usec()
	for i in n: run._draw_field()
	var t_field := (Time.get_ticks_usec() - t0) / 1000.0 / n
	t0 = Time.get_ticks_usec()
	for i in n: run.hud._draw_gfx()
	var t_hud := (Time.get_ticks_usec() - t0) / 1000.0 / n
	print("PROF ms per call: pilot=", snappedf(t_pilot, 0.01), " step=", snappedf(t_step, 0.01), " draw_field=", snappedf(t_field, 0.01), " hud_draw=", snappedf(t_hud, 0.01), "  ents=", run.ents.size())
	quit()
