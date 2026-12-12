extends SceneTree
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30:
		await process_frame
	var out: String = args.get("out", "x.png")
	var mode: String = args.get("mode", "phone")
	if mode == "phone" or mode == "sideways" or mode == "ios":
		run.hud.set_phone(true, mode == "ios")
		if mode == "sideways":
			run.landscape_touch = true
			run._land_t = 99.0
		for i in 40:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(out)
	elif mode == "share":
		run._start()
		run.dist = 6000.0
		run.stat_eaten = 14
		run.kills = {"hikers": 9, "skiers": 3}
		for i in 5:
			await process_frame
		run._over("buried")
		await create_timer(1.3).timeout
		run.hud.share_png.disconnect(run._on_share_png)
		run.hud.share_png.connect(func(b): var f := FileAccess.open(out, FileAccess.WRITE); f.store_buffer(b); f.close(); print("shared bytes ", b.size()))
		run.hud.request_share()
		await create_timer(1.0).timeout
		root.get_viewport().get_texture().get_image().save_png(out.replace(".png", "_end.png"))
	quit()
