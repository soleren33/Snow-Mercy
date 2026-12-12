extends SceneTree
# godot --path . -s tools/test_share.gd -- out=file.png [kinds=7] : ends a run with N kinds of damage, builds the share picture, saves it (WINDOWED: a headless renderer has no image)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2: args[kv[0]] = kv[1]
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30: await process_frame
	run._start()
	for i in 20: await process_frame
	var all := {"hikers": 12, "skiers": 9, "gnomes": 4, "trees": 31, "rocks": 7, "cabins": 2, "sleds": 3}
	var keep := int(args.get("kinds", "7"))
	run.kills = {}
	var i2 := 0
	for k in all:
		if i2 < keep: run.kills[k] = all[k]
		i2 += 1
	run._over("wedged")
	for i in 150: await process_frame
	if run.hud.info.is_empty():
		print("SHARE info still empty, state=", run.state)
	var got := {"png": 0}
	run.hud.share_png.connect(func(b):
		got.png = b.size()
		var f := FileAccess.open(ProjectSettings.globalize_path(args.get("real", "res://share_real.png")), FileAccess.WRITE)
		f.store_buffer(b))
	run.hud.request_share()
	for i in 20: await process_frame
	print("SHARE png bytes: ", got.png, "  rows: ", run.hud._report_rows().size(), "  total: ", run.hud._damage_total())
	# the picture itself
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1350)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var card := Control.new()
	card.size = Vector2(1080, 1350)
	card.draw.connect(func(): run.hud._draw_share(card))
	vp.add_child(card)
	root.add_child(vp)
	for i in 4: await process_frame
	vp.get_texture().get_image().save_png(args.get("out", "res://share.png"))
	quit()
