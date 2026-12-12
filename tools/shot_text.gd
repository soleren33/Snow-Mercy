extends SceneTree
func _initialize() -> void:
	var out := "C:/Users/JSGil/AppData/Local/Temp/claude/78d5f9ae3fa3459c/cc0e1a04-e7d6-44ec-9785-eb723b8910a9/scratchpad/txt_"
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 40:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "desk_title.png")
	run.hud.set_phone(true, false)
	for i in 10:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "phone_title.png")
	run.hud.help_ui.visible = true
	for i in 5:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "phone_help.png")
	run.hud.help_ui.visible = false
	run._start()
	for i in 20:
		await process_frame
	run.toggle_pause()
	for i in 10:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "pause.png")
	run.toggle_pause()
	run._over("buried")
	await create_timer(1.4).timeout
	root.get_viewport().get_texture().get_image().save_png(out + "over.png")
	quit()
