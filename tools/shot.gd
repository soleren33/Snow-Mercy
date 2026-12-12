extends SceneTree
# Windowed harness: godot --path . -s tools/shot.gd -- level=N out=path.png [throw=vx,vy] [wait=frames]
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2: args[kv[0]] = kv[1]
	var main: Node2D = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start_level(int(args.get("level", "0")))
	for i in 60: await process_frame
	if args.has("throw"):
		var v := (args["throw"] as String).split(",")
		main.throw_ball(Vector2(float(v[0]), float(v[1])))
	if false:
		main.frosty._take(float(args["hp"]), false)
	if args.has("drag"):
		var d := (args["drag"] as String).split(",")
		main.dragging = true
		main._set_drag(main.THROWER + Vector2(float(d[0]), float(d[1])))
	for i in int(args.get("wait", "30")): await process_frame
	root.get_viewport().get_texture().get_image().save_png(args.get("out", "res://shot.png"))
	quit()
