extends SceneTree
# godot --path . --resolution 1080x1920 --fixed-fps 30 -s tools/record_loop.gd -- out=<dir> frames=540 : saves the title-screen autopilot loop as numbered JPEGs
# (Movie Maker is pinned to the 450x800 window the project asks for; screenshots honour --resolution). WINDOWED. Then: ffmpeg -framerate 30 -i out/f%04d.jpg ...
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var out := "res://frames"
	var n := 540
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		elif a.begins_with("frames="): n = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out)
	var pr = load("res://scenes/Run.tscn").instantiate()
	root.add_child(pr)
	for i in 30: await process_frame
	if OS.get_cmdline_user_args().has("portal"):
		pr.hud.portal_build = true   # the CrazyGames build: no fullscreen button
		pr.hud.apply_portal_ui()
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(out + "/f%04d.jpg" % i, 0.93)
	quit()
