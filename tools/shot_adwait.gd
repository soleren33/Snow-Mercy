extends SceneTree
# godot --path . --resolution 720x1280 -s tools/shot_adwait.gd -- out=file.png : the screen shown while the game waits for an ad
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var out := "res://adwait.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30: await process_frame
	run._ad_hold = true
	run.fade_rect.modulate.a = 1.0
	run._on_portal_status("Ad playing")
	run._ad_continue.visible = true
	for i in 6: await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()
