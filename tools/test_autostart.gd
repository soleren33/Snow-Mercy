extends SceneTree
# godot --headless --path . -s tools/test_autostart.gd : the portal build's first run begins by itself (the feature tag is not set on the desktop, so the function is called directly)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 20: await process_frame
	print("AUTOSTART before: state=", run.state)
	await run._portal_autostart()
	print("AUTOSTART after:  state=", run.state, " (should be countdown)")
	await create_timer(3.4).timeout
	print("AUTOSTART later:  state=", run.state, " (should be run)")
	quit()
