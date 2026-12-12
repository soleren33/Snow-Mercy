extends SceneTree
# godot --path . --resolution 907x510 -s tools/shot_portalui.gd -- out=<prefix> : the title and the pause card as the CrazyGames build shows them (no fullscreen button)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var out := "res://portalui"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 40: await process_frame
	run.hud.portal_build = true
	run.hud.apply_portal_ui()
	run.hud.set_phone(false, false)
	for i in 6: await process_frame
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "_title.png"))
	run._start()
	for i in 90: await process_frame
	run.toggle_pause()
	for i in 20: await process_frame
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + "_pause.png"))
	quit()
