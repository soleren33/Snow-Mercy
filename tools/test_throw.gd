extends SceneTree
# Headless difficulty probe: a grid of single throws (angle x power) per level. Reports how many gnomes one throw topples.
func _initialize() -> void:
	var main: Node2D = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var only := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else -1
	for lvl in 5:
		if only >= 0 and lvl != only: continue
		main.start_level(lvl)
		for i in 120: await physics_frame
		var drift := 0.0
		print("level %d (%s) gnomes=%d wind=%.2f" % [lvl + 1, main.hud.level_name, main.gnomes.size(), main.wind])
		var total := 0; var clear1 := 0; var any := 0; var hist := {}
		for ang in [22.0, 28.0, 34.0, 40.0, 46.0, 52.0, 58.0, 64.0]:
			for pw in [0.55, 0.7, 0.85, 1.0]:
				main.start_level(lvl)
				for i in 30: await physics_frame
				Engine.time_scale = 1.0
				main.throw_ball(Vector2.from_angle(deg_to_rad(-ang)) * 1240.0 * pw)
				for i in 520:
					await physics_frame
					Engine.time_scale = 1.0
					if main.state == "won" or main.state == "lost": break
				var d: int = main.gnomes_down
				total += 1
				if d > 0: any += 1
				if d >= main.gnomes.size(): clear1 += 1
				hist[d] = int(hist.get(d, 0)) + 1
		print("  throws=%d  topple>=1: %d%%  clear-in-one: %d%%  hist=%s" % [total, 100 * any / total, 100 * clear1 / total, str(hist)])
	quit()
