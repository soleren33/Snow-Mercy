extends SceneTree
# Do the people run to the walls and pile up? Spawn crowds in front of the ball, roll through them, and look at where the fleeing people end up.
func _initialize() -> void:
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 20: await process_frame
	var edge := 0; var mid := 0; var close := 0; var total := 0
	for trial in 6:
		run.restart()
		run.dist = 12000.0 + trial * 3000.0
		run.ents.clear()
		run._next_gen = run.dist + 500.0
		run._next_edge = run.dist - 400.0
		run.av_y = run.dist - 5000.0
		run._make("crowd", run.dist + 700.0, 0.4)
		run._make("crowd", run.dist + 1000.0, 0.4)
		run._start()
		run.sp = 600.0
		run.r = 60.0   # big enough that nothing wedges the test
		for i in 150:
			await process_frame
			run.stuck_t = 0.0
		# the people still in view and fleeing
		var ppl := []
		for e in run.ents:
			if (e.k == "hiker" or e.k == "skier") and e.get("panic", false) and e.y > run.dist - 100.0 and e.y < run.dist + 900.0:
				ppl.append(e)
		for e in ppl:
			total += 1
			if e.x < 90.0 or e.x > 630.0: edge += 1
			else: mid += 1
			for o in ppl:
				if o != e and absf(o.x - e.x) < 30.0 and absf(o.y - e.y) < 30.0:
					close += 1
					break
	print("fleeing people sampled: ", total, "  within 90px of a wall: ", edge, " (", int(100.0 * edge / maxf(1.0, total)), "%)  overlapping a neighbour: ", close, " (", int(100.0 * close / maxf(1.0, total)), "%)")
	quit()
