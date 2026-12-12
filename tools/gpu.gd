extends SceneTree
# Which layer costs the frame? godot --disable-vsync -s tools/gpu.gd -- hide=slope,snow,field,hud,vig
func _initialize() -> void:
	var hide := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hide="): hide = a.substr(5).split(",")
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 40: await process_frame
	run._start()
	if "slope" in hide: run.slope.get_parent().visible = false
	if "snow" in hide: run.snow_front.get_parent().get_parent().visible = false
	if "field" in hide: run.field.visible = false
	if "hud" in hide: run.hud.visible = false
	if "vig" in hide: run.vig.visible = false
	var fps := 0.0; var n := 0
	var t := 0.0
	while t < 5.0:
		await process_frame
		t += 1.0 / 60.0
		if run.state == "run": run.target_x = run._pilot_x()
		if t > 1.5:
			fps += Performance.get_monitor(Performance.TIME_FPS); n += 1
	print("GPU hide=", hide, " avg fps=", int(fps / maxf(1, n)))
	quit()
